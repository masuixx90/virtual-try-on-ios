import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/theme/app_theme.dart';

/// 登录 / 完善资料成功后的品牌黑金过渡动画（0.8~1.2 秒）再无缝切入首页。
class BrandTransitionPage extends StatefulWidget {
  const BrandTransitionPage({super.key, this.next = '/home'});

  final String next;

  @override
  State<BrandTransitionPage> createState() => _BrandTransitionPageState();
}

class _BrandTransitionPageState extends State<BrandTransitionPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _timer = Timer(const Duration(milliseconds: 1050), () {
      if (mounted) context.go(widget.next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    return Scaffold(
      backgroundColor: v.bgDeep,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 1.0,
            colors: [v.accent.withValues(alpha: 0.18), v.bgDeep],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1).animate(curve),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'VESTIA',
                    style: TextStyle(
                      fontSize: 34,
                      letterSpacing: 13,
                      fontWeight: FontWeight.w200,
                      color: v.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(width: 40, height: 1, color: v.accent),
                  const SizedBox(height: 16),
                  Text(
                    s.t('welcomeBack'),
                    style: TextStyle(fontSize: 10, letterSpacing: 3.4, color: v.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
