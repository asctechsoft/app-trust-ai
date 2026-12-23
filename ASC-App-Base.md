# ASC App Base

*Chuẩn nền để dựng app mới: kiến trúc, base chung và harness AI*

| Mục | Nội dung |
|---|---|
| Mục đích | Một file duy nhất để đọc trước khi làm app mới. Làm theo đúng file này thì app mới có cùng khung, cùng quy ước và cùng cách làm việc với AI như Gift Voice / muvik. |
| Bản tham chiếu | Gift Voice (`app-gift-flow/mobile`, commit `74d2295`) là implementation mẫu. Mọi đường dẫn trong file này lấy từ đó. |
| Từ khóa | **PHẢI** = bắt buộc, vi phạm là lỗi kiến trúc. **NÊN** = mặc định đúng, chỉ bỏ khi có lý do ghi lại. **TÙY** = chỉ làm khi app cần. |
| Ngày lập | 23/12/2026 |


## 0. Cách dùng file này

1. **Đọc mục 1–3** để hiểu các tầng và khung thư mục. Đây là phần không đổi giữa các app.
2. **Chạy checklist ở mục 12** theo thứ tự để tạo app mới. Mỗi bước trỏ tới mục giải thích.
3. **Trước khi code tính năng**, đọc mục 11 (harness) rồi làm 6 bước. Con người duyệt trước khi commit / push / gửi bản build.
4. Khi gặp chỗ file này chưa nói, mở code Gift Voice ở đường dẫn được nêu, làm theo mẫu đó, rồi **ghi bổ sung vào file này** để app sau không phải đoán.

> **Nguyên tắc gốc:** mỗi việc chỉ có **một cổng** (cờ build, prefs, log, vòng đời, ngôn ngữ, analytics, ads). Không rải truy cập trực tiếp plugin / SharedPreferences / appFlavor / WidgetsBinding trong màn hình.


## 1. Các tầng của nền chung

```mermaid
flowchart TB
  A["Tầng 4 · Tính năng của app (riêng từng app)"] --> B["Tầng 3 · Khung app dùng chung theo quy ước"]
  B --> C["Tầng 2 · dsp_base (Firebase, AdMob, consent)"]
  C --> D["Tầng 1 · asc_common (UI, locale, prefs, log...)"]
  D --> E["Flutter + Dart 3 + GetX + sqflite"]
```

*Hình 1. Bốn tầng + nền công nghệ. Phụ thuộc chỉ đi từ trên xuống dưới; tầng dưới không biết tầng trên.*

| Tầng | Là gì | Cách lấy về | Ai sửa |
|---|---|---|---|
| 1. asc_common | Package nội bộ `asctechsoft/asc_common` (v0.2.0). GetX là stack mặc định; **không** Riverpod, **không** flutter_screenutil. | Git dependency (README ghi `ref: main`). Gift Voice hiện dùng `path: ../../asc_common` (thư mục cạnh repo). | Sửa ở repo asc_common, không sửa bản copy trong app. |
| 2. dsp_base | Firebase (core, Crashlytics, Analytics, App Check, Remote Config) + AdMob + UMP consent + bootstrap có timeout + các widget ads `Dsp*`. Repo `asctechsoft/dsp_base_app`. | Git dependency **ghim commit** (Gift Voice: `ref: 153db65`). Đổi `ref` rồi `flutter pub get` để cập nhật. | Sửa ở repo dsp_base_app. |
| 3. Khung app | Các class nhỏ mà app nào cũng có, hiện **được sao chép theo quy ước** (cùng tên, cùng hành vi) ở mỗi app, chưa đóng gói thành package. | Sao chép từ app mẫu theo checklist mục 12. | Sửa trong app; thay đổi chung thì cập nhật file này và các app khác. |
| 4. Tính năng | Màn hình, controller, nghiệp vụ, model, backend riêng của từng app. | Tự viết, theo quy trình mục 11. | Nhóm làm app. |


### 1.1 asc_common cung cấp gì

