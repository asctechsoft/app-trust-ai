import 'package:shared_preferences/shared_preferences.dart';

/// Cổng duy nhất vào SharedPreferences.
class PrefStore {
  PrefStore._();

  static SharedPreferences? _prefs;

  static Future<void> init() async => _prefs = await SharedPreferences.getInstance();

  static SharedPreferences get _p => _prefs ?? (throw StateError('PrefStore.init() must complete before use'));

  static bool getBool(String key, bool fallback) => _p.getBool(key) ?? fallback;
  static int getInt(String key, int fallback) => _p.getInt(key) ?? fallback;
  static String getString(String key, String fallback) => _p.getString(key) ?? fallback;

  static Future<void> setBool(String key, bool value) => _p.setBool(key, value);
  static Future<void> setInt(String key, int value) => _p.setInt(key, value);
  static Future<void> setString(String key, String value) => _p.setString(key, value);
  static Future<void> remove(String key) => _p.remove(key);
}
