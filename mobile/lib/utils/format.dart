import 'package:intl/intl.dart';
import 'package:get/get.dart';

/// Định dạng số, tiền, ngày theo locale đang dùng.
class Fmt {
  Fmt._();

  static String get _locale => Get.locale?.toString() ?? 'en_US';

  static String number(num v) => NumberFormat.decimalPattern(_locale).format(v);
  static String money(int vnd) => '${number(vnd)}đ';
  static String stars(double v) => NumberFormat('0.0', _locale).format(v);
  static String date(DateTime d) => DateFormat.yMd(_locale).format(d);
  static String dateTime(DateTime d) => '${DateFormat.yMd(_locale).format(d)} ${DateFormat.Hm(_locale).format(d)}';
}