| Nhóm | Thành phần | Dùng để |
|---|---|---|
| UI primitives | AppText, AppTextAutoResize, AppBox, AppRow/AppColumn, AppIcon, AppSpacer, AppDivider, AppTouchable, BottomSafeArea, StaggerReveal/StaggerColumn, AppSwitch | Khối giao diện chuẩn, ăn theo Theme của app gọi. |
| Bản địa hóa | AscLocale (XML → GetX `.tr`, `configure()` một lần), AscLocalizations + Delegate, LanguageNames | Nạp `values*/strings.xml`, đổi ngôn ngữ, tên ngôn ngữ. |
| Prefs | AscPrefs, AscPrefKey<T> | Khóa có kiểu cho SharedPreferences. |
| Thiết bị / mạng | AscPermissions, AscDeviceInfo, AscConnectivity (`onChanged`, `isOnline()`) | Quyền, thông tin máy, trạng thái mạng; thuần Dart. |
| Hạ tầng | AscLogger (có `onLog` nối Crashlytics), AscReview (in_app_review), AscShare, AscDateUtils | Log, đánh giá app, chia sẻ, ngày tháng theo locale. |
| Build | AscBuildFlavor (isAlpha / isDev / isProduct / isClaude / isShowTestOption) | Cờ flavor đọc qua dart-define. |

> **PHẢI** đặt `asc_common` theo cách build lặp lại được. Path dependency chỉ chạy khi thư mục `D:\App_Start\asc_common` nằm đúng vị trí tương đối; máy CI / máy khác sẽ không build được. **NÊN** chuyển sang git dependency ghim commit (như dsp_base) cho app mới. Đây là quyết định cần chốt chung cho mọi app ASC.


## 2. Khung thư mục chuẩn của app Flutter

```text
mobile/
├─ lib/
│  ├─ main.dart                # khởi động + đăng ký DI (mục 3)
│  ├─ configs/                 # app_config, app_figs, locale_config, pref_const, pref_defaults, ads_config
│  ├─ controller/              # GetxController theo cụm tính năng
│  ├─ models/{data_models,ui_models}/
│  ├─ presentation/            # screen_*/, dialogs/, common_components/
│  ├─ repository/              # truy cập dữ liệu theo thực thể (+ outbox nếu có backend)
│  ├─ services/
│  │  ├─ application/          # api, sync, notification, billing, ads, theme...
│  │  └─ storage/              # database_helper, schema, pref_store
│  ├─ tour/                    # tour_anchor, tour_controller, tour_overlay, tour_steps
│  ├─ utils/                   # app_log, app_localize, analytics, route_analytics, money, date...
│  ├─ values/                  # app_assets, app_colors, app_theme, app_pages, route_name
│  └─ xml_strings/values*/strings.xml   # 16 locale
├─ assets/{images/webp,lottie,videos}/
├─ android/ (flavors + google-services.json cục bộ), ios/
├─ tool/{check_strings.py, build/{build_helper.py, build_aab.py}}
├─ build.py                    # điểm vào build APK
├─ test/                       # logic thuần + widget test + ma trận QA
└─ CLAUDE.md                   # hướng dẫn cho AI trong thư mục này
```


### 2.1 Chiều phụ thuộc và trách nhiệm

| Lớp | Làm | Không làm |
|---|---|---|
| presentation | Dựng widget, đọc state qua `Obx`, gọi controller | Gọi DB / API / plugin trực tiếp; viết nghiệp vụ |
| controller | State + hành vi từng cụm tính năng; điều phối repository và service | Dựng widget; giữ BuildContext |
| services/application | Dịch vụ ứng dụng: API, sync, thông báo, billing, ads, theme, vòng đời | Giữ UI. Logic thuần cần test thì tách khỏi plugin |
| repository | Chỗ duy nhất biết SQL của thực thể; ghi bản ghi và dòng outbox trong cùng transaction | Gọi mạng |
| services/storage | SQLite (DatabaseHelper + Schema có `version`), PrefStore, secure storage | Chứa nghiệp vụ |

Chiều gọi: **presentation → controller → services → repository → storage**. Thực tế controller được phép gọi repository trực tiếp (không bắt buộc đi qua service); service là “dịch vụ ứng dụng”, không phải tầng nghiệp vụ bắt buộc.


## 3. Khởi động và dependency injection


### 3.1 Chuỗi khởi động chuẩn (main.dart)

1. `runZonedGuarded` bao toàn bộ; lỗi không bắt được ghi bằng `AppLog.error`. Khóa hướng dọc, đặt status bar.
2. `PrefStore.init()` → `initializeDateFormatting()` → `AppLocalize.ensureConfigured()` + `loadTranslations()`.
3. Nạp cấu hình mạng (`ApiClient.loadBaseUrl`: prefs → dart-define `API_BASE_URL`) nếu app có backend.
4. Khởi tạo bên ngoài: **AppCheckService.init**, **AppAds.init** (Firebase, AdMob, consent, Remote Config). **PHẢI** có timeout (~6 giây) và không ném lỗi; bước hỏng chỉ ghi log, app vẫn chạy.
5. Đăng ký service / repository / controller bằng `Get.put(..., permanent: true)` theo đúng thứ tự phụ thuộc (3.2).
6. `runApp` → `GetMaterialApp`: `initialRoute: /splash`, `getPages: AppPages.pages`, `routingCallback` (ads + analytics), `builder` bọc text scale, `TourOverlay`, `AppBannerHost`.

