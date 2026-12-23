import 'package:asc_common/asc_common.dart';

/// Cờ flavor: chỗ duy nhất biết app đang chạy bản nào.
class AppFigs {
  AppFigs._();

  static const bool isProduct = AscBuildFlavor.isProduct;

  /// Lối tắt demo (vai chủ cơ sở / quản trị) chỉ có ngoài bản product.
  static const bool isShowTestOption = AscBuildFlavor.isShowTestOption;
}
