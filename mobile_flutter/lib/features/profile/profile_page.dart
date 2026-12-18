import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = context.v;
    final s = context.s;
    final auth = ref.watch(authProvider);
    final growth = mapOf(auth.growth);
    final level = intOf(growth['display_level'], intOf(growth['level'], 1));
    final titleId = strOf(growth['display_title_id']);

    final menu = [
      (icon: Icons.history_rounded, label: s.t('myLooks'), path: '/history'),
      (icon: Icons.workspace_premium_outlined, label: s.t('growthCenter'), path: '/growth'),
      (icon: Icons.card_membership_outlined, label: s.t('membership'), path: '/plans'),
      (icon: Icons.diamond_outlined, label: s.t('pointsLedger'), path: '/points'),
      (icon: Icons.savings_outlined, label: s.t('earnings'), path: '/earnings'),
      (icon: Icons.shield_outlined, label: s.t('privacyCenter'), path: '/privacy'),
      (icon: Icons.palette_outlined, label: s.t('themeSetting'), path: '/theme'),
    ];

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
          children: [
            Text(s.t('profileTitle'), style: context.txt.headlineMedium?.copyWith(fontSize: 24)),
            const SizedBox(height: 16),
            VestiaCard(
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: v.accentBorder),
                          color: v.glass,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: RemoteImage(
                          auth.avatarUrl,
                          placeholder: Icon(Icons.person_outline_rounded, size: 24, color: v.muted),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(auth.nickname, style: context.txt.titleLarge?.copyWith(fontSize: 17)),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                IdentityBadges(
                                  level: level,
                                  titleId: titleId,
                                  tier: auth.tier,
                                  size: 20,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            s.t('pointsBalance'),
                            style: context.txt.bodySmall?.copyWith(fontSize: 8.5),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${intOf(growth['points_balance'])}',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: v.accent),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(height: 1, color: v.line),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _stat(context, '${intOf(growth['outfit_count'])}', s.t('myLooks')),
                      _stat(context, '${intOf(growth['share_count'])}', s.t('shareCommunity')),
                      _stat(context, '${intOf(growth['total_likes'])}', s.t('likes')),
                      _stat(context, '${intOf(growth['reuse_count'])}', 'Reuse'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            VestiaCard(
              radius: 18,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: menu.map((item) {
                  return _menuRow(
                    context,
                    icon: item.icon,
                    label: item.label,
                    onTap: () => context.push(item.path),
                    showDivider: item != menu.last,
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            VestiaCard(
              radius: 18,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _menuRow(
                    context,
                    icon: Icons.logout_rounded,
                    label: s.t('logout'),
                    onTap: () async {
                      final ok = await _confirm(context, s.t('logoutConfirm'));
                      if (ok == true) {
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      }
                    },
                  ),
                  _menuRow(
                    context,
                    icon: Icons.delete_outline_rounded,
                    label: s.t('deleteAccount'),
                    danger: true,
                    showDivider: false,
                    onTap: () async {
                      final ok = await _confirm(context, s.t('deleteAccountConfirm'),
                          description: s.t('deleteAccountDesc'));
                      if (ok != true) return;
                      try {
                        await ref.read(authProvider.notifier).deleteAccount();
                        if (context.mounted) context.go('/login');
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.s.t('operationFailed'))),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                'VESTIA · v1.0.0',
                style: context.txt.bodySmall?.copyWith(fontSize: 9, letterSpacing: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    final v = context.v;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: v.text)),
          const SizedBox(height: 4),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 8.5, color: v.muted)),
        ],
      ),
    );
  }

  Widget _menuRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool showDivider = true,
    bool danger = false,
  }) {
    final v = context.v;
    final color = danger ? const Color(0xFFC2605F) : v.textSoft;
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(label, style: TextStyle(fontSize: 12.5, color: danger ? color : v.text)),
                ),
                Icon(Icons.chevron_right_rounded, size: 16, color: v.muted),
              ],
            ),
          ),
          if (showDivider) Padding(padding: const EdgeInsets.only(left: 42), child: Container(height: 1, color: v.line)),
        ],
      ),
    );
  }

  Future<bool?> _confirm(BuildContext context, String title, {String? description}) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.v.surfaceHi,
        title: Text(title, style: context.txt.titleMedium?.copyWith(fontSize: 15)),
        content: description == null
            ? null
            : Text(description, style: context.txt.bodySmall?.copyWith(height: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.s.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(context.s.t('confirm'))),
        ],
      ),
    );
  }
}
