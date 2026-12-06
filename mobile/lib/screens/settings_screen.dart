import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../l10n/strings.dart';
import '../state/settings_store.dart';
import '../theme.dart';
import '../widgets/child_form.dart';
import '../widgets/pin_dialog.dart';

/// Sozlamalar: til, mintaqa/timezone, ota-ona nazorati (PIN + kunlik limit).
/// PIN o'rnatilgan bo'lsa — mintaqa va nazorat bo'limlari PIN bilan himoyalangan.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _limits = [0, 30, 60, 90, 120, 180];
  static const _eyeIntervals = [0, 20, 30, 45];
  static const privacyUrl = 'https://mobile-tv.jamshiddin.uz/privacy.html';

  @override
  Widget build(BuildContext context) {
    final st = context.watch<SettingsStore>();
    final s = st.s;

    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.t('settings'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 16),

        // ---------------- Bolajon ----------------
        _section(s.t('child')),
        Card(
          child: ListTile(
            leading: const Icon(Icons.child_care_rounded, color: AppTheme.accent),
            title: Text(st.childName.isEmpty ? '—' : st.childName),
            trailing: const Icon(Icons.edit_rounded),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (ctx) => Padding(
                // Klaviatura ochilganda forma yopilib qolmasin
                padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(ctx).viewInsets.bottom),
                child: ChildForm(
                  s: s,
                  buttonLabel: s.t('save'),
                  initialName: st.childName,
                  onSubmit: (name) async {
                    await st.setChild(name: name);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // ---------------- Til ----------------
        _section(s.t('language')),
        Card(
          child: RadioGroup<String>(
            groupValue: st.lang,
            onChanged: (v) {
              if (v != null) st.setLang(v);
            },
            child: Column(children: [
              for (final e in S.languages.entries) RadioListTile<String>(value: e.key, title: Text(e.value)),
            ]),
          ),
        ),
        const SizedBox(height: 20),

        // ---------------- Mintaqa ----------------
        _section(s.t('region')),
        Card(
          child: ListTile(
            // Faqat ko'rsatiladi: telefon signali (qurilma timezone'i) bo'yicha avtomatik aniqlanadi
            leading: const Icon(Icons.my_location_rounded, color: AppTheme.accent),
            title: Text(st.country != null ? '${st.country} · ${st.timezone}' : st.timezone),
            subtitle: Text(s.t('detected')),
          ),
        ),
        const SizedBox(height: 20),

        // ---------------- Ota-ona nazorati ----------------
        _section(s.t('parental')),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.lock_rounded, color: AppTheme.accent),
              title: Text(st.hasPin ? s.t('pinChange') : s.t('pinSet')),
              onTap: () async {
                if (!await verifyParent(context) || !context.mounted) return;
                if (await setupPin(context) && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${s.t('pin')} ✔')));
                }
              },
            ),
            if (st.hasPin)
              ListTile(
                leading: const Icon(Icons.lock_open_rounded, color: AppTheme.textDim),
                title: Text(s.t('pinOff')),
                onTap: () async {
                  if (await verifyParent(context)) await st.setPin(null);
                },
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.timer_rounded, color: AppTheme.accent),
              title: Text(s.t('limit')),
              subtitle: Text(s.f('watchedToday', {'m': st.watchedSecToday ~/ 60})),
              trailing: DropdownButton<int>(
                value: _limits.contains(st.limitMinutes) ? st.limitMinutes : 0,
                underline: const SizedBox.shrink(),
                items: [
                  for (final m in _limits)
                    DropdownMenuItem(value: m, child: Text(m == 0 ? s.t('limitOff') : s.f('minutes', {'m': m}))),
                ],
                onChanged: (v) async {
                  if (v == null || !await verifyParent(context)) return;
                  await st.setLimitMinutes(v);
                },
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.visibility_rounded, color: AppTheme.accent),
              title: Text(s.t('eyeBreak')),
              subtitle: st.eyeBreakMinutes > 0 ? Text(s.f('eyeBreakHint', {'m': st.eyeBreakMinutes})) : null,
              trailing: DropdownButton<int>(
                value: _eyeIntervals.contains(st.eyeBreakMinutes) ? st.eyeBreakMinutes : 30,
                underline: const SizedBox.shrink(),
                items: [
                  for (final m in _eyeIntervals)
                    DropdownMenuItem(value: m, child: Text(m == 0 ? s.t('limitOff') : s.f('eyeEvery', {'m': m}))),
                ],
                onChanged: (v) async {
                  if (v == null || !await verifyParent(context)) return;
                  await st.setEyeBreakMinutes(v);
                },
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // ---------------- Ilova haqida ----------------
        _section(s.t('about')),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: AppTheme.textDim),
              title: Text(s.t('appName')),
              subtitle: Text(AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/api/v1$'), '')),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.privacy_tip_rounded, color: AppTheme.accent),
              title: Text(s.t('privacy')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showPrivacy(context, s),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Maxfiylik siyosati qisqacha — ilova ichida (Kids toifasi: bola tashqi saytga chiqib ketmasin).
  /// To'liq matn manzili faqat ko'rsatiladi (ota-ona brauzerda ochishi mumkin).
  void _showPrivacy(BuildContext context, S s) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          builder: (ctx, scroll) => ListView(controller: scroll, padding: const EdgeInsets.all(24), children: [
            Text(s.t('privacy'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Text(s.t('privacyText'), style: const TextStyle(height: 1.45)),
            const SizedBox(height: 20),
            Text(s.t('privacyFull'), style: const TextStyle(color: AppTheme.textDim)),
            const SelectableText(privacyUrl, style: TextStyle(color: AppTheme.accent, fontWeight: FontWeight.w600)),
          ]),
        ),
      );

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 1, color: AppTheme.textDim, fontWeight: FontWeight.w800)),
      );
}
