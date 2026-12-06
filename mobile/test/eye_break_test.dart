import 'package:flutter_test/flutter_test.dart';
import 'package:kids_tv/l10n/strings.dart';
import 'package:kids_tv/state/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Ko\'z dam olishi: 20 daqiqa ko\'rilgach 5 daqiqalik tanaffus boshlanadi', () async {
    final st = await SettingsStore.load();
    expect(st.eyeBreakMinutes, 30); // standart
    await st.setEyeBreakMinutes(20);

    // 19 daqiqa 45 soniya — hali tanaffus yo'q
    for (var i = 0; i < 79; i++) {
      await st.addWatched(15);
    }
    expect(st.onEyeBreak, isFalse);

    // 20-daqiqa — tanaffus
    await st.addWatched(15);
    expect(st.onEyeBreak, isTrue);
    final left = st.eyeBreakUntil!.difference(DateTime.now());
    expect(left.inMinutes, inInclusiveRange(4, 5));

    // Ota-ona PIN bilan tugatadi
    await st.endEyeBreak();
    expect(st.onEyeBreak, isFalse);
  });

  test('Ko\'z dam olishi o\'chirilganda tanaffus bo\'lmaydi', () async {
    final st = await SettingsStore.load();
    await st.setEyeBreakMinutes(0);
    for (var i = 0; i < 400; i++) {
      await st.addWatched(15);
    }
    expect(st.onEyeBreak, isFalse);
  });

  test('Tarjimalar: barcha tillarda bir xil kalitlar', () {
    for (final key in ['privacy', 'privacyText', 'eyeBreak', 'eyeTitle', 'eyeLeft']) {
      for (final lang in S.languages.keys) {
        expect(S(lang).t(key), isNot(key), reason: '$lang: $key');
      }
    }
  });
}
