---
name: flutter-crash-analytics
description: Crash reporting, analytics và performance monitoring cho Flutter (Crashlytics/Analytics/Performance hoặc Sentry) – bắt đủ lỗi Flutter/Dart/isolate, non-fatal có ngữ cảnh, breadcrumb, giải mã stacktrace bản obfuscate (split-debug-info, dSYM), đặt tên event, không gửi PII, consent. Dùng khi điều tra crash/ANR, crash chỉ có ở bản release, thêm/sửa event hoặc screen tracking, thêm trace hiệu năng, hỏi "vì sao crash này".
---

# Crash, analytics & monitoring

Nguồn: firebase.flutter.dev (crashlytics, analytics, performance), docs.flutter.dev/deployment/obfuscate, GA4 limits.
Theo SDK dự án đang dùng (`firebase_crashlytics`/`firebase_analytics`/`firebase_performance` hoặc `sentry_flutter`) – đọc phần khởi tạo trong `main*.dart` trước.

## 1. Bắt lỗi đủ nguồn (kiểm tra trong main)
Cần đủ 3 đường: `FlutterError.onError` (lỗi framework), `PlatformDispatcher.instance.onError` (async không bắt), `runZonedGuarded`/listener isolate nếu cần.
Bootstrap dùng chung → skill `flutter-error-handling` (nếu dự án có); đoạn nối vào Crashlytics/Sentry + ngữ cảnh (`setUserIdentifier` không PII, `setCustomKey`, `log` breadcrumb) → [references/monitoring-patterns.md](references/monitoring-patterns.md).
- Collection tắt khi debug (`setCrashlyticsCollectionEnabled(!kDebugMode)`); isolate tự `Isolate.spawn` cần listener riêng.
- Lỗi đã `catch` mà ảnh hưởng người dùng → `recordError(..., fatal: false)` kèm `reason` – không nuốt im lặng.

## 2. Stacktrace bản release (obfuscate)
- Build release: `--obfuscate --split-debug-info=build/symbols/<version>` → **lưu thư mục symbols theo version** (CI artifact),
  thiếu là không giải mã được crash của bản đó.
- Upload symbol Dart cho Crashlytics: `firebase crashlytics:symbols:upload --app=<FIREBASE_APP_ID> build/symbols/<version>`.
  iOS cần thêm dSYM (Xcode build phase của Crashlytics hoặc fastlane `upload_symbols_to_crashlytics`).
  iOS nhiều flavor: phase mặc định của flutterfire đẩy dSYM mọi flavor lên MỘT app → `references/monitoring-patterns.md` (mục stacktrace bản release).
- Tự giải mã một stacktrace: `fvm flutter symbolize -i stack.txt -d build/symbols/<version>/app.android-arm64.symbols`
  (iOS: `app.ios-arm64.symbols`).
- Sentry: `sentry_dart_plugin` upload debug symbols + source context theo release.

## 3. Điều tra một crash (quy trình)
1. Lấy dữ liệu: người dùng dán issue từ console (stacktrace đã giải mã, số user/sự kiện, version, OS, thiết bị, breadcrumb/log, custom keys).
   Không truy cập được console → nhờ người dùng export/dán, không đoán.
2. Khoanh vùng: frame đầu tiên thuộc `package:<app>/` (bỏ frame framework); chỉ xảy ra ở version/OS/thiết bị nào; bắt đầu từ version nào → `git log` giữa 2 tag.
3. Giả thuyết + bằng chứng theo skill `debug-root-cause` (null từ API, context sau async, state sau dispose, index ngoài phạm vi, parse sai kiểu…).
4. Viết test tái hiện (dữ liệu giống crash) → sửa → test xanh. Không "bọc try/catch cho hết crash" mà không xử lý nguyên nhân.
5. Ghi memory loại `bug` (triggers = dòng lỗi nguyên văn) – hook auto-memory sẽ nhắc.

## 4. Analytics & performance
Quy tắc ngắn: tên event `snake_case` động từ_đối tượng ≤ 40 ký tự; không PII; không bắn trong `build()`; "hoàn thành" bắn sau khi API thành công; dùng lại event có sẵn trước khi tạo mới; consent theo chính sách dự án.

| Việc | Đọc |
|---|---|
| Bảng quy tắc event/tham số/màn hình/consent, DebugView | [references/monitoring-patterns.md](references/monitoring-patterns.md) mục Analytics |
| Trace hiệu năng (`newTrace`, `HttpMetric`) | cùng file, mục Performance monitoring |

## Xong khi
- [ ] Đủ 3 đường bắt lỗi trong main; collection tắt khi debug.
- [ ] Bản release: symbols lưu theo version và đã upload; stacktrace giải mã được.
- [ ] Crash đã điều tra có test tái hiện + sửa nguyên nhân; event mới đúng quy tắc, không PII.
