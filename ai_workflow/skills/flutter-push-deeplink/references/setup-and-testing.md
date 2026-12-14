# Cấu hình & test push / deep link

## Checklist iOS (push)
- [ ] Xcode → Signing & Capabilities: **Push Notifications** + **Background Modes → Remote notifications**.
- [ ] APNs Authentication Key (.p8) đã upload lên Firebase project đúng môi trường (không commit file .p8).
- [ ] `GoogleService-Info.plist` đúng flavor/bundle id.
- [ ] `FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true)`
      nếu muốn hệ điều hành tự hiện ở foreground (khi đó KHÔNG hiện thêm local notification).
- [ ] Data-only cần `content-available: 1` (+ `apns-priority: 5`, `apns-push-type: background`) – hệ điều hành có thể trì hoãn/bỏ.

## Checklist Android (push)
- [ ] `google-services.json` đúng flavor/applicationId.
- [ ] Android 13+: `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>` + xin runtime.
- [ ] Channel mặc định: `com.google.firebase.messaging.default_notification_channel_id` trong AndroidManifest trùng channel đã tạo.
- [ ] Icon thông báo trắng trong suốt (`default_notification_icon`), màu (`default_notification_color`).
- [ ] Thiết bị Xiaomi/Oppo… có thể chặn khi app bị kill (tối ưu pin) – ghi chú cho QA, không phải bug code.

## Test push
| Cách | Lệnh / thao tác | Dùng để |
|---|---|---|
| Firebase Console → Messaging → "Send test message" | dán FCM token (log token ở debug, KHÔNG log ở release) | luồng thật end-to-end |
| iOS Simulator (`simctl push` cần Xcode 11.4+; nhận push APNs thật trên simulator cần Xcode 14+ / macOS 13 / Apple silicon hoặc T2) | `xcrun simctl push <device-id|booted> <bundle-id> payload.apns` | test xử lý payload/tap không cần server |
| Android emulator (có Google Play) | Console test message hoặc API FCM HTTP v1 từ backend dev | luồng thật |
| Backend dev | trigger hành động thật (bình luận, tin nhắn) | đúng payload production |

`payload.apns` mẫu cho simulator:
```json
{
  "aps": { "alert": { "title": "Order shipped", "body": "Your order is on its way" }, "sound": "default", "badge": 1 },
  "gcm.message_id": "test-123",
  "type": "ORDER_UPDATED",
  "orderId": "123"
}
```
Thiếu `gcm.message_id` → firebase_messaging bỏ qua, không gọi `onMessage`/`onMessageOpenedApp` (test tap sẽ "im lặng").

Kịch bản tối thiểu cho mỗi loại thông báo: app foreground → nhận + tap; app nền → tap; app bị vuốt tắt → tap (cold start);
chưa đăng nhập → tap; đăng nhập tài khoản khác → tap.

## Checklist deep link
**Android App Links**
```xml
<intent-filter android:autoVerify="true">
  <action android:name="android.intent.action.VIEW"/>
  <category android:name="android.intent.category.DEFAULT"/>
  <category android:name="android.intent.category.BROWSABLE"/>
  <data android:scheme="https" android:host="app.example.com" android:pathPrefix="/w"/>
</intent-filter>
```
- `https://app.example.com/.well-known/assetlinks.json` chứa package name + SHA-256 **của chữ ký release và Play App Signing**.
- Kiểm tra xác minh: `adb shell pm get-app-links <package>` (trạng thái `verified`).

**iOS Universal Links**
- Associated Domains: `applinks:app.example.com` (entitlement từng flavor).
- `https://app.example.com/.well-known/apple-app-site-association` (không đuôi .json, `application/json`, không redirect) có
  `appIDs: ["<TEAMID>.<bundle-id>"]` và `components` đúng path.
- Universal link gõ trực tiếp vào thanh địa chỉ Safari không mở app (hành vi của iOS) – test bằng cách bấm link từ Notes/Messages.

## Test deep link
```bash
# Android (emulator/máy thật)
adb shell am start -W -a android.intent.action.VIEW -d "https://app.example.com/o/123" <applicationId>
adb shell am start -W -a android.intent.action.VIEW -d "myapp://order/123" <applicationId>
# iOS Simulator
xcrun simctl openurl booted "https://app.example.com/o/123"
xcrun simctl openurl booted "myapp://order/123"
```
Thử: app tắt / app đang mở ở màn khác / chưa đăng nhập / id không tồn tại / tham số độc (`../`, chuỗi rất dài, ký tự lạ).
Dự án có Maestro (skill `e2e-test`) → đưa vào flow (`openLink: myapp://order/123`) để chạy hồi quy bằng `dev e2e run`.
