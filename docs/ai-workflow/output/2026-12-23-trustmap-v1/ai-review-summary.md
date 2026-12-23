# AI Review Summary — TrustMap v1

Phạm vi review: toàn bộ `mobile/`.

| Mức | Nơi | Vấn đề | Xử lý | Test |
|---|---|---|---|---|
| Cao | biz/admin screens | Back khỏi vai demo vẫn giữ quyền chủ cơ sở / quản trị | Đã sửa (`DemoRoleScope`) | flows: Back trả vai |
| Cao | review/case repository | Bài ẩn nạp cho mọi vai; chủ cơ sở thấy SĐT trong mong muốn | Đã sửa | rules: moderationList |
| Cao | đăng nhập | Mất đích và tham số (mã QR, cơ sở) sau khi đăng nhập | Đã sửa | flows: QR rồi đăng nhập |
| Cao | phản ánh | Không ghi mã bài bị phản ánh | Đã sửa | flows: mã bài |
| TB | quét mã | Nút Trust ID TM-1001 mở nhầm cơ sở | Đã sửa | flows: TM-1001 |
| TB | OTP | `0900...` và `900...` thành hai tài khoản | Đã sửa | flows |
| TB | gói dịch vụ | Hủy gói mất quyền ngay | Đổi thành dừng gia hạn | flows: chủ mua gói |
| Thấp | chi tiết | Câu chữ nút lệch bản mẫu | Đã sửa | – |

## Còn lại (chưa sửa, cần người quyết)
- APK ký bằng khóa debug: chưa có keystore phát hành.
- 14 ngôn ngữ ngoài vi/en đang là bản tiếng Anh.
- Ứng dụng theo ngôn ngữ máy: máy tiếng Anh sẽ hiện tiếng Anh.

## Phát hiện khi chạy bản release / trên máy
| Mức | Vấn đề | Xử lý |
|---|---|---|
| Cao | APK release crash khi mở: R8 bỏ constructor `WorkDatabase_Impl` | Thêm keep rule trong `proguard-rules.pro`, đã cài lại và chạy |
| Thấp | Nhật ký hiện mã hành động thô | Thêm chuỗi `log_*` |
| Thấp | Ảnh đầu trang chi tiết, nền ô ghim lệch bản mẫu | Đã sửa |

## Vòng so hình 41 màn (ảnh app cạnh ảnh bản mẫu)
Đã sửa: tiêu đề giữa thanh trên, thứ tự màn giới thiệu, nút nhỏ nằm trong dòng, nút "Cách tính", khung nét đứt,
nhãn và sọc ô ghim, tiêu đề thừa ở 4 màn, hai khối eKYC/KYB ở trung tâm vận hành, ảnh đầu trang chi tiết.
Khác biệt giữ lại: xem `input/02-architecture-blueprint.md`.
