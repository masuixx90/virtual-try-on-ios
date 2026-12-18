import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../state/providers.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  Timer? _timer;
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    // 本地登录态命中时 100ms 内直接进入首页，网络资料在后台静默刷新。
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _ticks++;
      final auth = ref.read(authProvider);
      if (auth.ready || _ticks > 15) {
        _timer?.cancel();
        if (!mounted) return;
        // 已登录：资料完善直接进首页；缺用户名/邮箱则先引导完善档案。
        // 未登录：直接进入登录页。全程不出现空白转圈中间页。
        if (!auth.signedIn) {
          context.go('/login');
        } else if (!boolOf(auth.user?['profile_completed'])) {
          context.go('/profile-onboarding');
        } else {
          context.go('/home');
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return Scaffold(
      backgroundColor: v.bgDeep,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 1.1,
            colors: [v.accent.withValues(alpha: 0.16), v.bgDeep],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 4),
              Text(
                'VESTIA',
                style: TextStyle(
                  fontSize: 38,
                  letterSpacing: 14,
                  fontWeight: FontWeight.w200,
                  color: v.text,
                ),
              ),
              const SizedBox(height: 18),
              Container(width: 42, height: 1, color: v.accent),
              const SizedBox(height: 18),
              Text(
                'AI VIRTUAL ATELIER',
                style: TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 4.2,
                  color: v.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(flex: 5),
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 1.2, color: v.accent),
              ),
              const SizedBox(height: 46),
            ],
          ),
        ),
      ),
    );
  }
}