> Khoảng trống đã biết: Gift Voice `await` tuần tự mọi bước trước `runApp`, nên một plugin treo là màn trắng. muvik có `StartupGate` (vẽ frame đầu ngay, mỗi bước có timeout / critical / Retry). **NÊN** áp dụng StartupGate cho app mới.


### 3.2 Thứ tự đăng ký (mẫu)

```text
AppLifecycleService → TourController → ApiClient (+ BillingService nền)
→ OutboxRepository → các Repository → SettingsController → ThemeService.apply
→ SyncService → EventController → GiftController → RecordingController
→ GiftListController → PlanController → NotificationService → InvitationController
→ SurfaceUpdater → GoogleAuthService → ShellController
```

Quy tắc: thứ tự tuân theo phụ thuộc (repository trước controller dùng nó). Mọi thứ đăng ký ở đây là **permanent**, sống suốt vòng đời app; controller của riêng một màn thì dùng `BindingsBuilder` ở `AppPages`.


### 3.3 Splash và điều hướng đầu tiên

| Điều kiện | Đi tới |
|---|---|
| Chưa chọn ngôn ngữ và chưa onboarding | /language |
| Chưa xem onboarding | /onboarding |
| Chưa có dữ liệu bắt buộc (ví dụ sự kiện đầu tiên) | màn tạo đầu tiên |
| Còn lại | /shell (khung tab chính) |

Splash PHẢI try/catch phần nạp dữ liệu và có đường thử lại; không được kẹt vĩnh viễn nếu nạp lỗi. Route khai báo tập trung ở `values/route_name.dart` + `values/app_pages.dart`.


## 4. Các “cổng duy nhất”

Đây là phần quan trọng nhất của base. Mỗi việc đi qua đúng một cổng; code mới **PHẢI** dùng cổng, không đi vòng.

| Việc | Cổng duy nhất | Quy tắc |
|---|---|---|
| Cờ build / flavor | `AppFigs` (alias của AscBuildFlavor) | Không đọc `appFlavor` trực tiếp. `isShowTestOption` bật tính năng debug, id quảng cáo test. |
| Cấu hình lưu cục bộ | `PrefStore` + `PrefConst` + `PrefDefaults` | Thêm key ở PrefConst, mặc định ở PrefDefaults, đọc / ghi qua PrefStore (luôn truyền mặc định). Token / bí mật ở `flutter_secure_storage`. |
| Log | `AppLog` (bọc AscLogger) | `info` chỉ in khi debug; `error` có ngữ cảnh. Không đưa token hay dữ liệu cá nhân vào log. |
| Vòng đời app | `AppLifecycleService` | Observer duy nhất. Đăng ký bằng `addResumedListener / addBackgroundListener / addMetricsListener / addBrightnessListener` và hủy ở `dispose`; không tự `WidgetsBinding.addObserver`. |
| Chuỗi chữ / ngôn ngữ | `AppLocalize` + `AscLocale`; chuỗi `'key'.tr` | Không hard-code chữ hiển thị. Thứ tự chọn ngôn ngữ: đã lưu → ngôn ngữ máy → en_US. |
| Analytics | `Analytics` + `RouteAnalytics` (+ `docs/analytics_spec.md`) | Không gọi Firebase trực tiếp. Mục 7. |
| Quảng cáo | `AppAds` trên `dsp_base` | Phần riêng app: ad unit, danh sách route, điều kiện ẩn. Mục 7. |
| Mạng | `ApiClient` | Mọi request đi qua đây (header, auth, retry 401, timeout, lỗi chuẩn). Mục 5. |
| Màu / theme / route / asset | `AppColors`, `ThemeService`, `RouteName`, `AppAssets` | Không hard-code màu, đường dẫn route hay asset trong màn hình. |


## 5. Dữ liệu cục bộ và mạng (khi app có backend)

