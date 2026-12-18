import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/i18n/app_localizations.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_page.dart';
import 'features/auth/brand_transition_page.dart';
import 'features/auth/profile_onboarding_page.dart';
import 'features/avatar/avatar_setup_page.dart';
import 'features/community/community_detail_page.dart';
import 'features/community/community_page.dart';
import 'features/community/community_publish_page.dart';
import 'features/fitting/fitting_page.dart';
import 'features/growth/growth_page.dart';
import 'features/history/history_page.dart';
import 'features/home/home_page.dart';
import 'features/legal/legal_page.dart';
import 'features/onboarding/splash_page.dart';
import 'features/outfit/outfit_detail_page.dart';
import 'features/plans/plans_page.dart';
import 'features/points/earnings_page.dart';
import 'features/points/points_ledger_page.dart';
import 'features/privacy/privacy_page.dart';
import 'features/profile/profile_page.dart';
import 'features/shell/tab_shell.dart';
import 'features/theme/theme_page.dart';
import 'features/wardrobe/wardrobe_page.dart';
import 'state/providers.dart';

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

final router = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/welcome', builder: (_, _) => const BrandTransitionPage()),
    GoRoute(path: '/profile-onboarding', builder: (_, _) => const ProfileOnboardingPage()),
    GoRoute(
      path: '/legal/:type',
      builder: (_, state) => LegalPage(type: state.pathParameters['type'] ?? 'terms'),
    ),
    GoRoute(path: '/avatar-setup', builder: (_, _) => const AvatarSetupPage()),
    GoRoute(path: '/history', builder: (_, _) => const HistoryPage()),
    GoRoute(
      path: '/outfit/:id',
      builder: (_, state) => OutfitDetailPage(outfitId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/community/post/:id',
      builder: (_, state) => CommunityDetailPage(postId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/community/publish',
      builder: (_, state) => CommunityPublishPage(
        initialType: state.uri.queryParameters['type'] ?? 'look',
      ),
    ),
    GoRoute(
      path: '/canvas',
      builder: (_, _) => const FittingPage(initialCanvas: true, standalone: true),
    ),
    GoRoute(path: '/growth', builder: (_, _) => const GrowthPage()),
    GoRoute(path: '/plans', builder: (_, _) => const PlansPage()),
    GoRoute(path: '/points', builder: (_, _) => const PointsLedgerPage()),
    GoRoute(path: '/earnings', builder: (_, _) => const EarningsPage()),
    GoRoute(path: '/privacy', builder: (_, _) => const PrivacyPage()),
    GoRoute(path: '/theme', builder: (_, _) => const ThemePage()),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => TabShell(shell: shell),
      branches: [
        StatefulShellBranch(
          navigatorKey: _shellKey,
          routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/wardrobe', builder: (_, _) => const WardrobePage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/fitting', builder: (_, _) => const FittingPage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/community', builder: (_, _) => const CommunityPage())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfilePage())],
        ),
      ],
    ),
  ],
);

class VestiaApp extends ConsumerWidget {
  const VestiaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final accent = kAccentPresets[settings.accentIndex.clamp(0, kAccentPresets.length - 1)].color;

    api.onUnauthorized = () {
      ref.read(authProvider.notifier).expire();
      if (router.state.matchedLocation != '/login') router.go('/login');
    };

    return MaterialApp.router(
      title: 'VESTIA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(dark: false, accent: accent),
      darkTheme: AppTheme.build(dark: true, accent: accent),
      themeMode: settings.dark ? ThemeMode.dark : ThemeMode.light,
      locale: settings.locale?.locale,
      supportedLocales: AppLocale.values.map((e) => e.locale).toList(),
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: const TextScaler.linear(1.0)),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
