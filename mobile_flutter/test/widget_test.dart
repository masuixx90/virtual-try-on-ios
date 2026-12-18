import 'package:flutter_test/flutter_test.dart';
import 'package:vestia/core/i18n/app_localizations.dart';
import 'package:vestia/core/utils/json_utils.dart';
import 'package:vestia/shared/widgets.dart';

void main() {
  test('AppLocale resolves system language tags', () {
    expect(AppLocaleX.fromCode('zh-Hant-TW'), AppLocale.zhHant);
    expect(AppLocaleX.fromCode('zh-Hant-HK'), AppLocale.zhHant);
    expect(AppLocaleX.fromCode('zh-CN'), AppLocale.zhHans);
    expect(AppLocaleX.fromCode('en-US'), AppLocale.en);
    expect(AppLocaleX.fromCode('fr-FR'), AppLocale.zhHans);
  });

  test('three-language strings are complete for core keys', () {
    for (final key in ['tabHome', 'tabWardrobe', 'tabFitting', 'tabCommunity', 'tabProfile', 'loginBtn', 'deleteAccount']) {
      for (final locale in AppLocale.values) {
        final text = AppStrings(locale).t(key);
        expect(text, isNotEmpty);
        expect(text, isNot(key));
      }
    }
    expect(AppStrings(AppLocale.en).t('tabFitting'), 'Atelier');
    expect(AppStrings(AppLocale.zhHant).t('tabWardrobe'), '衣櫥');
  });

  test('badge assets map to 15 bundled transparent PNGs', () {
    expect(badgeAssetForLevel(1), 'assets/badges/lv1.png');
    expect(badgeAssetForLevel(9), 'assets/badges/lv7.png');
    expect(badgeAssetForTitle('T03'), 'assets/badges/t03.png');
    expect(badgeAssetForTitle('title_8'), 'assets/badges/t08.png');
    expect(badgeAssetForTitle(null), 'assets/badges/t01.png');
  });

  test('numeric helpers format points and money', () {
    expect(intOf('42'), 42);
    expect(intOf(null, 7), 7);
    expect(money(699), '¥6.99');
    expect(compactNumber(12000), '1.2w');
    expect(listOfMaps({'a': 1}), isEmpty);
    expect(listOfMaps([{'a': 1}]).first['a'], 1);
  });
}