- **Local-first** (TÙY, nên dùng nếu app cần chạy offline): ghi SQLite trước, đẩy lên server qua **outbox**. Mỗi lần ghi, bản ghi (`synced=0`) và dòng outbox cùng nằm trong một transaction ở repository.
- **Đồng bộ idempotent:** `SyncService` debounce ~2 giây, đẩy bằng `PUT` theo id (hoặc DELETE), thứ tự cha trước con; lỗi 4xx một bản ghi chỉ đánh dấu failed, không chặn bản ghi khác. Xung đột *last-write-wins* theo `updated_at` do client gửi.
- **Schema SQLite có số phiên bản** (`Schema.version`), nâng bản bằng `ALTER TABLE`, mỗi lần nâng có test migration.
- **Giao thức:** JSON, header `x-correlation-id`, `x-firebase-appcheck`, `Authorization: Bearer`; timeout 20 giây. Lỗi chuẩn `{code, message, request_id}` map sang `ApiException` / `NetworkException`.
- **Xác thực:** guest theo `device_id` → JWT access ngắn hạn + refresh xoay vòng; 401 thì xác thực lại đúng một lần. Token ở secure storage.
- **Bí mật ở server:** khóa AI / API chỉ nằm ở backend (`.env`), không bao giờ trong app. Server là nơi quyết định cuối về gói dịch vụ, hạn mức, xác minh thanh toán; app chỉ cache để dựng UI.


## 6. Bản địa hóa

- **16 locale** cố định: en_US (dự phòng), vi_VN, ko_KR, ja_JP, zh_CN, zh_TW, id_ID, fr_FR, de_DE, es_ES, pt_PT, it_IT, ru_RU, tr_TR, ar_SA, fa_IR. Mỗi locale một thư mục `lib/xml_strings/values*/strings.xml`, khai báo đủ trong `pubspec.yaml` assets.
- **Chuỗi mới PHẢI** có ở `values/` (en) và `values-vi/`, rồi dịch các locale đã hỗ trợ (ko, ja, zh-CN, zh-TW, id). Locale chưa dịch tạm là bản sao tiếng Anh.
- **Kiểm tra:** `python tool/check_strings.py` (hoặc `python build.py check-strings`) duyệt **mọi** thư mục `values*`, báo lỗi khi key dùng trong code thiếu chuỗi hoặc sai placeholder.
- **NÊN** thêm cảnh báo “bản sao tiếng Anh” cho locale chưa dịch; muvik còn có `strings_src.py` + `gen_strings.py` sinh 16 file từ một nguồn, Gift Voice chưa có (16 XML sửa tay dễ lệch).
- Định dạng số, tiền, ngày **PHẢI** theo locale (NumberFormat / DateFormat), không cứng kiểu Việt. Locale RTL (ar, fa) cần component dùng `Directional`; hiện chưa đạt, ghi rõ nếu app phát hành ar / fa.


## 7. Quảng cáo, analytics và Firebase


### 7.1 Quảng cáo (AppAds trên dsp_base)

- App chỉ viết phần riêng: `ads_config.dart` (ad unit id), `AppAds` (danh sách route hiện banner, điều kiện Pro, interstitial splash / sau thao tác), factory native Kotlin riêng, `manifestPlaceholders["admobAppId"]`.
- Lớp dùng chung của dsp_base: `DspGlobalBanner + DspBannerHost` (banner ngoài Navigator), `DspNativeAdCard`, `DspFullScreenNativeAdScreen`, `DspActionInterstitial`, `DspAdFrequencyTracker`, `DspAdsConfig.extraHideCondition`.
- **Id thật chỉ ở flavor product;** mọi flavor khác dùng id test của Google (`useTestAdIds`) và App ID mẫu.
- **Ẩn toàn bộ ads** khi: flavor alpha, đã mua Pro, Remote Config `ads_enabled = false`, người dùng EEA từ chối đồng ý, hoặc SDK chưa khởi động xong. Interstitial có khoảng cách tối thiểu (3 phút) và trần mỗi ngày.


### 7.2 Analytics

- Mọi event đi qua `Analytics`: tên event 1–40 ký tự, bắt đầu bằng chữ, chỉ chữ / số / gạch dưới, không tiền tố `firebase_ google_ ga_`. Sai tên thì assert ở dev, bỏ event ở release.
- Tham số chỉ là **chuỗi**; số lượng gom thành dải (`countBucket`). **Tuyệt đối không** gửi dữ liệu cá nhân (tên người, số tiền, email, ghi chú, đường dẫn file).
- `RouteAnalytics.onRouting` gắn vào `routingCallback`, tự gửi `screen_view` cho mọi route có tên (bỏ qua dialog / bottom sheet). Tab trong shell ghi riêng bằng `Analytics.tabView`.
- Event mới: thêm helper trong `Analytics` + một dòng ở `docs/analytics_spec.md` + test ở `test/analytics_test.dart`. GA4 không đổi tên được event nên chốt tên trước khi phát hành.


### 7.3 Firebase

