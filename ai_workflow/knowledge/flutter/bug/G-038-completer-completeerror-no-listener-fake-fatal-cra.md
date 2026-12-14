---
id: G-038
type: gotcha
area: flutter/bug
title: Completer.completeError khi chưa ai await → lỗi async không bắt → onError ghi crash fatal giả lên Crashlytics (mỗi 401/lỗi API), dữ liệu log đến sau; sửa bằng completer.future.ignore()
tags: [completer, completeerror, unhandled, platformdispatcher, crashlytics, fatal, api-service, ignore]
triggers: [crash fatal Unauthorized, ApiService.fetchApi crash, mỗi lần 401 có crash, key setCustomKey không có trong event fatal, Null check operator ApiService.fetchApi, completeError không có listener]
files: []
jira: 
verified: test
created: 2026-11-16
updated: 2026-11-16
confidence: high
status: active
---
## Hiện tượng

Wrapper API kiểu `fetchApi` tạo `Completer`, gọi `completer.completeError(e)` trong `catch`, rồi MỚI `await completer.future` ở cuối hàm. Khi app có
`PlatformDispatcher.instance.onError = (e, s) { Crashlytics.recordError(e, s, fatal: true); return true; }`:
- mỗi lỗi API (401 `"Unauthorized"`, 4xx/5xx, mất mạng, cả `Null check` ném trong `try`) sinh thêm một crash **fatal** giả, frame đầu là `ApiService.fetchApi`;
- crash fatal đó không có custom key/log bạn vừa đặt (chỉ có `flutter_error_exception` của plugin), nên "ghi log 401 mà không thấy data".

## Nguyên nhân

Future hoàn thành bằng lỗi mà lúc đó chưa có listener → Dart báo lỗi không bắt ngay trong microtask kế tiếp, dù sau đó có `await completer.future` bắt được. Handler `onError` chạy TRƯỚC các `await` của code log (vd `PackageInfo.fromPlatform()`), nên fatal được ghi trước khi `setCustomKey` chạy. Đã chạy thật (test + server 401 cục bộ): trình tự là `UNCAUGHT Unauthorized` → `recordError fatal=true` → `setCustomKey` ×17 → `recordError fatal=false` → `logEvent`.

## Cách xử lý

Ngay sau khi tạo/nhận completer: `completer ??= Completer<T>(); completer.future.ignore();`. Người gọi vẫn nhận lỗi qua `await completer.future`. Đã kiểm: sau khi sửa không còn lỗi không bắt, không còn fatal giả, chỉ còn non-fatal có đủ key. (Đính chính 2026-11-19: câu "Null check lúc khởi động cũng hết bị báo fatal" chỉ đúng khi người gọi xử lý lỗi, xem mục Lưu ý.)
Nếu cần dữ liệu log gắn vào mọi report: `await` hàm log (đặt key) TRƯỚC `completeError`.
Lưu ý: `ignore()` chỉ bỏ fatal giả. Lỗi thật ném trong wrapper (vd `Null check` do gọi `navigatorKey.currentContext!` khi chưa có navigator) vẫn làm request thất bại, giờ đến tay người gọi. Nếu người gọi không `await`/`catchError` (dự án A: `context.read<…>().initData();` gọi trong `build` của widget gốc, kết quả bị bỏ) thì chuỗi `fetchApi` → `fetchUserData` (rethrow) → `initData` vẫn kết thúc bằng Future lỗi không ai nghe → vẫn là uncaught → `onError` vẫn ghi fatal dù đã `ignore()`. Đã chạy script Dart mô phỏng chuỗi này (2026-11-19): 1 uncaught report khi có `ignore()`. Vậy `ignore()` chỉ gỡ lớp fatal giả do Completer, không gỡ fatal do người gọi bỏ Future. Vẫn phải tìm và sửa nguyên nhân gốc theo stack trace, đừng coi là đã hết lỗi.

## Cách tránh

- Không `completeError` một Completer khi chưa chắc đã có listener; hoặc attach listener (`ignore()`/`catchError`) từ đầu.
- Đừng để `onError` ghi mọi lỗi async là fatal mà không lọc; liên quan [[G-024]] và [[G-007]] (ảnh hưởng tới test).
- Kiểm chứng bằng test mock kênh: `firebase_core` mock phải trả `pluginConstants` có `plugins.flutter.io/firebase_crashlytics: {isCrashlyticsCollectionEnabled: true}` (nếu thiếu, `FirebaseCrashlytics.instance.setCustomKey` ném assertion và code bọc `catch (_)` nuốt lỗi); trong `testWidgets` mọi I/O thật (Hive, HttpServer) phải nằm trong `tester.runAsync`, nếu không test treo; bắt lỗi không bắt bằng `runZonedGuarded` để mô phỏng `onError`.
