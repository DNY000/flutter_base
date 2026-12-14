# App và máy ảo "xác định" – để flow E2E không chập chờn

Nguyên nhân flaky E2E gần như luôn là một trong: dữ liệu/backend đổi, animation không dừng, dialog hệ thống, bàn phím/status bar, máy
ảo khởi động chậm. Mỗi mục dưới có cách khoá lại. Mục ghi ✔ đã chạy thật (Flutter 3.47, iOS Simulator 26.5, Android Emulator).

## 1. Phía app
| Việc | Cách |
|---|---|
| Biết app đang chạy ở chế độ E2E | `E2E_DART_DEFINES=E2E=true` (`.devtools.env`) → `dev e2e build`/`integration_test` truyền `--dart-define=E2E=true`; trong Dart: `const isE2E = bool.fromEnvironment('E2E');` |
| Không phụ thuộc backend thật/dữ liệu của người khác | entry riêng `lib/main_e2e.dart` (đặt `E2E_TARGET=lib/main_e2e.dart`) dựng app THẬT trỏ `baseUrl` tới môi trường có **dữ liệu seed cố định** (chỉ để loại nhiễu NGOÀI luồng đang test; không thay lớp logic bằng fake); hoặc trỏ `API_BASE_URL` tới môi trường dev/staging có tài khoản TEST riêng. Không seed qua API production |
| Tắt thứ gây nhiễu | analytics/Crashlytics/push đăng ký token (`if (!isE2E) …`), splash/quảng cáo/rating prompt, mã OTP thật (dùng tài khoản TEST bỏ qua OTP) |
| Animation lặp vô hạn (spinner, shimmer, Lottie loop, carousel tự chạy) | khi `isE2E` thay bằng bản tĩnh hoặc dừng sau N giây – chúng làm `waitForAnimationToEnd` và `pumpAndSettle` treo |
| Ngôn ngữ/giờ/múi giờ | cố định locale trong `main_e2e.dart`; giờ THẬT ở tầng E2E (app chạy thật trên máy ảo, không tua được; assert theo quan hệ; muốn tua debounce/hết hạn thì test ở unit/widget bằng `fakeAsync`/`clock` – `rule-real-stack.md`); flow dùng `id:` nên ít phụ thuộc ngôn ngữ |
| Dữ liệu tạo trong flow | giá trị duy nhất (`runScript: ../scripts/unique.js` → `${output.suffix}`) + assert đúng bản ghi vừa tạo |
```dart
// lib/main_e2e.dart (mẫu – cách nhận cấu hình I/O theo thư viện state của dự án: layer-integration.md)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // bỏ Firebase/analytics; dựng app THẬT (cùng buildApp/router), chỉ đổi cấu hình ranh giới I/O
  runApp(await buildApp(baseUrl: const String.fromEnvironment('API_BASE_URL')));   // cùng chữ ký `Future<Widget> buildApp({String? baseUrl})` với layer-integration.md
}
```
`main_e2e.dart` vẫn phải đi qua cùng `buildApp`/router với `main.dart` – chỉ khác phần phụ thuộc, không viết lại UI.

## 2. Phía máy ảo (`.devtools.env`)
| Biến | Tác dụng | Kiểm chứng |
|---|---|---|
| `E2E_STATUS_BAR=true` | iOS: `simctl status_bar override` (09:41, pin đầy, sóng đủ) · Android: demo mode (giờ 9:41, pin 100%, wifi, ẩn thông báo). Ảnh chụp ổn định → mới so ảnh được | ✔ ảnh iOS hiện 09:41; Android hierarchy `clock` = `9:41`. Lưu ý: hierarchy iOS vẫn hiện giờ thật – chỉ ảnh chụp đã cố định |
| `E2E_DISABLE_ANIMATIONS=true` | Android: `window/transition/animator_duration_scale = 0` → flow nhanh, bớt flaky | ✔ `settings get global` = 0 |
| `E2E_ANDROID_SNAPSHOT=true` + `dev e2e snapshot android` (một lần) | boot AVD từ snapshot sạch: ~11 giây thay vì boot nguội cả phút; mỗi lần tắt KHÔNG ghi đè snapshot (`-no-snapshot-save`) nên luôn về trạng thái sạch | ✔ tạo ~30s, boot lại ~11s |
| `E2E_HEADLESS_GPU=swiftshader_indirect` | `emulator -gpu …` cho máy/CI không có GPU | ◻ chỉ thêm cờ, chưa chạy trên máy không GPU |
| `E2E_IOS_DEVICE`, `E2E_ANDROID_AVD` | chọn đúng máy; iOS đã đặt tên thì **chỉ** dùng máy đó (không giành simulator đang dùng cho việc khác) | ✔ |
Các thiết lập trên được áp khi `dev e2e boot` và trước mỗi `dev e2e run`/nightly (idempotent).

## 3. Quyền, trạng thái, dialog hệ thống
- Cấp quyền trước khi mở app: `launchApp: {permissions: {all: allow}}` ✔ (hoặc từng quyền). Dialog quyền không xuất hiện giữa luồng.
- `clearState: true` chỉ cho flow cần cài mới (✔). **Trên iOS `clearState` XOÁ file/thư mục của app nhưng KHÔNG xoá Keychain** (✔ Maestro 2.12.0, iOS Simulator 26.5; ghi
  rồi đọc lại item Keychain native sau `clearState` → vẫn còn). App lưu token ở Keychain (`flutter_secure_storage`…) mà flow cần "chưa đăng nhập":
  thêm `clearKeychain` (✔ cùng điều kiện: `stopApp` → `clearKeychain` → `launchApp` → item mất, file vẫn còn). Android: Keystore/EncryptedSharedPreferences nằm trong dữ liệu app nên `clearState` đủ (◻ chưa chạy).
- `launchApp` MẶC ĐỊNH cấp mọi quyền (✔ quyền vị trí = đã cho phép ngay lần mở đầu) – muốn thấy trạng thái "chưa cấp/từ chối" thì `launchApp: {permissions: {all: deny}}`
  rồi `setPermissions: {permissions: {location: allow}}` + `launchApp` lại (✔ iOS: trạng thái quyền đổi từ denied sang whenInUse).
- Phiên hot reload (`dev perf start`): `launchApp: {stopApp: false}` + `runFlow when visible` để đăng nhập có điều kiện.
- Bàn phím: `pressKey: Enter` (không dùng `hideKeyboard` – lỗi trên iOS với Flutter TextField).
- Camera, picker ảnh, WebView bên thứ ba, hộp thoại quyền cần cả cho phép lẫn từ chối: viết bằng Patrol nếu dự án có `patrol_test/` và máy ảo làm được; push FCM/APNs thật và thanh toán thật: không ổn định trên máy ảo → ghi THỦ CÔNG trong `E2E_PLAN.md`.

## 4. Kiểm tra độ ổn định trước khi đưa vào bộ nightly
1. Chạy flow 2 lần liên tiếp trên **cả hai** nền tảng (lần đầu từ máy vừa boot, lần sau từ máy đã chạy).
2. Đổi một biến (ngôn ngữ máy ảo, cỡ chữ, Android màn hình nhỏ) – flow dùng `id:` phải vẫn qua.
3. Chập chờn → tìm nguyên nhân trong bảng ở đầu file, không thêm `retry` để che. Chưa sửa kịp → tag `quarantine` + ghi lý do ở `TEST_CASES.md`.