Một `google-services.json` dùng chung cho mọi flavor vì cùng `applicationId`; file này ở `android/app/`, **không commit**. App Check: product dùng Play Integrity, flavor khác dùng debug provider với `APPCHECK_DEBUG_TOKEN` (dart-define, không commit); lỗi lấy token không được chặn app.


## 8. Flavor, build và phân phối

| Hạng mục | Chuẩn |
|---|---|
| Flavor | `alpha`, `dev`, `product`, `claude` (một chiều `environment`), **cùng applicationId**; `-alpha / -dev / -claude` thêm `versionNameSuffix`. Cleartext HTTP chỉ ở manifest alpha / claude / debug / dev, không ở product. |
| Chạy thử | `flutter run --flavor dev --dart-define=API_BASE_URL=http://10.0.2.2:3000` (emulator). Flavor là tham số bắt buộc. |
| Build APK | `python build.py` (menu) hoặc `python build.py dev release` → `tool/build/build_helper.py`: tăng version (`build_version.txt` + build number), tạo release notes từ git, `flutter build apk`, gắn dart-define, phân phối Firebase App Distribution / Telegram / email, log `build_run.log`. |
| Build Play Store | `python tool/build/build_aab.py` (product, release); cần `android/key.properties` để ký đúng, thiếu thì ký debug và Play sẽ từ chối. |
| dart-define | `API_BASE_URL`, `GOOGLE_SERVER_CLIENT_ID` (Web client ID, không phải bí mật), `APPCHECK_DEBUG_TOKEN` (chỉ non-product). Bản product **PHẢI** trỏ API thật, không để địa chỉ emulator. |
| Android | compileSdk 37 (khớp muvik), desugaring bật (java.time), release `isMinifyEnabled + isShrinkResources` + proguard-rules, ADMOB_APP_ID truyền bằng `-P` hoặc `gradle.properties` (git-ignored). |


### 8.1 File cục bộ, không bao giờ commit

- `android/app/google-services.json` (thiếu thì build lỗi) · `android/key.properties` + keystore · `tool/build/build_secrets.json` (Telegram, email) · `tool/build/build_auth.json` (service account App Distribution) · `backend/.env` · `build_run.log`.
- Không có bí mật nào trong code hoặc build script: lấy từ biến môi trường hoặc các file git-ignored ở trên. Không commit khóa API, token, keystore, service account.


## 9. Kiểm thử và chất lượng

| Loại | Phạm vi | Ghi chú |
|---|---|---|
| Logic thuần | Hàm / class tách khỏi plugin: parse, quyết định lưu, quiet hours, pick event, crop, keyboard inset, plan limits, currency, analytics | Nhanh, không cần UI. Mỗi AC / BR nên có ít nhất một test. |
| Widget test | Từng màn, dark mode, ngôn ngữ, hộp thoại; xuất ảnh chụp để xem bằng mắt | `ui_screens_test.dart` là mẫu (harness pumpShot). |
| Ma trận QA | Mỗi màn × 3 cấu hình: sáng 390×844 / tối 360×640 chữ 1,3× / sáng 430×932 chữ 0,9×; tiêu chí không exception, không overflow | `qa_screens_matrix_test.dart`, `qa_flows_test.dart`; báo cáo ở `docs/qa/qa-report.md`. |
| Migration DB | Mỗi lần tăng `Schema.version` | `db_migration_test.dart`. |
| Backend | Unit (AI, số tiền, FX, billing, plan-limits, App Check) + e2e trên sql.js với AI mock | `npm run build && npm test`. |

**Cổng chất lượng cứng** (chi tiết mục 11.5): `flutter analyze` sạch lỗi và cảnh báo, `flutter test` pass hết, `check_strings` sạch, không lộ bí mật. Báo cáo trung thực phần chưa kiểm chứng (thiết bị thật, AI thật, thông báo, widget, camera, build APK).

> Lưu ý khi chạy test: `flutter pub get` / `flutter test` có thể sửa `pubspec.lock` theo phiên bản Flutter của máy. Chỉ commit lock khi thật sự đổi dependency, và không để nó nâng các gói bundled của SDK ngoài ý muốn.


## 10. Phần chung giữa các app, phần riêng của từng app

| Chung (làm giống nhau ở mọi app) | Riêng (mỗi app tự quyết) |
|---|---|
| Khung thư mục, chuỗi khởi động, DI permanent, splash rẽ nhánh | Tính năng, màn hình, controller nghiệp vụ, model |
| PrefStore / AppLog / AppLifecycleService / AppFigs / AppLocalize | Business rules BR-xx, đặc tả F-xx, hạn mức gói, giá |
| asc_common + dsp_base (Firebase, ads, consent) | Ad unit id, route hiện banner, điều kiện Pro, Remote Config key |
| 16 locale XML, check_strings | Nội dung chuỗi, ngôn ngữ nào đã dịch thật |
| Analytics gate + RouteAnalytics + spec | Danh sách event cụ thể |
| Flavor, build.py, build_helper, build_aab | applicationId, app name, danh sách tester, kênh thông báo |
| Harness: CLAUDE.md, skill, 6 bước, template, quality gate | Nội dung input (spec, data model, BR) của app |


