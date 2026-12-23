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
