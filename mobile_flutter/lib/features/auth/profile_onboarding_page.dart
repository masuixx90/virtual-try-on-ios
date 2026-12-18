import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

/// 登录后的「完善您的时尚档案」引导页。
///
/// - Apple / 无邮箱账号：必填用户名 + 联系邮箱；
/// - Google / 邮箱登录已带真实邮箱：仅引导设置唯一用户名，隐藏邮箱输入。
class ProfileOnboardingPage extends ConsumerStatefulWidget {
  const ProfileOnboardingPage({super.key});

  @override
  ConsumerState<ProfileOnboardingPage> createState() => _ProfileOnboardingPageState();
}

class _ProfileOnboardingPageState extends ConsumerState<ProfileOnboardingPage> {
  final _username = TextEditingController();
  final _email = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    final provider = strOf(user?['auth_provider'], 'apple').toLowerCase();
    if (provider == 'google' || provider == 'email') {
      _email.text = strOf(user?['email']);
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = context.s;
    final username = _username.text.trim();
    if (username.length < 2) {
      _toast(s.t('profileRequired'));
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(apiProvider).updateProfile(
            username: username,
            email: _email.text.trim().isEmpty ? null : _email.text.trim(),
          );
      await ref.read(authProvider.notifier).refresh();
      if (mounted) context.go('/welcome');
    } catch (error) {
      _toast(ApiClient.toException(error).message);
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

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final user = ref.watch(authProvider).user;
    final provider = strOf(user?['auth_provider'], 'apple').toLowerCase();
    final hideEmail = (provider == 'google' || provider == 'email') && strOf(user?['email']).isNotEmpty;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [v.accent.withValues(alpha: 0.10), v.bg, v.bg],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 54, 26, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VESTIA',
                  style: TextStyle(fontSize: 26, letterSpacing: 9, fontWeight: FontWeight.w200, color: v.text),
                ),
                const SizedBox(height: 12),
                Container(width: 32, height: 1, color: v.accent),
                const SizedBox(height: 30),
                Text(s.t('profileOnboardingTitle'), style: context.txt.headlineMedium?.copyWith(fontSize: 22)),
                const SizedBox(height: 8),
                Text(s.t('profileOnboardingSub'), style: context.txt.bodyMedium?.copyWith(color: v.muted, height: 1.6)),
                const SizedBox(height: 30),
                Text(s.t('usernameLabel'), style: context.txt.bodySmall?.copyWith(color: v.textSoft)),
                const SizedBox(height: 8),
                TextField(
                  controller: _username,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: s.t('usernameHint'),
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 17, color: v.muted),
                  ),
                ),
                if (!hideEmail) ...[
                  const SizedBox(height: 18),
                  Text(s.t('emailLabel'), style: context.txt.bodySmall?.copyWith(color: v.textSoft)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: s.t('emailContactHint'),
                      prefixIcon: Icon(Icons.alternate_email_rounded, size: 17, color: v.muted),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Icon(Icons.verified_outlined, size: 15, color: v.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          strOf(user?['email']),
                          style: context.txt.bodySmall?.copyWith(color: v.textSoft),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 34),
                VestiaPrimaryButton(
                  label: s.t('profileSave'),
                  loading: _loading,
                  onTap: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
