/// Tham số đề xuất trong tài liệu nghiệp vụ (cần chốt trước khi phát hành).
class AppConfig {
  AppConfig._();

  static const String demoPhone = '0900000128';
  static const String demoUserName = 'Minh Anh';
  static const String demoOtp = '123456';
  static const Duration otpTtl = Duration(minutes: 2);
  static const int otpMaxAttempts = 5;
  static const int otpMaxResend = 3;

  static const Duration qrTtl = Duration(hours: 24);
  static const Duration splashDelay = Duration(milliseconds: 2100);
  static const Duration startupTimeout = Duration(seconds: 6);
  static const String consentVersion = '2026-12';
  static const String region = 'Tây Mỗ';

  /// Chủ mẫu quản lý Cùi Bưởi Nhà Nông.
  static const int demoOwnerPlaceId = 2;
}
