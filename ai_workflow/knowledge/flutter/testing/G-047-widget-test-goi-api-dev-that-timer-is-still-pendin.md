---
id: G-047
type: gotcha
area: flutter/testing
title: Widget test gọi API dev thật: Timer is still pending do Image.network, debugAssertAllPaintingVarsUnset, Provider đổi constructor, URL mặc định có thể là production
tags: [widget-test, flutter-test, network, runasync, image, provider]
triggers: [A Timer is still pending even after the widget tree was disposed,debugAssertAllPaintingVarsUnset,debugNetworkImageHttpClientProvider,Rebuilt _InheritedProviderScope using a different constructor,allowRealHttp]
files: []
jira: 
created: 2026-11-20
updated: 2026-11-20
confidence: high
status: active
---
## Hiện tượng
Widget test (`testWidgets`) cho màn gọi API THẬT (không dùng máy chủ thử) lần lượt gặp:
- `A Timer is still pending even after the widget tree was disposed` (Timer 0:00:15, tạo trong `_HttpClientConnection.startTimer`) – chỉ ở test ĐẦU TIÊN của file, các test sau xanh.
- `debugAssertAllPaintingVarsUnset` ở CUỐI MỌI test, sau khi đặt `debugNetworkImageHttpClientProvider` trong `setUpAll`.
- `Bad state: Rebuilt _InheritedProviderScope<…> using a different constructor` khi `pumpWidget` lần hai.
- Test treo/chờ mãi khi đăng nhập qua hàm của app có kèm SDK chat/FCM.
- Test chạm nhầm backend production vì `baseUrl` mặc định.

## Nguyên nhân
1. `Image.network` tải ảnh thật khi đồng hồ giả đang chạy → timer keep-alive 15 giây của `HttpClient` rơi vào `FakeAsync`. Test sau xanh vì ảnh đã nằm trong `ImageCache`, nên lỗi tuỳ thứ tự chạy.
2. flutter_test kiểm `debugAssertAllPaintingVarsUnset` ở cuối thân test, TRƯỚC cả `addTearDown`: hook `debugNetworkImageHttpClientProvider` còn khác null là test đỏ.
3. `Provider` không cho đổi kiểu constructor (`.value` ↔ `create:`) ở cùng một vị trí cây giữa hai lần `pumpWidget`.
4. Luồng đăng nhập của app gọi SDK native (chat, FCM) – không chạy được trong `flutter test`, có thể treo vì `Completer` không bao giờ xong.
5. `flutter test` không có Remote Config nên `baseUrl` = giá trị mặc định trong code, thường là production. `TestWidgetsFlutterBinding.ensureInitialized()` cũng tự cài lại bộ chặn HTTP nên `HttpOverrides.global = null` gọi TRƯỚC nó vô hiệu.

## Cách xử lý
- Cho ảnh nhận PNG giả bằng hook chính thức, đặt và trả lại NGAY trong thân test (API vẫn đi mạng thật):
```dart
void testWidgetsOnDevApi(String d, Future<void> Function(WidgetTester) body) =>
    testWidgets(d, (tester) async {
      debugNetworkImageHttpClientProvider = () => FakeImageHttpOverrides().createHttpClient(null);
      try { await body(tester); } finally { debugNetworkImageHttpClientProvider = null; }
    });
```
- HTTP thật chỉ chạy trong `tester.runAsync` (kể cả bước `tap`/`pump` làm màn gọi API), chờ bằng `pumpUntil`.
- Lần `pumpWidget` đầu và sau dùng cùng kiểu Provider (`.value` cho cả hai).
- Đăng nhập bằng service/API thật của app, bỏ phần SDK native; cần một `MaterialApp` có `navigatorKey` trước khi gọi API nếu service đọc `navigatorKey.currentContext`.
- Đặt URL dev từ cấu hình test mà người dùng đã xác nhận (allowlist) SAU khi binding khởi tạo; từ chối khi URL trùng mặc định trong code.

## Cách tránh
- Gắn `@Tags(['network'])`, dữ liệu thật thiếu thì FAIL "THIẾU DỮ LIỆU" (không `skip` im lặng).
- Đừng chạy trên API thật case khẳng định "KHÔNG gửi request" khi app còn sai: nó ghi dữ liệu thật. Test ghi dữ liệu: tài khoản test riêng, kiểm bằng cách đọc lại, dọn ở `tearDown`.
- "Thử phá" cần dữ liệu khác nhau để phân biệt nguồn: truyền giá trị khác giá trị API trả, nếu không bỏ truyền tham số vẫn xanh.
- Chi tiết kit: `flutter-testing/references/rule-real-stack.md`, mục "Widget test gọi API dev THẬT". Liên quan: [[G-028]] (Image.network bị 400, font Ahem), [[R-005]].