## 11. Harness: cách làm việc với AI

Harness là bộ khung để AI hiện thực hóa thiết kế và sinh mã theo **một chuẩn chung**, mọi thay đổi đi qua cùng một luồng. Áp dụng cho cả `mobile/` và `backend/`, và mọi app cùng base ASC dùng chung quy trình này.


### 11.1 Sáu bước, AI hỗ trợ, con người quyết định

```mermaid
flowchart LR
  S1[1 Plan & Task Decomposition] --> S2[2 Build Context] --> S3[3 Implement] --> S4[4 Test] --> S5[5 Review] --> S6[6 Quality Gate]
  S6 --> OUT[Ready for Quality Assurance]
```

*Hình 2. Sáu bước; hàng dưới là việc của con người ở từng bước.*

| Bước | AI làm | Người làm | Sản phẩm |
|---|---|---|---|
| 1. Plan & Task Decomposition | Chia yêu cầu thành task nhỏ, độc lập; tính năng mới thì cập nhật spec (F-xx + AC) trước | Duyệt phạm vi | `coding-plan.md` |
| 2. Build Context | Gom đúng file / spec / BR / API cho từng task; chỉ đọc và sửa những gì task cần | Kiểm đủ / thiếu | `development-context.md` |
| 3. Implement | Viết code theo kiến trúc phân lớp và các cổng duy nhất; không đụng ngoài phạm vi task | Review diff | Source code |
| 4. Test | Thiết kế và chạy unit test cho từng AC / BR; chạy analyze, test, check_strings, build backend | Xem ca thiếu | `test-results.md` |
| 5. Review | Tự review diff theo danh mục; sửa các mục mức Cao | Validate | `ai-review-summary.md` |
| 6. Quality Gate | Chấm theo checklist | **Approve / Decide** trước khi commit, push, deploy, gửi bản build | `quality-gate.md` |

> **PHẢI:** không code khi chưa có coding-plan được duyệt (đợt nhỏ: plan 5 dòng trong development-context). Không commit / push / deploy / gửi build khi người chưa Approve. AI hỗ trợ xuyên suốt (Analyze, Generate, Suggest, Evaluate); con người làm chủ (Review, Validate, Approve, Decide).


### 11.2 Bộ file của harness (chia thứ gì ở đâu)

```text
<repo>/
├─ CLAUDE.md                          # tóm tắt repo, trỏ tới quy trình 6 bước
├─ mobile/CLAUDE.md                   # lệnh, kiến trúc, file cục bộ, quy ước riêng của mobile
├─ backend/README.md                  # chạy, test, triển khai backend
├─ .claude/skills/ai-dev-workflow/
│  └─ SKILL.md                        # skill chạy lần lượt 6 bước
└─ docs/
   ├─ ai-workflow/
   │  ├─ README.md                    # quy trình, bảng input / bước / output
   │  ├─ input/                       # ĐẦU VÀO (nguồn sự thật)
   │  │  ├─ 01-specification-package.md      # F-xx + tiêu chí nghiệm thu AC
   │  │  ├─ 02-architecture-blueprint.md     # kiến trúc, khởi động, DI
   │  │  ├─ 04-data-model-and-apis.md        # data model, API
   │  │  └─ 05-business-rules-and-constraints.md  # BR-xx, ràng buộc
   │  ├─ templates/                   # 5 mẫu: coding-plan, development-context, test-results,
   │  │                               #         ai-review-summary, quality-gate
   │  ├─ output/<yyyy-mm-dd>-<tên>/   # ĐẦU RA mỗi đợt thay đổi (Development Package)
   │  └─ specs/                       # improvement-backlog (IMP-xx), contract-gaps
   ├─ analytics_spec.md               # danh sách event analytics
   └─ qa/qa-report.md                 # báo cáo QA toàn app
```

