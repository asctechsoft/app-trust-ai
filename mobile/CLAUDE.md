# CLAUDE.md (mobile)

## Lệnh
```bash
flutter pub get
flutter run --flavor dev            # flavor bắt buộc: alpha | dev | product | claude
flutter analyze
flutter test --flavor dev           # cần flavor để có lối tắt đổi vai demo
python tool/gen_strings.py          # sinh 16 strings.xml từ tool/strings_src.txt
python tool/check_strings.py
python build.py dev release         # kiểm chuỗi, analyze, test rồi build APK
```

## Kiến trúc
GetX + sqflite, `presentation/ -> controller/ -> repository/ -> services/storage/`; luật thuần ở
`services/application/rules.dart`. Quyền kiểm ở repository (`Actor`), không chỉ ẩn menu.
Cổng duy nhất: `AppFigs`, `PrefStore`, `AppLog`, `AppLifecycleService`, `AppLocalize`, `Analytics`,
`AppColors`, `RouteName`, `AppAssets`.

## File cục bộ (git-ignored)
- `android/app/google-services.json` - Firebase project `trust-map-ai`; thiếu thì build lỗi.
- `android/key.properties` + keystore - chưa có; bản release đang ký bằng khóa debug.

## Lưu ý
- Flutter 3.50: Gradle 9.5, AGP 9.3.1, Kotlin 2.4.20.
- Không có quảng cáo. `dsp_base` chỉ dùng cho Firebase; App ID AdMob mẫu trong manifest để SDK không crash.
