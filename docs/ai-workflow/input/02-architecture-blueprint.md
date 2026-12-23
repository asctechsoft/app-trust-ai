# Architecture Blueprint

Theo `ASC-App-Base.md`. `asc_common` ghim commit `96a4c3b`, `dsp_base` ghim `153db65`.

```
presentation -> controller -> repository -> SQLite (services/storage)
                 services/application: rules (thuần), firebase, lifecycle, map, media
```

Khởi động: PrefStore -> ngôn ngữ -> runApp -> splash (StartupGate: mở DB, DI; lỗi thì thử lại).
Firebase (`DspFirebaseService`) chạy nền, không chặn.

## Quyết định và điểm lệch base
- Không backend: dữ liệu chỉ trên máy, nên không có `ApiClient`, outbox, sync.
- Không quảng cáo, không màn chọn ngôn ngữ (bản mẫu và nghiệp vụ không có).
- `applicationId` = `com.asc.trustai` cho cả 4 flavor (khớp google-services.json).
- Ngôn ngữ: đã lưu -> máy -> en. Mới dịch vi và en; 14 locale còn lại là bản sao tiếng Anh.
- Lối tắt vai chủ cơ sở / quản trị chỉ có khi `AppFigs.isShowTestOption` (ẩn ở flavor product).
- Ghim `mark` trong hình minh họa được thay bằng logo được cung cấp.
- "Gần bạn nhất" xếp theo khoảng cách thật (bản mẫu lấy 3 cơ sở đầu danh sách).
- Số điện thoại cho sửa được và có bước tạo hồ sơ cho số mới (theo nghiệp vụ; bản mẫu khóa số mẫu).

## Khác bản mẫu có chủ đích (theo tài liệu nghiệp vụ)
- Trường thêm: giờ mở, địa chỉ, ngày cập nhật giá, đơn vị giá; hồ sơ KYB (loại hình, mã số, địa chỉ, đại diện);
  lý do và mong muốn khi phản ánh; đơn vị bán khi thêm ngành; điều kiện gói dịch vụ.
- Nút thêm: "Chụp lại" / "Bỏ qua" ở eKYC, "Mở ứng dụng bản đồ", nhập nội dung mã, nhập địa chỉ tay, đổi số điện thoại.
- "Đánh giá lại" và thông báo lấy từ bài của chính người dùng, không dựng mẫu "Gara An Phát".
- Ô lọc để trống nghĩa là không giới hạn (bản mẫu điền 99999, ở đây là gợi ý mờ).
- Lối vào đăng nhập mở luồng số điện thoại / OTP thay cho ô OTP rút gọn.
