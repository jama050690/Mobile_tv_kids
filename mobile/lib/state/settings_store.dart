import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';

/// Foydalanuvchi sozlamalari (qurilmada saqlanadi): til, mintaqa, sevimlilar, ota-ona nazorati.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs) {
    _rollWatchDay();
  }

  final SharedPreferences _prefs;

  // ---- Kalitlar ----
  static const _kOnboarded = 'onboarded';
  static const _kLang = 'lang';
  static const _kTz = 'tz';
  static const _kCountry = 'country';
  static const _kFavorites = 'favorites';
  static const _kLastChannel = 'lastChannel';
  static const _kMuted = 'muted';
  static const _kPin = 'pin';
  static const _kLimit = 'limitMinutes';
  static const _kWatchedDay = 'watchedDay';
  static const _kWatchedSec = 'watchedSec';
  static const _kChildName = 'childName';
  static const _kChildAge = 'childAge';
  static const _kEyeMinutes = 'eyeBreakMinutes';
  static const _kEyeSec = 'eyeWatchedSec';
  static const _kEyeLastTick = 'eyeLastTickMs';
  static const _kEyeBreakUntil = 'eyeBreakUntilMs';

  /// Tanaffus davomiyligi
  static const eyeBreakDuration = Duration(minutes: 5);

  static Future<SettingsStore> load() async => SettingsStore(await SharedPreferences.getInstance());

  // ---- Asosiy ----
  bool get onboarded => _prefs.getBool(_kOnboarded) ?? false;
  String get lang => _prefs.getString(_kLang) ?? 'uz';
  S get s => S(lang);

  /// IANA timezone — efir vaqti shu zonada ko'rsatiladi
  String get timezone => _prefs.getString(_kTz) ?? 'Asia/Tashkent';
  String? get country => _prefs.getString(_kCountry);

  Future<void> setLang(String v) async {
    await _prefs.setString(_kLang, v);
    notifyListeners();
  }

  Future<void> setRegion({required String timezone, String? country}) async {
    await _prefs.setString(_kTz, timezone);
    if (country == null) {
      await _prefs.remove(_kCountry);
    } else {
      await _prefs.setString(_kCountry, country);
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _prefs.setBool(_kOnboarded, true);
    notifyListeners();
  }

  // ---- Bolajon: faqat ism (onboarding'da so'raladi, yosh so'ralmaydi) ----
  String get childName => (_prefs.getString(_kChildName) ?? '').trim();
  bool get hasChild => childName.isNotEmpty;

  /// Xabarlarda murojaat: ism bo'lmasa — "bolajon"
  String get displayName => childName.isNotEmpty ? childName : s.t('kid');

  Future<void> setChild({required String name}) async {
    await _prefs.setString(_kChildName, name.trim());
    // Eski versiyada saqlangan yoshni o'chiramiz — endi kerak emas
    await _prefs.remove(_kChildAge);
    notifyListeners();
  }

  // ---- Sevimlilar ----
  Set<String> get favorites => (_prefs.getStringList(_kFavorites) ?? const []).toSet();
  bool isFavorite(String channelId) => favorites.contains(channelId);

  Future<void> toggleFavorite(String channelId) async {
    final f = favorites;
    f.contains(channelId) ? f.remove(channelId) : f.add(channelId);
    await _prefs.setStringList(_kFavorites, f.toList());
    notifyListeners();
  }

  // ---- Pleer ----
  String? get lastChannelId => _prefs.getString(_kLastChannel);
  Future<void> setLastChannel(String id) => _prefs.setString(_kLastChannel, id);

  bool get muted => _prefs.getBool(_kMuted) ?? false;
  Future<void> setMuted(bool v) async {
    await _prefs.setBool(_kMuted, v);
    notifyListeners();
  }

  // ---- Ota-ona nazorati ----
  bool get hasPin => (_prefs.getString(_kPin) ?? '').isNotEmpty;
  bool checkPin(String pin) => _prefs.getString(_kPin) == pin;

  Future<void> setPin(String? pin) async {
    if (pin == null || pin.isEmpty) {
      await _prefs.remove(_kPin);
    } else {
      await _prefs.setString(_kPin, pin);
    }
    notifyListeners();
  }

  /// Kunlik limit (daqiqa). 0 — cheklovsiz.
  int get limitMinutes => _prefs.getInt(_kLimit) ?? 0;
  Future<void> setLimitMinutes(int v) async {
    await _prefs.setInt(_kLimit, v);
    notifyListeners();
  }

  int get watchedSecToday {
    _rollWatchDay();
    return _prefs.getInt(_kWatchedSec) ?? 0;
  }

  bool get timeIsUp => limitMinutes > 0 && watchedSecToday >= limitMinutes * 60;

  /// Pleer har [sec] soniya ko'rilganini qo'shib boradi
  Future<void> addWatched(int sec) async {
    _rollWatchDay();
    final wasUp = timeIsUp;
    await _prefs.setInt(_kWatchedSec, (_prefs.getInt(_kWatchedSec) ?? 0) + sec);
    final eyeStarted = await _countEye(sec);
    // Faqat limit tugagan yoki tanaffus boshlangan paytda ekranni qayta chizamiz (har soniyada emas)
    if ((!wasUp && timeIsUp) || eyeStarted) notifyListeners();
  }

  // ---- Ko'z dam olishi ----

  /// Necha daqiqa uzluksiz ko'rgandan keyin tanaffus. 0 — o'chirilgan. Standart: 30.
  int get eyeBreakMinutes => _prefs.getInt(_kEyeMinutes) ?? 30;
  Future<void> setEyeBreakMinutes(int v) async {
    await _prefs.setInt(_kEyeMinutes, v);
    await _prefs.setInt(_kEyeSec, 0); // yangi interval — hisob boshidan
    notifyListeners();
  }

  /// Tanaffus tugaydigan vaqt (tanaffus bo'lmasa — null).
  /// Prefs'da saqlanadi: ilovani yopib-ochish bilan tanaffusni chetlab o'tib bo'lmaydi.
  DateTime? get eyeBreakUntil {
    final ms = _prefs.getInt(_kEyeBreakUntil);
    if (ms == null) return null;
    final until = DateTime.fromMillisecondsSinceEpoch(ms);
    return until.isAfter(DateTime.now()) ? until : null;
  }

  bool get onEyeBreak => eyeBreakUntil != null;

  /// Ota-ona PIN bilan tanaffusni tugatadi
  Future<void> endEyeBreak() async {
    await _prefs.remove(_kEyeBreakUntil);
    await _prefs.setInt(_kEyeSec, 0);
    notifyListeners();
  }

  /// Uzluksiz ko'rish hisobini yuritadi. Tanaffus boshlansa — true.
  Future<bool> _countEye(int sec) async {
    final mins = eyeBreakMinutes;
    if (mins <= 0 || onEyeBreak) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _prefs.getInt(_kEyeLastTick) ?? 0;
    // 5 daqiqadan ko'p ko'rilmagan bo'lsa — bola allaqachon dam olgan, hisob boshidan
    var total = now - last > eyeBreakDuration.inMilliseconds ? 0 : (_prefs.getInt(_kEyeSec) ?? 0);
    total += sec;
    await _prefs.setInt(_kEyeLastTick, now);
    if (total >= mins * 60) {
      await _prefs.setInt(_kEyeSec, 0);
      await _prefs.setInt(_kEyeBreakUntil, now + eyeBreakDuration.inMilliseconds);
      return true;
    }
    await _prefs.setInt(_kEyeSec, total);
    return false;
  }

  /// Ota-ona PIN bilan bugungi hisobni nolga tushiradi
  Future<void> resetWatchedToday() async {
    await _prefs.setInt(_kWatchedSec, 0);
    notifyListeners();
  }

  /// Yangi kun boshlansa ko'rilgan vaqt nolga tushadi
  void _rollWatchDay() {
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    if (_prefs.getString(_kWatchedDay) != today) {
      _prefs.setString(_kWatchedDay, today);
      _prefs.setInt(_kWatchedSec, 0);
    }
  }
}
