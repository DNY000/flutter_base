# Tăng cường bảo mật theo nền tảng (MASVS-PLATFORM, MASVS-RESILIENCE, MASVS-AUTH-2)

Lưu ý liên kết: skill `flutter-release`, `flutter-flavors`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-offline-storage`, `flutter-social-login`, `flutter-in-app-purchase`, `flutter-firebase`, `flutter-ci-gate`, `flutter-platform-channel` là module tuỳ chọn – chỉ theo liên kết khi dự án có skill đó.

Nguồn (tra 2026-11-06): docs.flutter.dev/deployment/obfuscate · developer.android.com (WindowManager.LayoutParams.FLAG_SECURE; manifest `exported`, task affinity) ·
pub.dev/packages/webview_flutter (4.14.1), screen_protector (1.5.3), no_screenshot (2.0.1), freerasp (8.2.4), safe_device (1.4.1), local_auth (3.0.2) ·
mas.owasp.org/MASVS (PLATFORM-1/2/3, RESILIENCE-1..4, AUTH-2).
Ký hiệu: ✔ đã kiểm chứng với nguồn chính thức · 📖 theo tài liệu, chưa chạy thử · ◻ kinh nghiệm/chưa kiểm chứng.
Dart trong file này đã analyze sạch + test chạy trên Flutter 3.47.8 (dự án mẫu); mã Kotlin/Swift là 📖 (chưa build máy thật).
Số phiên bản ở trên: dự án Dart 2.x/Flutter cũ có thể không cài được bản mới (no_screenshot 2.0.1 đòi Dart ≥ 3.12 và Flutter ≥ 3.44) → xem skill flutter-widget-packages (flutter-compat).

## 1. Android
### 1.1 Component `exported` (PLATFORM-1)
- Component có `intent-filter` mà thiếu `android:exported` thì Android 12+ (targetSdk ≥ 31) không cài được 📖 → khai báo tường minh.
- `exported="true"` chỉ cho: activity launcher, activity nhận deep link/App Link. Service/receiver/provider exported phải có `android:permission` (signature) hoặc không export. Provider exported ≈ lộ dữ liệu cho app khác.
- Plugin có thể thêm component vào manifest khi merge – xem manifest đã merge (Android Studio "Merged Manifest") hoặc file merged trong thư mục build, không chỉ file `src/main`.
- `scripts/security_grep.sh` báo AND-07/08/09 trên manifest `src/*`.
### 1.2 Task hijacking / launch mode (PLATFORM-1)
Mẫu do lệnh tạo dự án của Flutter sinh ra hiện đã có `android:taskAffinity=""` và `launchMode="singleTop"` cho MainActivity ✔ (thấy trong manifest sinh ra ở Flutter 3.47.8) – giữ nguyên; đừng đổi `taskAffinity` sang tên package tuỳ ý.
`singleTask` + `taskAffinity` trùng app khác là điều kiện tấn công StrandHogg ◻ – hardening: `taskAffinity=""` ở activity nhạy cảm, không `allowTaskReparenting`.
### 1.3 Intent (PLATFORM-1, CODE-4)
Code Kotlin tự viết (platform channel): dùng intent tường minh khi gọi component của mình; `PendingIntent` đặt `FLAG_IMMUTABLE` 📖; không tin `intent.extras` từ ngoài (validate như deep link); không `startActivity` cho intent lấy thẳng từ extras (intent redirection) 📖.
Channel Dart↔native: validate đối số cả hai phía; đừng expose method "chạy lệnh/đọc file tuỳ ý" → skill flutter-platform-channel.
### 1.4 Chặn screenshot / ghi màn hình – FLAG_SECURE (PLATFORM-3)
✔ developer.android.com: `FLAG_SECURE` coi nội dung cửa sổ là bảo mật → **không xuất hiện trong screenshot và không xem được trên màn hình không bảo mật**. Tài liệu không khẳng định rõ ảnh thu nhỏ ở Recents trong phần đã đọc → **tự kiểm trên máy** (Recents) trước khi hứa.
Dùng cho: OTP, thanh toán, thông tin sức khoẻ, mã khôi phục; **không** bật toàn app nếu không cần (người dùng và support hay cần chụp màn hình).
```kotlin
// 📖 cách không thêm dependency: android/app/src/main/kotlin/.../MainActivity.kt (bật toàn app)
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
    }
}
```
Chỉ một số màn hình → bật/tắt theo route qua MethodChannel (`addFlags`/`clearFlags`) hoặc package. Package (thêm dependency = hỏi người dùng):
| Package | Phiên bản/ngày tra | Ghi chú |
|---|---|---|
| `screen_protector` | 1.5.3 · 2026-07 · Android+iOS | FLAG_SECURE + che app switcher iOS + phát hiện chụp/ghi màn hình; Dart ≥ 2.12 → hợp dự án cũ |
| `no_screenshot` | 2.0.1 · 2026-08 · đa nền tảng | Đòi Dart ≥ 3.12 / Flutter ≥ 3.44 |
| `flutter_windowmanager` | 0.2.0 · 2021 | **STALE, chỉ Android, Dart < 3** – không dùng cho dự án mới |
| `secure_application` | 4.1.0 · 2025-03 | cờ STALE ở pubspec check; kiểm tình trạng trước khi dùng |
Android 13+: `Activity.setRecentsScreenshotEnabled(false)` 📖 để chỉ riêng ảnh Recents.
### 1.5 Quyền, backup, cleartext
Backup/dataExtractionRules → [secrets-and-storage.md](secrets-and-storage.md) §4; cleartext/network_security_config → [network-and-pinning.md](network-and-pinning.md) §2. Quyền → skill flutter-permissions.
`android:debuggable` không bao giờ `true` trong manifest main (CRITICAL AND-02); build release do Flutter/Gradle tự đặt `false`.

## 2. iOS
### 2.1 Che màn hình ở app switcher (PLATFORM-3)
iOS chụp snapshot khi app sang nền; nội dung nhạy cảm sẽ nằm trong ảnh đó. Hai tầng:
- **Dart** (đã test widget): phủ lớp che khi `AppLifecycleState` là `inactive/paused/hidden`.
```dart
class _PrivacyShieldState extends State<PrivacyShield> with WidgetsBindingObserver {
  bool _hidden = false;
  // initState: addObserver · dispose: removeObserver
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    final hide = s == AppLifecycleState.inactive || s == AppLifecycleState.paused || s == AppLifecycleState.hidden;
    if (hide != _hidden) setState(() => _hidden = hide);
  }
  @override
  Widget build(BuildContext context) => Stack(textDirection: TextDirection.ltr, children: [
        widget.child,
        if (_hidden) const Positioned.fill(child: ColoredBox(color: Color(0xFFFFFFFF))),
      ]);
}
```
  ◻ **Không chắc chắn**: snapshot của iOS có thể chụp trước khi Flutter kịp vẽ lớp che (race giữa lifecycle và raster). **Phải thử trên máy thật** (bật app switcher, nhìn ảnh).
- **Native** (đáng tin hơn) 📖: trong `AppDelegate`/`SceneDelegate`, khi `applicationWillResignActive`/`sceneWillResignActive` thêm một view phủ (blur/logo) lên window, gỡ khi `didBecomeActive`. Hoặc dùng `screen_protector` (hỗ trợ iOS) – vẫn phải thử máy thật.
### 2.2 Keychain
Cấu hình `accessibility` và hành vi sau gỡ app → [secrets-and-storage.md](secrets-and-storage.md) §2. Không đặt token vào `UserDefaults` (= SharedPreferences iOS).
### 2.3 URL scheme vs Universal Links (PLATFORM-1)
Custom URL scheme (`myapp://`) **không xác minh chủ sở hữu**: app khác có thể đăng ký cùng scheme và nhận link (kể cả mã OAuth). Universal Links (iOS) / App Links `autoVerify` (Android) gắn domain của bạn với app qua file `apple-app-site-association` / `assetlinks.json` ✔ nguyên lý chuẩn.
Quy tắc: OAuth/thanh toán/đặt lại mật khẩu → https link đã xác minh (hoặc PKCE + system browser theo skill flutter-social-login); custom scheme chỉ cho điều hướng không nhạy cảm. Chi tiết cấu hình và 3 trạng thái app → skill **flutter-push-deeplink**. `security_grep.sh` ghi nhận custom scheme (LOW, IOS-05/AND-10) để người review nhớ hỏi.
### 2.4 Pasteboard / ô nhập nhạy cảm
Ô mật khẩu/OTP: `obscureText: true`, `enableSuggestions: false`, `autocorrect: false` 📖; không ghi dữ liệu nhạy cảm vào clipboard (`Clipboard.setData`); nút "Sao chép mã" chỉ cho mã công khai/đã được yêu cầu. Android 13+ hiện toast khi app ghi clipboard 📖, không thay cho việc tránh ghi.

## 3. WebView (PLATFORM-2) – `webview_flutter` 4.14.1 (Android SDK ≥ 24, iOS ≥ 13) ✔
API ✔ (README/changelog): `WebViewController.setNavigationDelegate(NavigationDelegate(onNavigationRequest: …))` trả `NavigationDecision.navigate/prevent`; `setJavaScriptMode(JavaScriptMode.unrestricted)`; `addJavaScriptChannel(name, onMessageReceived:)`. (API 4.x thay `WebView.navigationDelegate/javascriptMode/javascriptChannels` của 3.x – dự án dùng 3.x thì cú pháp khác.)
```dart
WebViewController buildWebView({required Set<String> allowedHosts, required void Function(Map<String, dynamic>) onMessage}) {
  return WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted) // chỉ khi trang cần JS
    ..setNavigationDelegate(NavigationDelegate(
      onNavigationRequest: (req) {
        final u = Uri.tryParse(req.url);
        final ok = u != null && u.scheme == 'https' && allowedHosts.contains(u.host); // so host BẰNG, không endsWith/contains
        return ok ? NavigationDecision.navigate : NavigationDecision.prevent;
      },
    ))
    ..addJavaScriptChannel('Bridge', onMessageReceived: (m) {
      if (m.message.length > 4096) return;           // giới hạn kích thước
      try {
        final d = jsonDecode(m.message);
        if (d is Map<String, dynamic> && d['type'] is String) onMessage(d); // whitelist 'type' ở nơi xử lý
      } on FormatException {/* bỏ qua message sai định dạng */}
    });
}
```
Quy tắc: (1) chỉ `https`, host whitelist so khớp chính xác (✘ `url.contains('example.com')` → `example.com.evil.com` lọt); (2) JS tắt nếu trang không cần; (3) JS channel = đầu vào không tin cậy, **không** có kênh kiểu "gọi hàm native bất kỳ"; (4) không nhét token vào URL – truyền bằng header khi `loadRequest` hoặc để trang tự đăng nhập; (5) `onNavigationRequest` chỉ chặn điều hướng mới, **không** chặn sub-resource/iframe 📖 – nội dung do bạn kiểm soát (CSP) nếu cần; (6) logout xoá cookie/cache WebView.
OAuth **không** chạy trong WebView (Google chặn, và app đọc được mật khẩu) → system browser + PKCE (skill flutter-social-login).

## 4. Deep link và input từ ngoài (PLATFORM-1, CODE-4)
Mọi link/payload từ ngoài (deep link, push, QR, intent) là input không tin cậy: **parse → whitelist scheme+host → whitelist route → validate tham số → mới điều hướng**; không bao giờ để deep link thực hiện thao tác nhạy cảm (chuyển tiền, xoá, đổi mật khẩu) mà không xác nhận lại trong app.
```dart
class DeepLinkParser {
  static const _hosts = {'app.example.com'};
  static final _id = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
  /// Trả về route nội bộ hoặc null nếu link không hợp lệ.
  static String? parse(Uri uri) {
    if (uri.scheme != 'https' || !_hosts.contains(uri.host)) return null;
    final seg = uri.pathSegments;
    if (seg.length == 2 && seg[0] == 'orders' && _id.hasMatch(seg[1])) return '/orders/${seg[1]}';
    if (seg.length == 1 && seg[0] == 'home') return '/home';
    return null; // mọi thứ khác không đi qua deep link
  }
}
```
Test (đã chạy xanh 8/8): link hợp lệ + 7 ca độc hại (http, host lạ, `app.example.com.evil.com`, `..`, `%2F..%2F`, scheme lạ, route nhạy cảm) – mẫu trong [security-testing.md](security-testing.md). Quy trình route chung cho push/local notification/deep link → **flutter-push-deeplink**.

## 5. Xác thực cục bộ (AUTH-2) và thao tác nhạy cảm (AUTH-3)
`local_auth` 3.0.2 (Dart ^3.10, Flutter ≥ 3.38; dự án cũ dùng bản thấp hơn – API khác) trả **bool**: kẻ hook (Frida) có thể ép `true`. MASVS-AUTH-2 muốn sinh trắc **gắn với khoá** trong Keychain/Keystore:
✔ flutter_secure_storage 11.x: `AndroidOptions.biometric()` (khoá Keystore AES, tuỳ chọn bắt sinh trắc; `enforceBiometrics: true` cần API 28+). iOS: Keychain item với access control sinh trắc 📖.
Quy tắc kit giữ nguyên: sinh trắc chỉ là lớp **mở khoá cục bộ**; đổi mật khẩu/thanh toán/xoá tài khoản luôn xác thực lại với server.

## 6. Root / jailbreak / tamper (RESILIENCE-1..4) – nêu giới hạn
**Không phải biện pháp chắc chắn**: kẻ tấn công có quyền trên máy (Magisk DenyList, Frida, patch binary, máy ảo) qua mặt được mọi kiểm tra chạy **trong app**. Giá trị thực: nâng chi phí tấn công, tín hiệu rủi ro gửi server, đáp ứng yêu cầu audit. Dùng khi: app tài chính, y tế, hợp đồng yêu cầu (MASVS-R). App thông thường: **không** thêm (false positive làm mất người dùng hợp lệ, root hợp pháp là việc của chủ máy).
| Lựa chọn | Tình trạng (tra 2026-11-06) | Ghi chú |
|---|---|---|
| `freerasp` | 8.2.4 · 2026-10 · MIT (phần mã nguồn mở) · Dart ≥ 3.5 | ✔ README: phát hiện root/jailbreak (su, Magisk, KernelSU), bootloader mở, hook (Frida, LSPosed), Appium, cài từ nguồn không tin cậy; mô hình freemium + fair usage; cấu hình theo Integration Guide của Talsec (chưa đọc) |
| `safe_device` | 1.4.1 · 2026-07 | kiểm tra root/jailbreak/giả lập/mock location |
| `flutter_jailbreak_detection` | 1.10.0 · 2023-01 | **STALE** |
| `jailbreak_root_detection` | 1.2.3 · 2026-08 | cờ UNVERIFIED_PUBLISHER + license không rõ → cân nhắc |
Chính sách đáp ứng: **cảnh báo + giảm quyền + báo server** tốt hơn "crash/thoát im lặng"; quyết định cuối ở **server** (Play Integrity API trên Android, App Attest/DeviceCheck trên iOS – 📖 tên API chính thức, chưa đọc tài liệu; token xác thực phải kiểm ở backend, không kiểm ở client).
Thêm package hoặc dịch vụ phát hiện = **hỏi người dùng trước** (chi phí/license, ảnh hưởng người dùng).

## 7. Obfuscation và symbol (RESILIENCE-3 một phần)
✔ docs.flutter.dev/deployment/obfuscate:
```bash
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols/1.4.0+57
flutter symbolize -i stacktrace.txt -d build/symbols/1.4.0+57/app.android-arm64.symbols   # giải mã stack trace
# bản đồ tên (tuỳ chọn): thêm --extra-gen-snapshot-options=--save-obfuscation-map=build/obf-map.json
```
- Target hỗ trợ: aar, apk, appbundle, ios, ios-framework, ipa, linux, macos, macos-framework, windows. Chỉ build **release**. Web: không obfuscate (minify).
- Giới hạn ✔: đổi tên symbol, **không mã hoá**, không bảo vệ khỏi reverse engineering → đừng giấu secret; code phụ thuộc tên class/hàm hỏng (`runtimeType.toString()`); tên enum hiện không bị obfuscate.
- **Lưu thư mục symbols theo version** (CI artifact) – mất là stack trace vĩnh viễn không đọc được; upload lên Crashlytics/Sentry → skills **flutter-release** (quy trình) và **flutter-crash-analytics** (giải mã). Không lặp lại ở đây.
- R8/minify phía Android Java/Kotlin là cấu hình riêng (không phải `--obfuscate`); chỉ bật khi hiểu keep-rules của plugin.

## 8. Checklist review diff nền tảng
- [ ] Manifest: component mới `exported` có lý do + permission; không `debuggable`/`usesCleartextTraffic=true`; không quyền nhạy cảm mới thiếu khai báo.
- [ ] Info.plist: không `NSAllowsArbitraryLoads`; URL scheme mới không dùng cho thao tác nhạy cảm; usage description cụ thể.
- [ ] WebView mới: host whitelist chính xác, JS đúng nhu cầu, channel validate.
- [ ] Deep link/route mới: qua parser whitelist + có test ca độc hại.
- [ ] Màn nhạy cảm mới: đã quyết định FLAG_SECURE/che app switcher (và đã thử máy thật) hoặc ghi lý do không cần.
- [ ] Build release: `--obfuscate --split-debug-info` + symbols được lưu.