| Thành phần | Vai trò | Cập nhật khi nào |
|---|---|---|
| CLAUDE.md (gốc) | Điểm vào cho AI: nêu quy trình 6 bước, nơi đặt input / template, dùng skill, con người Approve | Hiếm khi đổi |
| mobile/CLAUDE.md | Lệnh chạy / build / test, kiến trúc tóm tắt, danh sách file cục bộ git-ignored, quy ước base chung | Khi đổi lệnh hoặc quy ước |
| Skill ai-dev-workflow | Đóng gói 6 bước thành lệnh AI gọi được; là bản thực thi của README | Khi đổi quy trình |
| input/01 Spec | Tính năng F-xx và AC; **cập nhật trước khi code** tính năng mới | Mỗi tính năng mới / đổi hành vi |
| input/02 Blueprint | Quyết định kiến trúc mới | Khi đổi kiến trúc |
| input/05 Business rules | Quy tắc nghiệp vụ BR-xx, đánh số tiếp | Khi thêm / đổi quy tắc |
| templates/ | Mẫu điền cho từng bước | Hiếm khi đổi |
| output/<ngày>-<tên>/ | Dấu vết từng đợt: ngữ cảnh, kế hoạch, test, review, gate | Mỗi đợt thay đổi, không sửa lại sau khi chốt |


### 11.3 Cách chia việc (task decomposition)

- Mỗi task **nhỏ, độc lập**, chạy được riêng, có **tiêu chí xong (AC)**, **cách kiểm** (test hoặc lý do không test), **phụ thuộc** và trạng thái. Điền bảng `T1…Tn` trong coding-plan và chốt **thứ tự thực hiện**.
- Mỗi coding-plan có **kế hoạch lùi (rollback)**: thường là `git revert` commit của đợt; nêu rõ nếu có đổi schema / API / pref thì xử lý thế nào.
- Build Context cho từng task chỉ liệt kê: mục tiêu, F-xx / AC, BR-xx, bảng / endpoint liên quan, **file sẽ đụng tới** (kèm lý do), **không được đụng**, rủi ro và giả định.
- Phân biệt mã: **F-xx** tính năng, **AC** tiêu chí nghiệm thu, **BR-xx** quy tắc nghiệp vụ, **IMP-xx** mục backlog cải tiến, **T-n** task trong một đợt, **C-xx** ràng buộc chung.
- Việc độc lập hoàn toàn (không cùng file, không phụ thuộc kết quả nhau) có thể giao cho phiên / subagent riêng; việc sửa cùng tệp đi tuần tự. Phiên đang code không tự động cho phiên khác commit hay push.


### 11.4 Gói đầu ra của một đợt (Development Package)

Thư mục `docs/ai-workflow/output/<yyyy-mm-dd>-<tên>/` gồm `development-context.md`, `coding-plan.md`, nguồn thay đổi (commit), `test-results.md`, `ai-review-summary.md`, `quality-gate.md` → trạng thái **Ready for Quality Assurance**. Đợt nhỏ có thể gộp bớt nhưng vẫn phải có coding-plan và quality-gate.


### 11.5 Quality Gate (cổng chất lượng)

| # | Tiêu chí |
|---|---|
| 1 | `flutter analyze` không lỗi, không cảnh báo |
| 2 | `flutter test` pass toàn bộ |
| 3 | `py tool/check_strings.py` sạch; chuỗi mới có vi + en (+ các locale đã dịch) |
| 4 | Backend: `npm run build`, unit + e2e pass (nếu đụng backend) |
| 5 | Không có bí mật trong diff (keystore, token, google-services.json, build_run.log) |
| 6 | Mọi AC của task có test hoặc ghi chú vì sao chưa |
| 7 | AI Review Summary: không còn mục mức Cao chưa xử lý |
| 8 | Tài liệu đã cập nhật (spec / blueprint / BR) |
| 9 | Build release chạy được, đã gửi Firebase (nếu là đợt phát hành) |

Quyết định cuối: **Approve → Ready for Quality Assurance** hoặc quay lại bước ghi rõ. Dòng người duyệt / ngày để trống cho đến khi con người ký.


### 11.6 Danh mục AI phải soi khi review

- Đúng / sai logic, async và vòng đời (dispose, mounted, await).
- Bảo mật và riêng tư: bí mật, log dữ liệu cá nhân, quyền, thông báo hiện số tiền trên màn hình khóa.
- Hiệu năng: rebuild, danh sách dài (dùng builder / sliver), kích thước ảnh, khởi động.
- Quy ước: cấu trúc thư mục, các cổng duy nhất, chuỗi `.tr`, nút chính một dòng.
- Đa ngôn ngữ: chuỗi tràn dòng, định dạng ngày / tiền theo locale, RTL.
- Test: đủ ca chính và ca lỗi. Báo trung thực phần chưa kiểm chứng.


## 12. Checklist dựng app mới

