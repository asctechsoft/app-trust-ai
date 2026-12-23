# Specification Package

41 mã màn hình; AC lấy từ ca kiểm thử TC trong tài liệu nghiệp vụ.

| F | Tính năng | Màn | AC |
|---|---|---|---|
| F-01 | Khởi động, làm quen | splash intro welcome | TC-02A/B |
| F-02 | Đăng nhập OTP, vị trí | phone otp login location | TC-03A/B |
| F-03 | Khám phá, tìm kiếm, bản đồ | home map filter | TC-04A/B |
| F-04 | Cơ sở | add detail route | TC-05A/B |
| F-05 | Bài đánh giá | post mine | TC-06A/B |
| F-06 | Bảng tin, sau mua | feed comment saved later alerts | TC-07A/B |
| F-07 | Định danh, quyền riêng tư | me kyc face privacy | TC-08A/B |
| F-08 | Chủ cơ sở | biz kyb edit manage | TC-09A/B |
| F-09 | QR, mã vạch | qr scan product | TC-10A/B |
| F-10 | Điểm uy tín, trợ lý | score ai | TC-11A/B |
| F-11 | Phản ánh, kháng nghị | report cases | TC-12A/B |
| F-12 | Gói dịch vụ | plans pay | TC-13A/B |
| F-13 | Kiểm duyệt, quản trị | admin category mod logs | TC-01A/B, TC-14A/B |

## Giả lập trong v1 (đúng như bản mẫu)
OTP (123456), eKYC/khuôn mặt, quét camera, thanh toán, trợ lý AI (lọc + sắp xếp cục bộ), bản đồ minh họa,
khoảng cách cố định, số liệu chủ cơ sở.

## Chưa làm (cần backend)
Đồng bộ nhiều máy, thông báo đẩy và nhắc hẹn giờ, đối tác eKYC, cổng thanh toán, GPS thật,
đề xuất sửa địa chỉ có bằng chứng (hiện dùng màn phản ánh), hợp nhất cơ sở trùng,
TC-15 (chạy lại toàn bộ ca trên mạng yếu; đo tỷ lệ).
