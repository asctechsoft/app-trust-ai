import 'dart:ui';

import 'package:asc_common/asc_common.dart';

import '../configs/locale_config.dart';
import '../configs/pref_const.dart';
import '../services/storage/pref_store.dart';

/// Thứ tự chọn ngôn ngữ: đã lưu -> ngôn ngữ máy -> tiếng Anh.
class AppLocalize {
  AppLocalize._();

  static const Locale fallbackLocale = AppLocaleConfig.fallbackLocale;

  static Future<Locale> ensureConfigured() async {
    AppLocaleConfig.configure();
    final saved = PrefStore.getString(PrefConst.language, '');
    final locale = AppLocaleConfig.supportedLocales.firstWhere(
      (l) => l.toString() == saved,
      orElse: () => AscLocale.bestSupportedMatchFor(AscLocale.getSystemLocale()),
    );
    await AscLocale.setAppLocale(locale);
    return locale;
  }

  static Future<void> loadTranslations() => AscLocale.loadTranslations();
}
