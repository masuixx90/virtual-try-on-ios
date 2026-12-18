import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _email = TextEditingController();
  final _code = TextEditingController(text: '000000');
  final _invite = TextEditingController();
  bool _agreed = false;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _invite.dispose();
    super.dispose();
  }

  /// 登录成功后：资料未完善先去完善档案，已完善则播放品牌过渡动画再进首页。
  void _afterLogin() {
    final auth = ref.read(authProvider);
    final completed = boolOf(auth.user?['profile_completed']);
    context.go(completed ? '/welcome' : '/profile-onboarding');
  }

  Future<void> _submitEmail(Map<String, String> versions) async {
    final s = context.s;
    if (!_agreed) {
      _toast(s.t('mustAgree'));
      return;
    }
    if (_email.text.trim().isEmpty) {
      _toast(s.t('emailHint'));
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).loginEmail(
            email: _email.text.trim(),
            code: _code.text.trim(),
            agreed: true,
            versions: versions,
            inviteCode: _invite.text.trim(),
          );
      if (mounted) _afterLogin();
    } catch (error) {
      _toast(ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitSocial(String provider, Map<String, String> versions) async {
    final s = context.s;
    if (!_agreed) {
      _toast(s.t('mustAgree'));
      return;
    }
    if (!AppConfig.isDevAuth) {
      _toast('${provider == 'apple' ? 'Apple' : 'Google'} Sign in will be enabled in the App Store build.');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).loginSocial(
            provider: provider,
            identityToken: 'dev',
            agreed: true,
            versions: versions,
            email: _email.text.trim().isEmpty ? null : _email.text.trim(),
            inviteCode: _invite.text.trim(),
          );
      if (mounted) _afterLogin();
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
    final bootstrap = ref.watch(bootstrapProvider);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [v.accent.withValues(alpha: 0.10), v.bg, v.bg],
            stops: const [0, 0.42, 1],
          ),
        ),
        child: SafeArea(
          child: bootstrap.when(
            loading: () => const LoadingView(),
            error: (error, _) => ErrorState(
              message: ApiClient.toException(error).message,
              onRetry: () => ref.invalidate(bootstrapProvider),
              retryLabel: s.t('retry'),
            ),
            data: (boot) {
              final legal = mapOf(boot['legal_versions']);
              final versions = {
                'terms_version': strOf(legal['terms_version']),
                'privacy_version': strOf(legal['privacy_version']),
                'portrait_consent_version': strOf(legal['portrait_consent_version']),
              };
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(26, 46, 26, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VESTIA',
                      style: TextStyle(
                        fontSize: 32,
                        letterSpacing: 11,
                        fontWeight: FontWeight.w200,
                        color: v.text,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(width: 34, height: 1, color: v.accent),
                    const SizedBox(height: 20),
                    Text(s.t('loginTitle'), style: context.txt.headlineMedium?.copyWith(fontSize: 22)),
                    const SizedBox(height: 8),
                    Text(s.t('loginSubtitle'), style: context.txt.bodyMedium?.copyWith(color: v.muted)),
                    const SizedBox(height: 34),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(hintText: s.t('emailHint'), prefixIcon: Icon(Icons.alternate_email_rounded, size: 17, color: v.muted)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(hintText: s.t('codeHint'), prefixIcon: Icon(Icons.lock_outline_rounded, size: 17, color: v.muted)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _invite,
                      decoration: InputDecoration(hintText: s.t('inviteHint'), prefixIcon: Icon(Icons.card_giftcard_rounded, size: 17, color: v.muted)),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _agreed = !_agreed),
                          child: Container(
                            width: 18,
                            height: 18,
                            margin: const EdgeInsets.only(top: 2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: _agreed ? v.accent : v.lineStrong, width: 1.2),
                              color: _agreed ? v.accent : Colors.transparent,
                            ),
                            child: _agreed
                                ? Icon(Icons.check_rounded, size: 12, color: v.onAccent)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(s.t('agreePrefix'), style: context.txt.bodySmall?.copyWith(fontSize: 11.5, height: 1.5)),
                              _legalLink(s.t('terms'), 'terms'),
                              _legalLink(s.t('privacy'), 'privacy'),
                              _legalLink(s.t('portrait'), 'portrait'),
                              Text(s.t('agreeSuffix'), style: context.txt.bodySmall?.copyWith(fontSize: 11.5, height: 1.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    VestiaPrimaryButton(
                      label: s.t('loginBtn'),
                      loading: _loading,
                      onTap: () => _submitEmail(versions),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(child: Divider(color: v.line)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(s.t('orDivider'), style: context.txt.bodySmall),
                        ),
                        Expanded(child: Divider(color: v.line)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    VestiaGhostButton(
                      label: s.t('appleBtn'),
                      icon: Icons.apple,
                      onTap: _loading ? null : () => _submitSocial('apple', versions),
                    ),
                    const SizedBox(height: 10),
                    VestiaGhostButton(
                      label: s.t('googleBtn'),
                      icon: Icons.g_mobiledata_rounded,
                      onTap: _loading ? null : () => _submitSocial('google', versions),
                    ),
                    const SizedBox(height: 26),
                    if (AppConfig.isDevAuth)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: v.glass,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: v.line),
                        ),
                        child: Text(
                          s.t('devAuthNote'),
                          style: context.txt.bodySmall?.copyWith(fontSize: 10.5, height: 1.5),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _legalLink(String label, String type) {
    return GestureDetector(
      onTap: () => context.push('/legal/$type'),
      child: Text(
        label,
        style: context.txt.bodySmall?.copyWith(fontSize: 11.5, height: 1.5, color: context.v.accent),
      ),
    );
  }
}
