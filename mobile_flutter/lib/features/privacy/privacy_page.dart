import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class PrivacyPage extends ConsumerStatefulWidget {
  const PrivacyPage({super.key});

  @override
  ConsumerState<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends ConsumerState<PrivacyPage> {
  Map<String, dynamic>? _me;
  List<Map<String, dynamic>> _blocks = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final me = await ref.read(apiProvider).me();
      final blocks = await ref.read(apiProvider).blocks();
      setState(() {
        _me = me;
        _blocks = listOfMaps(blocks['items']);
      });
    } catch (error) {
      setState(() => _error = ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool?> _confirm(String title, String description) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.v.surfaceHi,
        title: Text(title, style: context.txt.titleMedium?.copyWith(fontSize: 15)),
        content: Text(description, style: context.txt.bodySmall?.copyWith(height: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.s.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(context.s.t('confirm'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final consent = mapOf(_me?['consent']);
    final revoked = strOf(consent['revoked_at']).isNotEmpty;
    final needReconsent = boolOf(_me?['need_reconsent']);

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('privacyTitle')),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: _load, retryLabel: s.t('retry'))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                          children: [
                            VestiaCard(
                              radius: 18,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.person_pin_circle_outlined, size: 20, color: v.accent),
                                      const SizedBox(width: 9),
                                      Text(s.t('portraitConsent'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: revoked || needReconsent ? v.glass : v.accentSoft,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: revoked || needReconsent ? v.line : v.accentBorder,
                                          ),
                                        ),
                                        child: Text(
                                          revoked || needReconsent ? s.t('revoke') : s.t('portraitGranted'),
                                          style: TextStyle(
                                            fontSize: 8.5,
                                            color: revoked || needReconsent ? v.muted : v.accent,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    s.t('deleteAccountDesc'),
                                    style: context.txt.bodySmall?.copyWith(fontSize: 10, height: 1.6),
                                  ),
                                  const SizedBox(height: 12),
                                  VestiaGhostButton(
                                    label: s.t('revoke'),
                                    onTap: revoked
                                        ? null
                                        : () async {
                                            final ok = await _confirm(s.t('revoke'), s.t('revokeConfirm'));
                                            if (ok != true) return;
                                            try {
                                              await ref.read(apiProvider).revokePortrait();
                                              await ref.read(authProvider.notifier).logout();
                                              if (context.mounted) context.go('/login');
                                            } catch (error) {
                                              _toast(ApiClient.toException(error).message);
                                            }
                                          },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(s.t('blockedUsers'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                            const SizedBox(height: 8),
                            VestiaCard(
                              radius: 16,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              child: _blocks.isEmpty
                                  ? Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      child: Text(s.t('noBlocked'), style: context.txt.bodySmall),
                                    )
                                  : Column(
                                      children: _blocks.map((item) {
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 9),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 32,
                                                height: 32,
                                                decoration: BoxDecoration(shape: BoxShape.circle, color: v.glass),
                                                clipBehavior: Clip.antiAlias,
                                                child: RemoteImage(
                                                  strOf(item['avatar_url']),
                                                  placeholder: Icon(Icons.person_outline_rounded, size: 15, color: v.muted),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  strOf(item['nickname'], 'VESTIA'),
                                                  style: context.txt.titleMedium?.copyWith(fontSize: 12),
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: () async {
                                                  try {
                                                    final data = await ref.read(apiProvider).unblockUser(strOf(item['user_id']));
                                                    _toast(strOf(data['message'], s.t('unblock')));
                                                    await _load();
                                                  } catch (error) {
                                                    _toast(ApiClient.toException(error).message);
                                                  }
                                                },
                                                child: Text(
                                                  s.t('unblock'),
                                                  style: TextStyle(fontSize: 10.5, color: v.accent),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ),
                            ),
                            const SizedBox(height: 18),
                            Text(s.t('privacyCenter'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                            const SizedBox(height: 8),
                            VestiaCard(
                              radius: 16,
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                children: [
                                  _legalRow(context, s.t('terms'), 'terms'),
                                  _legalRow(context, s.t('privacy'), 'privacy'),
                                  _legalRow(context, s.t('portrait'), 'portrait', last: true),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(s.t('deleteAccount'), style: TextStyle(fontSize: 13, color: const Color(0xFFC2605F), fontWeight: FontWeight.w500)),
                            const SizedBox(height: 6),
                            Text(s.t('deleteAccountDesc'), style: context.txt.bodySmall?.copyWith(fontSize: 10, height: 1.6)),
                            const SizedBox(height: 12),
                            VestiaGhostButton(
                              label: s.t('deleteAccount'),
                              onTap: () async {
                                final ok = await _confirm(s.t('deleteAccountConfirm'), s.t('deleteAccountDesc'));
                                if (ok != true) return;
                                try {
                                  await ref.read(authProvider.notifier).deleteAccount();
                                  if (context.mounted) context.go('/login');
                                } catch (error) {
                                  _toast(ApiClient.toException(error).message);
                                }
                              },
                            ),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legalRow(BuildContext context, String label, String type, {bool last = false}) {
    final v = context.v;
    return Column(
      children: [
        InkWell(
          onTap: () => context.push('/legal/$type'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Expanded(child: Text(label, style: context.txt.bodyMedium?.copyWith(fontSize: 12.5, color: v.text))),
                Icon(Icons.chevron_right_rounded, size: 16, color: v.muted),
              ],
            ),
          ),
        ),
        if (!last) Padding(padding: const EdgeInsets.only(left: 14), child: Container(height: 1, color: v.line)),
      ],
    );
  }
}
