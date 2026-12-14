# Crash, analytics & monitoring – mẫu chi tiết

Ký hiệu: ◻ = chưa chạy (cần dự án Firebase/Sentry thật và máy thật); 📖 = từ tài liệu SDK. Chưa có mẫu nào ở đây được chạy trong app tạm vì cần backend thật.
Bootstrap chung (`runZonedGuarded` + `FlutterError.onError` + `PlatformDispatcher.onError`, trong skill `flutter-error-handling` nếu dự án có):
mẫu nằm ở `flutter-error-handling/references/patterns.md` mục "Bootstrap bắt lỗi toàn cục" – dùng `report` bên dưới làm đích gửi, không viết bootstrap thứ hai.

## Nối bootstrap vào Crashlytics ◻
```dart
FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;      // lỗi framework (build/layout/gesture)
PlatformDispatcher.instance.onError = (error, stack) {                             // lỗi async không bắt
  FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  return true;
};
Isolate.current.addErrorListener(RawReceivePort((List<dynamic> pair) =>          // lỗi isolate chính (nếu dự án cần)
    FirebaseCrashlytics.instance.recordError(pair.first, StackTrace.fromString('${pair.last}'))).sendPort);
await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);  // không gửi khi debug
```
- Isolate tự tạo (`Isolate.spawn`) cần listener riêng; `compute`/`Isolate.run` ném lỗi về isolate gọi.
- Lỗi đã `catch` mà ảnh hưởng người dùng → `recordError(e, s, reason: 'submit order', fatal: false)` – không nuốt im lặng.
- Ngữ cảnh: `setUserIdentifier(<id nội bộ, không email/sđt>)`, `setCustomKey('flavor', ...)`, `setCustomKey('screen', ...)`,
  `log('opened OrderScreen id=123')` làm breadcrumb trước thao tác rủi ro.

## Stacktrace bản release (obfuscate) – chi tiết lệnh 📖
- Build release: `--obfuscate --split-debug-info=build/symbols/<version>` → **lưu thư mục symbols theo version** (CI artifact),
  thiếu là không giải mã được crash của bản đó.
- Upload symbol Dart cho Crashlytics: `firebase crashlytics:symbols:upload --app=<FIREBASE_APP_ID> build/symbols/<version>`.
  iOS cần thêm dSYM (Xcode build phase của Crashlytics hoặc fastlane `upload_symbols_to_crashlytics`).
- **iOS nhiều flavor (mỗi flavor một app Firebase)**: phase "Crashlytics Upload Symbols" do `flutterfire configure` sinh dùng
  `upload-symbols --flutter-project …/firebase_app_id_file.json` – file đó chỉ chứa MỘT `GOOGLE_APP_ID` → dSYM mọi flavor lên cùng một app;
  console báo "unprocessed crashes / Missing dSYM" dù build phase báo thành công. Sửa shellScript của phase (`project.pbxproj`) để chọn plist
  theo configuration: lấy hậu tố sau dấu `-` cuối của `$CONFIGURATION` (vd. `Release-prod` → `prod`) rồi chạy
  `"$PODS_ROOT/FirebaseCrashlytics/upload-symbols" --build-phase -gsp "<thư mục giữ plist>/<flavor>/GoogleService-Info.plist"`.
  Config debug muốn thấy event cần `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym` (mặc định `dwarf` = không có dSYM). Chạy lại
  `flutterfire configure` có thể ghi đè phase → soát diff `project.pbxproj`. Build thật chạy ✔ (Xcode, simulator); ◻ chưa xác nhận trên
  Crashlytics console rằng dSYM vào đúng app (log chỉ báo "Successfully uploaded", không in app id) – người dùng kiểm trên console.
- Tự giải mã một stacktrace: `fvm flutter symbolize -i stack.txt -d build/symbols/<version>/app.android-arm64.symbols`
  (iOS: `app.ios-arm64.symbols`).
- Sentry: `sentry_dart_plugin` upload debug symbols + source context theo release.


## Analytics 📖
| Quy tắc | Chi tiết |
|---|---|
| Tên event | `snake_case`, động từ_đối tượng (`order_completed`, `item_added`), ≤ 40 ký tự, không prefix dành riêng (`firebase_`, `google_`, `ga_`) |
| Tham số | ≤ 25 tham số/event; giá trị chuỗi ngắn (≤ 100 ký tự); dùng enum/giá trị cố định thay vì text tự do |
| Không PII | Không email, tên, sđt, nội dung chat/ghi chú, vị trí chính xác. User id nội bộ qua `setUserId` nếu chính sách cho phép |
| Màn hình | Theo cơ chế dự án: `FirebaseAnalyticsObserver` trên Navigator (route có `name`) hoặc `logScreenView` thủ công – không cả hai |
| Danh mục | Event mới thêm vào bảng tracking plan của team (tên, khi nào bắn, tham số, chủ sở hữu) nếu có; dùng lại event đã có trước khi tạo mới |
| Consent | Theo chính sách dự án: `setAnalyticsCollectionEnabled`, consent mode; iOS ATT chỉ khi dùng IDFA |
| Bắn 1 lần | Không bắn trong `build()`; event "hoàn thành" bắn sau khi API thành công, không trước |

Kiểm tra: Firebase **DebugView** – Android `adb shell setprop debug.firebase.analytics.app <applicationId>`;
iOS thêm launch argument `-FIRDebugEnabled` (Xcode scheme). Xem event + tham số xuất hiện đúng 1 lần.

## Performance monitoring 📖
- Trace tuỳ chỉnh cho luồng quan trọng: `final t = FirebasePerformance.instance.newTrace('order_submit'); await t.start(); ... await t.stop();`
  (attribute không chứa PII). HTTP metric tự động với một số client; dio/http tuỳ chỉnh → `HttpMetric` thủ công nếu dự án đang làm vậy.
- Số liệu thực tế từ người dùng bổ sung cho đo DevTools (skill `flutter-performance`), không thay thế.
