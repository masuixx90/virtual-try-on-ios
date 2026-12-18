import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vestia/core/i18n/app_localizations.dart';
import 'package:vestia/core/storage/local_store.dart';
import 'package:vestia/core/theme/app_theme.dart';
import 'package:vestia/features/theme/theme_page.dart';

void main() {
  testWidgets('ThemePage renders 5 accents and 3 languages in dark mode', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.init();
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
          supportedLocales: AppLocale.values.map((e) => e.locale).toList(),
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.build(dark: true, accent: kGold),
          home: const ThemePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('香槟金'), findsOneWidget);
    expect(find.text('墨玉绿'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('简体中文'), findsOneWidget);
    expect(find.text('繁體中文'), findsOneWidget);
  });
}
