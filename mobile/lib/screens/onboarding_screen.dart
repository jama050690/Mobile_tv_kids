import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../services/region_detector.dart';
import '../state/settings_store.dart';
import '../theme.dart';

/// Splash & Onboarding: faqat til tanlanadi → "Boshlash" → efir.
/// Ism, yosh, davlat so'ralmaydi — vaqt mintaqasi telefon timezone'i bo'yicha avto-aniqlanadi.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Foydalanuvchi til tanlayotganda mintaqa fonda aniqlanadi
    context.read<RegionDetector>().detect();
  }

  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    final settings = context.read<SettingsStore>();
    final detector = context.read<RegionDetector>();
    // Fondagi aniqlash tugashini kutamiz (allaqachon tugagan bo'lsa — darhol qaytadi)
    await detector.detect();
    await settings.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsStore>();
    final s = settings.s;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Spacer(),
            // Ilova logotipi (assets/icon/app_icon.png)
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: Image.asset('assets/icon/app_icon.png', width: 140, height: 140),
              ),
            ),
            const SizedBox(height: 12),
            Text(s.t('appName'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900)),
            Text(s.t('welcome'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: AppTheme.textDim)),
            const Spacer(),
            Text(s.t('chooseLanguage'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final e in S.languages.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _choice(
                  selected: settings.lang == e.key,
                  title: e.value,
                  onTap: () => settings.setLang(e.key),
                ),
              ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _busy ? null : _finish,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(s.t('start')),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _choice({required bool selected, required String title, required VoidCallback onTap}) => Material(
        color: selected ? AppTheme.primary.withValues(alpha: 0.3) : AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? AppTheme.primary : Colors.transparent, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              if (selected) const Icon(Icons.check_circle_rounded, color: AppTheme.accent),
            ]),
          ),
        ),
      );
}
