---
name: flutter-push-deeplink
description: Push notification (FCM/APNs + flutter_local_notifications) và deep link (App Links, Universal Links, custom scheme) cho Flutter – đủ 3 trạng thái app, quyền thông báo, channel Android, token, badge, một bộ định tuyến chung cho payload, validate tham số, cách test. Dùng khi thêm loại notification/deep link, bấm thông báo không mở đúng màn, không nhận push, magic link mở trình duyệt thay vì app. (Test → flutter-testing)
---

# Push notification & deep link

Nguồn: firebase.flutter.dev/docs/messaging, pub.dev flutter_local_notifications, docs.flutter.dev/ui/navigation/deep-linking.
**Theo service hiện có của dự án** (vd. `lib/services/notification_service.dart`) – đọc toàn bộ luồng trước khi sửa:
khởi tạo → xin quyền → token → onMessage → background handler → tap → điều hướng.

## 1. Ma trận trạng thái (kiểm tra ĐỦ 3 cột cho mọi loại thông báo mới)
| | Foreground (app đang mở) | Background (app nền) | Terminated (đã tắt) |
|---|---|---|---|
| Nhận | `FirebaseMessaging.onMessage` | hệ điều hành tự hiện (message có `notification`) | hệ điều hành tự hiện |
| Hiển thị | **Không tự hiện** → tự hiện bằng `flutter_local_notifications` (Android) / `setForegroundNotificationPresentationOptions` (iOS) – tránh hiện 2 lần | tự hiện | tự hiện |
| Tap | local notification → `onDidReceiveNotificationResponse`; iOS (hiện bằng `setForegroundNotificationPresentationOptions`) → `FirebaseMessaging.onMessageOpenedApp` | `FirebaseMessaging.onMessageOpenedApp` | `FirebaseMessaging.instance.getInitialMessage()` (+ `getNotificationAppLaunchDetails()` nếu mở từ local notification) |
| Data-only | `onMessage` | `onBackgroundMessage` (isolate riêng) | `onBackgroundMessage`; iOS cần `content-available: 1`, bị hệ điều hành giới hạn – **không** dựa vào data-only cho việc quan trọng |

- Background handler: hàm **top-level** có `@pragma('vm:entry-point')`, đăng ký trước `runApp`, chạy ở isolate riêng →
  không dùng state/Provider/navigator của app; chỉ ghi storage nhẹ hoặc hiện local notification. Handler phải `await Firebase.initializeApp(options: ...)`
  trước khi dùng dịch vụ Firebase khác (isolate riêng chưa khởi tạo Firebase); hàm top-level hoặc static, không ẩn danh.
- Cold start (terminated): `getInitialMessage()` gọi **sau** khi app sẵn sàng điều hướng (đã qua splash/auth) – giữ payload chờ, không push route khi navigator chưa mount.

## 2. Định tuyến chung (một chỗ cho push, local notification, deep link)
```dart
/// Mọi nguồn (FCM tap, local notification tap, deep link) chuyển về AppRoute rồi gọi cùng 1 hàm.
sealed class AppRoute { const AppRoute(); }
final class OrderRoute extends AppRoute { const OrderRoute(this.id); final int id; }
final class ChatRoute extends AppRoute { const ChatRoute(this.conversationId); final String conversationId; }

AppRoute? parsePayload(Map<String, dynamic> data) => switch (data['type']) {
      'ORDER_UPDATED' => switch (int.tryParse('${data['orderId']}')) { final id? when id > 0 => OrderRoute(id), _ => null },
      'CHAT_MESSAGE' => (data['conversationId'] as String?)?.isNotEmpty == true ? ChatRoute(data['conversationId']) : null,
      _ => null,                                           // type lạ → không điều hướng, log để theo dõi
    };
```
- **Validate** mọi tham số (kiểu, phạm vi, định dạng id) – payload và deep link là input không tin cậy (skill `flutter-security`).
- Kiểm tra **đăng nhập / quyền / đúng tài khoản** trước khi mở màn hình (thông báo của tài khoản A khi đang đăng nhập B → bỏ qua hoặc về Home).
- Màn hình đích tự **load theo id** (không truyền object lớn qua payload); id không tồn tại → màn hình lỗi/empty, không crash.
- Hàng đợi: app chưa sẵn sàng (splash, chưa login) → lưu `pendingRoute`, xử lý sau khi vào Home.
- Tránh chồng màn hình: đã đang ở đúng màn hình đích → refresh thay vì push thêm.
- Thêm loại thông báo mới = thêm 1 nhánh `parsePayload` + test, không rải `if (type == ...)` nhiều nơi.

## 3. Quy tắc khác
- **Quyền**: iOS và Android 13+ (`POST_NOTIFICATIONS`) phải xin runtime – hỏi đúng lúc có ngữ cảnh (không ngay màn hình đầu),
  xử lý bị từ chối (hướng dẫn mở Settings).
- **Android channel**: tạo channel (id ổn định, importance high cho heads-up) trước khi hiện; đổi importance phải đổi id channel.
- **Token**: gửi lên server sau login và khi `onTokenRefresh`; logout → xoá token trên server + `deleteToken()` để máy không nhận thông báo của tài khoản cũ.
- **Badge**: tính lại từ server/unread count khi mở app và sau khi đọc; không chỉ cộng dồn phía client.
- **Trùng lặp**: cùng lúc FCM `notification` + local notification ở foreground → hiện 2 lần; dùng `id`/`tag` ổn định để thay thế.
- Không log nguyên payload nếu chứa PII; không đưa token/secret vào payload.

## 4. Deep link
Route, redirect/guard, truyền tham số khi mở từ link → skill `flutter-navigation` (bộ định tuyến chung ở §2 gọi vào router đó).
| Loại | Android | iOS |
|---|---|---|
| App Links / Universal Links (https) | intent-filter `autoVerify="true"` + `/.well-known/assetlinks.json` trên domain | Associated Domains `applinks:domain` + `/.well-known/apple-app-site-association` |
| Custom scheme (`myapp://`) | intent-filter scheme | `CFBundleURLTypes` trong Info.plist |
- Dùng cơ chế dự án đang có (Navigator + `onGenerateRoute`, go_router, hoặc `app_links`). Nếu dùng package riêng như `app_links`
  thì tắt deep linking mặc định của Flutter (bật sẵn từ Flutter 3.27) để không xử lý 2 lần: Android `<meta-data android:name="flutter_deeplinking_enabled" android:value="false"/>`
  trong AndroidManifest; iOS `<key>FlutterDeepLinkingEnabled</key><false/>` trong Info.plist.
- Parse URL → `AppRoute` bằng chính `parsePayload`/hàm tương đương ở §2.
Checklist cấu hình chi tiết + lệnh test → [references/setup-and-testing.md](references/setup-and-testing.md).

## 5. Test
- Unit: `parsePayload` / parse URL với payload đủ, thiếu field, sai kiểu, type lạ, id âm.
- Widget/integration: giả lập tap → đúng màn hình; app chưa login → pendingRoute xử lý sau login.
- Thủ công/máy ảo (lệnh ở references): đủ 3 trạng thái × iOS/Android cho loại thông báo mới; deep link khi app tắt và khi đang mở.
- Báo cáo bảng: loại thông báo | foreground | background | terminated | iOS | Android – ô nào chưa kiểm tra ghi rõ.
