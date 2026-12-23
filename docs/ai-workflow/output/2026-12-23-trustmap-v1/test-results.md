# Unit Test Results — TrustMap v1

| Lệnh | Kết quả |
|---|---|
| `flutter analyze` | sạch |
| `flutter test --flavor dev` | 41/41 pass |
| `python tool/check_strings.py` | 409 khóa, 16 locale đủ khóa |
| `flutter build apk --flavor dev --release` | thành công (58 MB) |

`test/rules_and_data_test.dart` (luật, repository theo TC), `test/flows_test.dart` (luồng UI),
`test/screens_matrix_test.dart` (41 màn x 3 cỡ máy / cỡ chữ).

Chi tiết chạy trên máy ảo và phần chưa kiểm chứng: `docs/qa/qa-report.md`.
