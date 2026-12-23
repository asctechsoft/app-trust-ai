# QA report — 2026-12-23

Bản: `dev release` 1.0.0+1. Thiết bị: máy ảo Android 15 (Pixel 6, x86_64).

## Đã chạy trên máy ảo (bản release)
Cài sạch, giới thiệu, đăng nhập OTP, vị trí, trang chủ, bản đồ, chi tiết, cách tính điểm, lọc, thêm địa điểm,
trợ lý, quét mã, eKYC, khiếu nại, KYB, kiểm duyệt, nhật ký, tạo QR rồi đăng bài với vai khách,
chọn ảnh và đăng bài, mở lại app còn dữ liệu, "Mở ứng dụng bản đồ" mở Google Maps. Không crash.

## Chưa kiểm chứng
- Điện thoại thật (mới chỉ máy ảo x86_64).
- Dữ liệu Firebase Analytics / Crashlytics có lên console hay không.
- TC-15: mạng yếu, ngoại tuyến.
- So hình từng màn làm bằng mắt, không so pixel; không phải màn nào cũng chụp trên máy (còn lại do ma trận widget test).
- 14 ngôn ngữ ngoài vi/en đang là bản tiếng Anh.
- Flavor product chưa build.
