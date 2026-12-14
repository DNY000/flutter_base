---
id: G-024
type: gotcha
area: flutter/testing
title: Patrol/flutter_test: lỗi async không bắt (Crashlytics ghi đè onError, API completeError, FCM getToken) làm fail/treo test – lọc bằng runZonedGuarded, KHÔNG lọc ở FlutterError.onError
tags: [patrol, flutter_test, crashlytics, zone, e2e]
triggers: [A test overrode FlutterError.onError, Failed assertion: line 1018, _pendingExceptionDetails, Test failed. See exception logs above, '!inTest', EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK]
files: []
jira: 
created: 2026-11-07
updated: 2026-11-20
confidence: high
status: active
---
## Hiện tượng
- Mọi test fail ở giây đầu, hoặc treo tới hết timeout rồi mới báo lỗi.
- Log app: `A test overrode FlutterError.onError but either failed to return it to its original state…` (`flutter_test/src/binding.dart` ~dòng 1018), `Failed assertion: '!inTest'` / `'_pendingFrame == null'`, `EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK … The following FirebaseException|ErrorException|message was thrown running a test`.

## Nguyên nhân
- flutter_test (`handleUncaughtError`): lỗi async KHÔNG được bắt trong zone của test → `FlutterError.reportError`, assert `_pendingExceptionDetails != null`, rồi **kết thúc test ngay** (`testCompletionHandler`). Test không thể "sống sót" qua lỗi như vậy; các assert `!inTest`/`_pendingFrame` về sau là hệ quả vì Patrol vẫn pump.
- Lọc trong `FlutterError.onError` mà không gọi handler cũ KHÔNG đủ (đã thử, sai): `_pendingExceptionDetails` vẫn null → thêm assert.
- App thật hay có nguồn lỗi nhiễu: Crashlytics `FlutterError.onError`/`PlatformDispatcher.onError` đặt trong `initFirebaseApp()` (ghi đè handler của test, nuốt lỗi thật → treo), `completer.completeError()` trước khi có listener (vd. API 401/4xx), `future.then()` không `catchError` (FCM `getToken()` trên simulator).

## Cách xử lý
1. Init Firebase đúng 1 lần/process và `await`; lưu rồi trả lại `FlutterError.onError` + `PlatformDispatcher.instance.onError` ngay sau. KHÔNG gọi `main()` của app (không await được, ghi đè onError sau khi test xong) – gọi hàm dựng app `await` được (ở dự án A: `wrapConstructor`).
2. Chạy thân test trong `runZonedGuarded`. Handler: lỗi nhiễu ĐÃ BIẾT (so khớp chính xác kiểu + mã, vd. `FirebaseException` plugin `firebase_messaging` code `unknown`) → log `[patrol] BỎ QUA …` rồi `return`; lỗi khác → tính là lỗi của case đang chạy hoặc `Zone.current.handleUncaughtError(e, s)` (handler chạy ở zone cha) để test fail thật.
3. Bật khoan dung theo TỪNG case (vd. case đăng nhập sai), không toàn cục; báo lỗi gốc của app cho chủ code, đừng giấu.
- Đã áp dụng: dự án A `patrol_test/helpers/app_harness.dart`. Kiểm chứng: 6/7 case đạt, 1 case fail đúng bug app (lần chạy 7 và 8, 2026-11-07).

## Cách tránh
- Trước khi viết test: `grep -rn "FlutterError.onError\|PlatformDispatcher.instance.onError" lib` và đọc các `.then(` không có `catchError` ở luồng khởi động. Liên quan: [[G-023]], [[R-004]].

## Cập nhật 2026-11-20: `runZonedGuarded` quanh thân test KHÔNG thấy lỗi do app tự khởi tạo (frame chạy ở zone CHA)
- Hiện tượng: phiên Patrol chạy ổn, rồi chết ở đúng case có ĐĂNG XUẤT (`EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK … ErrorException`, log app `err call api: … /users/0/notifications…`, `/teams/0/settings` 403/404) dù case đã bật bộ lọc lỗi API. Cùng loại lỗi ở case đăng nhập sai thì được lọc.
- Nguyên nhân (đã đo bằng `WidgetsBinding.instance.addPostFrameCallback((_) => Zone.current …)`): frame của app chạy ở zone CHA của zone mình tạo (zone của flutter_test), không phải zone của thân test. Mọi `Future` do app tự khởi tạo lúc dựng màn (query nền, `initState`; sau đăng xuất Home còn gọi API với `userId/teamId = 0`) mang lỗi về zone cha → `handleUncaughtError` → kết thúc test, bộ lọc không bao giờ thấy. Lỗi do thao tác của test (tap → onPressed) thì ở zone mình nên được lọc – vì vậy "chỉ chết ở vài case".
- Cách xử lý: `PlatformDispatcher` chạy callback ở zone mà nó ghi nhận LÚC GÁN, nên trong zone của phiên chỉ cần gán lại hai callback frame:
```dart
final d = PlatformDispatcher.instance;   // gọi bên trong runZonedGuarded, sau khi dựng app
d.onBeginFrame = d.onBeginFrame;
d.onDrawFrame = d.onDrawFrame;
```
  Kiểm chứng: case đăng xuất/đăng nhập lại từ chết giữa phiên → đạt; cả nhóm đổi mật khẩu chạy hết (8 đạt, 7 bị chặn đúng thiết kế). Lỗi lạ vẫn tính là lỗi của case.
- Nguồn lỗi gốc là app (gọi API với id 0 sau đăng xuất): báo chủ code, đừng chỉ lọc.
