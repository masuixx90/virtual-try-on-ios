import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/theme/app_theme.dart';

class TabShell extends ConsumerWidget {
  const TabShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    (asset: 'home', path: '/home', key: 'tabHome'),
    (asset: 'wardrobe', path: '/wardrobe', key: 'tabWardrobe'),
    (asset: 'fitting', path: '/fitting', key: 'tabFitting'),
    (asset: 'community', path: '/community', key: 'tabCommunity'),
    (asset: 'profile', path: '/profile', key: 'tabProfile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = context.v;
    return Scaffold(
      backgroundColor: v.bg,
      body: shell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: v.bg.withValues(alpha: 0.98),
          border: Border(top: BorderSide(color: v.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: List.generate(_items.length, (index) {
                final item = _items[index];
                final active = shell.currentIndex == index;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => shell.goBranch(index, initialLocation: index == shell.currentIndex),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 30,
                          height: 26,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            color: active ? v.accent.withValues(alpha: 0.12) : Colors.transparent,
                          ),
                          alignment: Alignment.center,
                          child: Image.asset(
                            'assets/tabbar/${item.asset}${active ? '-selected' : ''}.png',
                            width: 19,
                            height: 19,
                            color: active ? v.accent : v.muted,
                            colorBlendMode: BlendMode.srcIn,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          context.s.t(item.key),
                          style: TextStyle(
                            fontSize: 9.5,
                            height: 1,
                            letterSpacing: 0.4,
                            color: active ? v.accent : v.muted,
                            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