Làm lần lượt. Mỗi bước xong thì chạy `flutter analyze`; cuối cùng chạy Quality Gate.

1. **Tạo repo** monorepo `mobile/` (+ `backend/` nếu cần). Sao chép khung từ app mẫu (mục 2): cây thư mục, `analysis_options.yaml`, `tool/`, `build.py`.
2. **Đặt định danh:** package name, `applicationId`, `namespace`, tên app, `package_name` trong `build.py`; icon launcher.
3. **pubspec.yaml:** `sdk: ^3.13.3`; thêm `asc_common` (nên git + ghim commit) và `dsp_base` (git, ghim commit); chỉnh version Firebase khớp dsp_base; khai báo assets cho đủ 16 thư mục `values*`.
4. **Android:** 4 flavor alpha / dev / product / claude cùng applicationId; compileSdk 37; desugaring; minify + proguard cho release; `manifestPlaceholders["admobAppId"]`.
5. **Firebase:** tạo project, đặt `android/app/google-services.json` (git-ignored); thêm file này vào mục “file cục bộ” trong `mobile/CLAUDE.md`.
6. **Chép các cổng duy nhất** (mục 4): AppFigs, PrefStore + PrefConst + PrefDefaults, AppLog, AppLifecycleService, AppLocalize + AppLocaleConfig, Analytics + RouteAnalytics, ThemeService + AppColors + AppTheme.
7. **main.dart** theo mục 3: khởi động có timeout cho bước ngoài (NÊN dùng StartupGate), DI permanent đúng thứ tự, `GetMaterialApp` với `routingCallback` và `builder`.
8. **Splash + onboarding + chọn ngôn ngữ** theo mục 3.3; `RouteName` + `AppPages`; shell tab nếu app có nhiều tab.
9. **Bản địa hóa:** tạo `values/` + `values-vi/` trước, sao ra đủ 16 thư mục; chạy `check_strings.py`.
10. **Ads (nếu có):** `ads_config.dart` + `AppAds` + `AppBannerHost`; id test ở mọi flavor trừ product.
11. **Build tooling:** chỉnh `build.py` (package, tester, email); tạo `build_secrets.json` / `build_auth.json` cục bộ nếu cần phân phối; thử `python build.py dev release`.
12. **Harness:** chép `CLAUDE.md`, `mobile/CLAUDE.md`, `.claude/skills/ai-dev-workflow`, `docs/ai-workflow/{README,templates}`; viết `input/01` (spec), `02` (blueprint), `05` (BR) cho app mới trước khi code tính năng.
13. **.gitignore:** `google-services.json`, `key.properties`, `build_secrets.json`, `build_auth.json`, `.env`, `build_run.log`.
14. **Smoke test:** chạy được flavor dev trên emulator; `flutter test` pass; ma trận QA 3 cấu hình cho màn đầu tiên.
15. **Từ đây** mọi tính năng đi qua 6 bước ở mục 11; người Approve trước commit / push / gửi build.


## 13. Điểm đã biết cần chốt cho base

| Vấn đề | Hiện trạng | Đề xuất |
|---|---|---|
| asc_common | Gift Voice dùng path dependency; README của asc_common ghi git `ref: main` | Git dependency ghim commit cho mọi app |
| Tầng 3 (khung app) | Sao chép theo quy ước ở từng app, dễ lệch | Cân nhắc template repo hoặc đưa các class chung vào package |
| Khởi động | Gift Voice chạy tuần tự trước runApp; muvik có StartupGate | Áp dụng StartupGate cho app mới |
| Chuỗi | 16 XML sửa tay (không có gen_strings); 9 locale còn là bản sao tiếng Anh | Thêm gen_strings + cảnh báo bản sao tiếng Anh |
| Docs | Chưa có `screen_map.md` (Figma key → file → route → state) như muvik | Tạo từ `app_pages.dart` |
| RTL | ar / fa có trong danh sách nhưng component dùng left / right cứng | Chuyển component chung sang Directional trước khi phát hành ar / fa |
| Build trên máy | Flutter mới (3.50) yêu cầu Gradle ≥ 9.3.1 trong khi project dùng Gradle 8.14 / AGP 8.11 | Chốt một phiên bản Flutter / Gradle chung cho cả nhóm |

> File này tổng hợp từ: asc_common (README, CHANGELOG, pubspec), pubspec và code của Gift Voice, `docs/ai-workflow/*`, `mobile/CLAUDE.md`. Phần so sánh với muvik lấy theo blueprint (muvik không có trên máy lập tài liệu). Chưa kiểm chứng: build trên máy khác, chạy trên thiết bị thật.

