---
id: R-009
type: recipe
area: flutter/testing
title: Test gọi Firebase Crashlytics/Analytics trong flutter_test: mock pluginConstants, MethodChannel Crashlytics, Pigeon logEvent Analytics, PackageInfo
tags: [crashlytics, analytics, firebase, mock, flutter_test, pigeon, pluginConstants, package_info_plus]
triggers: [isCrashlyticsCollectionEnabled != null, pluginConstants, FirebaseAnalyticsHostApi.logEvent, test Crashlytics setCustomKey, mock firebase_analytics]
files: []
jira: 
verified: test
created: 2026-11-16
updated: 2026-11-16
confidence: medium
status: active
---
## Khi nào dùng

Cần test rằng code thật sự gửi đúng dữ liệu lên Crashlytics/Analytics (custom key, log, non-fatal, event) mà không có thiết bị.
Đã chạy với firebase_core_platform_interface 6.0.0, firebase_crashlytics 4.3.10 (platform_interface 3.8.10),
firebase_analytics 11.6.0 (platform_interface 4.4.3), package_info_plus 8.3.0 (dự án A, 2026-11-16). Bản khác: kiểm lại tên kênh trong pub cache.

## Các bước

1. **Firebase core + pluginConstants.** `setupFirebaseCoreMocks()` trả `pluginConstants: {}` → lần gọi Crashlytics đầu tiên ném
   assertion `pluginConstants['isCrashlyticsCollectionEnabled'] != null`. Tự viết mock: `class X extends MockFirebaseApp` (từ
   `package:firebase_core_platform_interface/test.dart`), override `initializeCore()` trả lại `CoreInitializeResponse` với
   `pluginConstants: {'plugins.flutter.io/firebase_crashlytics': {'isCrashlyticsCollectionEnabled': true}}`;
   `TestFirebaseCoreHostApi.setUp(X()); await Firebase.initializeApp();`
2. **Crashlytics = MethodChannel** `plugins.flutter.io/firebase_crashlytics`: `setMockMethodCallHandler` ghi lại `MethodCall`.
   Method: `Crashlytics#setCustomKey` (`{key, value}` – value LUÔN là String, plugin gọi `value.toString()` → so `'true'`, `'401'`),
   `Crashlytics#log` (`{message}`), `Crashlytics#recordError` (`{exception: toString(), reason, fatal, ...}`).
3. **Analytics 11.x = Pigeon**, không còn MethodChannel cho `logEvent`: `setMockMessageHandler('dev.flutter.pigeon.firebase_analytics_platform_interface.FirebaseAnalyticsHostApi.logEvent', ...)`;
   decode bằng `const StandardMessageCodec().decodeMessage(msg)` → `[ {eventName, parameters} ]`; trả
   `StandardMessageCodec().encodeMessage(<Object?>[])` (reply rỗng = void thành công; `null` → PlatformException channel-error).
4. **Firebase Performance** (nếu code đo HttpMetric): mock MethodChannel `plugins.flutter.io/firebase_performance` trả null.
5. **PackageInfo**: `PackageInfo.setMockInitialValues(appName:, packageName:, version:, buildNumber:, buildSignature: '')`.
6. Code gửi telemetry kiểu fire-and-forget → trong `tester.runAsync` chờ có giới hạn tới khi thấy call cuối (vd event Analytics),
   không dùng chờ cố định.

## File/điểm chạm

Mẫu đầy đủ (luồng 401 qua ApiService thật + Hive + navigatorKey/AppState): `test/api_service_401_logout_logging_test.dart` (dự án A).

## Kiểm tra

- Assert cả phía "không được gửi": nối mọi argument đã ghi thành chuỗi, `isNot(contains(token))`, payload JWT, email.
- Làm mutation check: cố ý phá đúng hành vi cần bảo vệ (vd đổi thứ tự gọi) → test phải đỏ, rồi khôi phục file.

## Lỗi hay gặp

- Code bọc `catch (_) {}` quanh telemetry nuốt assertion pluginConstants → test chỉ thấy "không có call nào"; đọc log debug của code.
- Wrapper API `completeError` trước khi có listener → lỗi async không bắt làm fail test ([[G-038]]); chịu đúng lỗi đó bằng
  `runZonedGuarded` + `expect(uncaught, everyElement('Unauthorized'))`, không lọc ở `FlutterError.onError` ([[G-024]]).
- `firebase_core_platform_interface` không nằm trong dev_dependencies → analyze báo info `depend_on_referenced_packages` (giống test sẵn có).
