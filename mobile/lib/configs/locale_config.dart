import 'dart:ui';

import 'package:asc_common/asc_common.dart';

import 'pref_const.dart';

/// 16 ngôn ngữ chuẩn của ASC base, mỗi locale một thư mục `lib/xml_strings/values*/`.
class AppLocaleConfig {
  AppLocaleConfig._();

  static const Locale fallbackLocale = Locale('en', 'US');

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en', 'US'),
    Locale('vi', 'VN'),
    Locale('ko', 'KR'),
    Locale('ja', 'JP'),
    Locale('zh', 'CN'),
    Locale('zh', 'TW'),
    Locale('id', 'ID'),
    Locale('fr', 'FR'),
    Locale('de', 'DE'),
    Locale('es', 'ES'),
    Locale('pt', 'PT'),
    Locale('it', 'IT'),
    Locale('ru', 'RU'),
    Locale('tr', 'TR'),
    Locale('ar', 'SA'),
    Locale('fa', 'IR'),
  ];

  static void configure() => AscLocale.configure(
        supportedLocales: supportedLocales,
        languagePrefKey: PrefConst.language,
        followSystemPrefKey: PrefConst.followSystemLanguage,
      );
}
