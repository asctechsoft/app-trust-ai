import 'package:asc_common/asc_common.dart';
import 'package:flutter/foundation.dart';

/// Log tập trung. Không đưa token, OTP hay dữ liệu cá nhân vào message.
class AppLog {
  AppLog._();
  static final AscLogger _log = AscLogger();

  static void info(String message) {
    if (kDebugMode) debugPrint(message);
  }

  static void error(String hint, Object error, [StackTrace? stack]) => _log.error(hint, error, stack);
}
