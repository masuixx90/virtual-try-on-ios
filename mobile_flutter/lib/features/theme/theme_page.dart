import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = context.v;
    final s = context.s;
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('themeTitle')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                children: [
                  Text(s.t('themeTitle'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _modeCard(context, ref, dark: true, label: s.t('darkMode'), selected: settings.dark)),
                      const SizedBox(width: 10),
                      Expanded(child: _modeCard(context, ref, dark: false, label: s.t('lightMode'), selected: !settings.dark)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(s.t('accentColor'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(kAccentPresets.length, (index) {
                      final preset = kAccentPresets[index];
                      final active = settings.accentIndex == index;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => ref.read(settingsProvider.notifier).setAccent(index),
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: preset.color,
                                  border: Border.all(
                                    color: active ? v.text : Colors.transparent,
                                    width: 1.6,
                                  ),
                                  boxShadow: [
                                    if (active)
                                      BoxShadow(color: preset.color.withValues(alpha: 0.45), blurRadius: 14),
                                  ],
                                ),
                                child: active
                                    ? const Icon(Icons.check_rounded, size: 17, color: Colors.black54)
                                    : null,
                              ),
                              const SizedBox(height: 7),
                              Text(
                                preset.name,
                                style: TextStyle(fontSize: 9, color: active ? v.text : v.muted),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  Text(s.t('language'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                  const SizedBox(height: 10),
                  VestiaCard(
                    radius: 16,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        _langRow(context, ref, code: '', label: s.t('followSystem'), selected: settings.localeCode.isEmpty, last: false),
                        ...AppLocale.values.map((locale) {
                          return _langRow(
                            context,
                            ref,
                            code: locale.code,
                            label: locale.label,
                            selected: settings.localeCode == locale.code,
                            last: locale == AppLocale.values.last,
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  VestiaCard(
                    radius: 18,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('VESTIA', style: TextStyle(fontSize: 18, letterSpacing: 6, color: v.text, fontWeight: FontWeight.w300)),
                        const SizedBox(height: 8),
                        Container(height: 1, width: 30, color: v.accent),
                        const SizedBox(height: 10),
                        Text(s.t('slogan'), style: context.txt.bodySmall?.copyWith(fontSize: 9.5, letterSpacing: 0.8)),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            IdentityBadges(level: 5, titleId: 'T03', tier: 'pro', size: 22),
                            const Spacer(),
                            PointsPill(1280),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeCard(BuildContext context, WidgetRef ref, {required bool dark, required String label, required bool selected}) {
    final v = context.v;
    final target = dark ? VestiaTokens.dark(v.accent) : VestiaTokens.light(v.accent);
    return GestureDetector(
      onTap: () => ref.read(settingsProvider.notifier).toggleDark(dark),
      child: Container(
        height: 96,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: target.bg,
          border: Border.all(color: selected ? v.accent : v.line, width: selected ? 1.6 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 8,
              decoration: BoxDecoration(color: target.text, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 7),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(color: target.muted, borderRadius: BorderRadius.circular(3)),
            ),
            const Spacer(),
            Row(
              children: [
                Text(label, style: TextStyle(fontSize: 10, color: target.text)),
                const Spacer(),
                if (selected) Icon(Icons.check_circle_rounded, size: 14, color: v.accent),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _langRow(
    BuildContext context,
    WidgetRef ref, {
    required String code,
    required String label,
    required bool selected,
    required bool last,
  }) {
    final v = context.v;
    return Column(
      children: [
        InkWell(
          onTap: () => ref.read(settingsProvider.notifier).setLocale(code),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Expanded(child: Text(label, style: context.txt.bodyMedium?.copyWith(fontSize: 12.5, color: v.text))),
                if (selected) Icon(Icons.check_rounded, size: 16, color: v.accent),
              ],
            ),
          ),
        ),
        if (!last) Padding(padding: const EdgeInsets.only(left: 14), child: Container(height: 1, color: v.line)),
      ],
    );
  }
}
