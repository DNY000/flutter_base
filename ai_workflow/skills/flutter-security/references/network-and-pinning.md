# Network, TLS và certificate pinning (MASVS-NETWORK)

Lưu ý liên kết: skill `flutter-release`, `flutter-flavors`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-offline-storage`, `flutter-social-login`, `flutter-in-app-purchase`, `flutter-firebase`, `flutter-ci-gate`, `flutter-platform-channel` là module tuỳ chọn – chỉ theo liên kết khi dự án có skill đó.

Nguồn (tra 2026-11-06): developer.android.com/privacy-and-security/security-config (Network Security Config) ·
docs.flutter.dev/release/breaking-changes/network-policy-ios-android · pub.dev/packages/dio (5.11.1, README mục certificate pinning) ·
pub.dev/packages/http_certificate_pinning (3.0.2) · mas.owasp.org/MASVS (NETWORK-1, NETWORK-2).
Ký hiệu: ✔ đã kiểm chứng với nguồn chính thức · 📖 theo tài liệu, chưa chạy thử · ◻ kinh nghiệm/chưa kiểm chứng.
Dart trong file này đã analyze sạch trên Flutter 3.47.8 (dự án mẫu); chưa chạy với server TLS thật nên hành vi mạng của pinning ghi 📖/◻.

## 1. Điều quan trọng nhất: cấu hình native KHÔNG bảo vệ lời gọi `dart:io`
✔ docs.flutter.dev (trang breaking-change "Insecure HTTP connections are disabled by default on iOS and Android"): chính sách chỉ áp cho
**socket do nền tảng sở hữu** (Android/iOS native); "Flutter does not enforce any policy at socket level… If the socket is owned by Dart/Flutter,
no policy will be enforced." (Trang này còn ghi mốc "Reverted in 2.2.0 (proposed)" và cảnh báo hướng dẫn có thể đã lỗi thời → **đừng dựa vào nó**.)
Hệ quả thực tế với app Flutter (package `http`, `dio` mặc định, `HttpClient`, WebSocket của `dart:io` đều chạy trên socket của Dart):
| Cấu hình | Tác dụng lên lời gọi Dart (`http`/`dio`) | Tác dụng lên WebView, plugin native, SDK native (Firebase, Maps…) |
|---|---|---|
| Android `usesCleartextTraffic`, `network_security_config.xml` (cleartext, pin-set, trust-anchors) | ✔ theo tài liệu Flutter: không áp dụng ◻ (hành vi có thể đổi giữa bản Flutter – **thử trên máy với bản Flutter đang dùng**) | Có áp dụng |
| iOS ATS (`NSAppTransportSecurity`) | tương tự ◻ | Có áp dụng (NSURLSession/WKWebView) |
Vì vậy MUST #3 của skill có **hai lớp**: (1) cấu hình native đúng (bảo vệ WebView/SDK, và là lớp phòng thủ khi Flutter đổi hành vi);
(2) **chặn ở tầng Dart**: mọi base URL là `https`, không có `Uri.http`/`http://` literal, không `badCertificateCallback => true`.
```dart
// ✔ một chỗ duy nhất tạo client; từ chối URL không phải https ngay tại interceptor (test được)
class HttpsOnlyInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.uri.scheme != 'https') {
      return handler.reject(DioException(requestOptions: options, error: 'Cleartext bị chặn: ${options.uri.host}'));
    }
    handler.next(options);
  }
}
```
Ngoại lệ phát triển: server dev local (http://10.0.2.2, localhost) → cấu hình theo flavor `dev`, **không** nằm trong flavor staging/prod (skill flutter-flavors).
Phần networking chung (timeout, refresh token, retry) → skill **flutter-networking**; ở đây chỉ phần bảo mật đường truyền.

## 2. Cấu hình native
**Android** ✔ (developer.android.com): từ Android 9 (API 28) cleartext **tắt mặc định** cho app targetSdk ≥ 28; app target ≤ 27 thì mặc định bật.
✔ App target ≤ API 23 mặc định tin cả CA do người dùng cài; app target ≥ 24 chỉ tin system CA.
Nên proxy MITM (mitmproxy, Charles) với CA cài tay không tự đọc được traffic native của app target hiện đại; còn với Dart `HttpClient` xem §5.
```xml
<!-- AndroidManifest.xml: khai báo file cấu hình (lớp phòng thủ cho phần native/WebView) -->
<application android:networkSecurityConfig="@xml/network_security_config"
             android:usesCleartextTraffic="false" ... >

<!-- res/xml/network_security_config.xml ✔ cú pháp theo tài liệu -->
<network-security-config>
  <base-config cleartextTrafficPermitted="false">
    <trust-anchors><certificates src="system"/></trust-anchors>
  </base-config>
  <!-- chỉ khi build debuggable: tin thêm CA của proxy dev; bị bỏ qua hoàn toàn khi android:debuggable=false ✔ -->
  <debug-overrides>
    <trust-anchors><certificates src="user"/></trust-anchors>
  </debug-overrides>
</network-security-config>
```
✘ `<base-config cleartextTrafficPermitted="true">` và ✘ `<certificates src="user"/>` ngoài `debug-overrides` (mở cửa MITM) – `security_grep.sh` báo NSC-01/NSC-02.
Certificate Transparency ✔: chỉ có từ Android 16 (API 36, mặc định tắt) và mặc định bật từ Android 17 (API 37); bản ≤ 15 không có – không dựa vào đây cho bảo vệ chung.
**iOS**: không bật `NSAllowsArbitraryLoads`; cần ngoại lệ → theo từng domain (`NSExceptionDomains`) với lý do, không bật toàn app.
`NSAllowsArbitraryLoadsInWebContent` chỉ khi app hiển thị web tuỳ ý (trình duyệt) – cần giải trình với App Review ◻.

## 3. Certificate pinning (MASVS-NETWORK-2) – khi nào và cách nào
**Khi nào**: app tài chính/y tế/danh tính, hoặc yêu cầu hợp đồng/audit. App thông thường: HTTPS chuẩn là đủ; pinning thêm rủi ro vận hành (§3.3).
MASVS-NETWORK-2 ghi "pinning cho mọi endpoint **do nhà phát triển kiểm soát**" – không pin domain bên thứ ba (Google, CDN…).
Quy tắc skill: **dự án đã có cơ chế pinning thì giữ nguyên và chỉ làm theo**; chưa có thì hỏi người dùng trước khi thêm (kể cả thêm package).

### 3.1 Cách làm với dio / http (thuần Dart, không cần package) – đã analyze sạch
**Cách A (khuyến nghị): chỉ tin CA/intermediate của mình** – dùng cơ chế xác thực chuỗi chuẩn, khỏi tự so hash, sống sót qua việc gia hạn chứng chỉ lá
miễn cùng CA. ✔ README dio mô tả `SecurityContext` + `setTrustedCertificates` (PEM; không dùng PKCS12 vì lộ mật khẩu trong mã).
```dart
Future<Dio> dioTrustingOwnCa() async {
  final pem = (await rootBundle.load('assets/certs/my_ca.pem')).buffer.asUint8List(); // chứng chỉ CÔNG KHAI, được phép commit
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final ctx = SecurityContext(withTrustedRoots: false)..setTrustedCertificatesBytes(pem);
      return HttpClient(context: ctx);
    },
  );
  return dio;
}
// package http: IOClient(HttpClient(context: ctx))   (import 'package:http/io_client.dart')
```
Chú ý 📖: `withTrustedRoots: false` làm client này **chỉ** nói chuyện được với server có chuỗi về CA đó – đừng dùng cùng client cho domain khác (Google, CDN ảnh).
**Cách B: so khớp fingerprint chứng chỉ lá + pin dự phòng** – theo `validateCertificate` của dio (README dio có mẫu, nhưng mẫu đó dùng `badCertificateCallback => true`;
đừng chép phần đó). Chuỗi vẫn được xác thực bình thường bằng root hệ thống, rồi mới so hash lá.
✔ Đã đọc mã nguồn dio 5.9.0 (`io_adapter.dart`): `validateCertificate` chạy **sau** `request.close()` – tức request (kể cả header Authorization) **đã được gửi**
trước khi hash bị từ chối. Kẻ có chứng chỉ do CA hợp lệ cấp vẫn nhận được request đó. Vì vậy cách B yếu hơn cách A; dùng khi không thể pin CA, và đừng gửi dữ liệu cực nhạy cảm trong request đầu tiên.
```dart
const _pins = <String>{
  'ee5ce1dfa7a53657c545c62b65802e4272878dabd65c0aadcf85783ebb0b4d5c', // chứng chỉ hiện tại (sha256 của DER)
  '<sha256 của chứng chỉ DỰ PHÒNG đã chuẩn bị sẵn>',
};
Dio dioWithFingerprintPins() {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () => HttpClient(), // root hệ thống xác thực chuỗi; KHÔNG đặt badCertificateCallback
    validateCertificate: (cert, host, port) =>
        cert != null && host == 'api.example.com' && _pins.contains(sha256.convert(cert.der).toString()),
  );
  return dio;
}
```
Lấy fingerprint ✔ (README dio dùng openssl; bỏ dấu `:` và chữ thường):
```bash
openssl s_client -connect api.example.com:443 -servername api.example.com </dev/null 2>/dev/null \
  | openssl x509 -outform der | openssl dgst -sha256 -hex
# SPKI hash (dạng pin-set Android, base64) – pin theo khoá công khai, sống qua gia hạn nếu giữ nguyên khoá:
openssl s_client -connect api.example.com:443 -servername api.example.com </dev/null 2>/dev/null \
  | openssl x509 -pubkey -noout | openssl pkey -pubin -outform der | openssl dgst -sha256 -binary | openssl enc -base64
```
Giới hạn 📖: `X509Certificate` của dart:io không có hàm lấy SPKI; hash cả chứng chỉ lá đổi mỗi lần gia hạn (Let's Encrypt ~90 ngày) → cách B chỉ hợp khi
chứng chỉ lá dài hạn hoặc bạn kiểm soát lịch gia hạn; nếu không, dùng cách A (pin CA) hoặc package đã tính SPKI.
**Cách C: package** `http_certificate_pinning` 3.0.2 (tra 2026-11-06; pub points 125/160 cờ LOW_POINTS, Dart ^3.5.4 → không cài được trên dự án Dart 2.x/Flutter cũ) – thêm dependency là quyết định của người dùng.
Nếu dự án đã dùng package khác (vd. của Talsec/freeRASP) → theo cách đó; đừng cài hai cơ chế.
Android native (WebView/SDK) có thể pin bằng `pin-set` ✔ (digest SHA-256 của SPKI, base64, có `expiration`); **không** bảo vệ lời gọi Dart (§1).

### 3.2 Test
- Unit test: HTTP thật tới `HttpServer` cục bộ – `HttpsOnlyInterceptor` từ chối `http://` (không có adapter giả); client pinning được tạo từ đúng thành phần (mẫu ở [security-testing.md](security-testing.md)).
- Kiểm thật (tầng thủ công/Maestro-Patrol trên bản staging): bật proxy MITM (§5) → **mong đợi** lời gọi API thất bại (lỗi TLS) khi pinning bật; tắt proxy → bình thường.
  Pin sai cố ý ở bản test → mọi lời gọi tới domain đó phải thất bại. Không có hai phép thử này thì chưa chứng minh được pinning đang hoạt động.

### 3.3 Rủi ro vận hành (đọc trước khi bật)
✔ Android doc: "always include a backup key"; không có pin dự phòng mà phải đổi khoá/CA → **phải phát hành app mới** mới khôi phục kết nối;
đặt `expiration` giúp app không cập nhật khỏi chết kết nối nhưng ✔ doc cảnh báo có thể mở đường cho kẻ tấn công bypass.
- Luôn ≥ 2 pin: hiện tại + dự phòng (khoá đã sinh sẵn, chưa dùng trên server).
- Lịch xoay chứng chỉ/CA báo trước cho team mobile; bản app chứa pin mới phát hành **trước** khi server đổi, chờ tỷ lệ cập nhật đủ cao.
- Cơ chế bắt buộc cập nhật (MASVS-CODE-2: force update) và kill-switch từ xa (remote config tắt pinning khẩn cấp) – ◻ quyết định kiến trúc, hỏi người dùng.
- Crashlytics/Analytics ghi nhận lỗi TLS để phát hiện sớm khi pinning làm hỏng nhóm người dùng (không gắn PII).
- Mạng doanh nghiệp/antivirus chặn TLS sẽ làm app pin hỏng – chấp nhận hoặc có hướng dẫn hỗ trợ.

## 4. WebSocket và dịch vụ khác
`wss://` (không `ws://`); kênh nhận token qua header khi nối, không nhét token trong URL (lọt log proxy). Cùng `HttpClient` đã pin nếu dùng `WebSocket.connect(url, customClient: client)` 📖.
Firebase/Maps/SDK native dùng stack riêng – không pin được bằng mã Dart; để mặc định của SDK.

## 5. Proxy / MITM khi dev và debug (đừng làm yếu bản phát hành)
Mục tiêu: soi traffic bản dev bằng mitmproxy/Charles mà **không** commit thứ làm yếu bản prod.
- Dart `HttpClient` **không** theo proxy hệ thống mặc định ◻ (Flutter đọc cấu hình proxy; nhiều đội phải đặt tay). Cách đặt tay chỉ trong flavor dev:
```dart
// ✔ chỉ biên dịch vào đường debug; giá trị lấy từ --dart-define, không hardcode IP
const _proxy = String.fromEnvironment('DEV_PROXY'); // vd. 192.168.1.10:8888
HttpClient devClient() {
  final c = HttpClient();
  if (kDebugMode && _proxy.isNotEmpty) {
    c.findProxy = (_) => 'PROXY $_proxy';
    // Chấp nhận CA của proxy: đưa CA proxy vào SecurityContext hoặc chỉ trong debug build, KHÔNG commit `=> true` toàn cục
    c.badCertificateCallback = (cert, host, port) => kDebugMode && host == 'api.dev.example.com';
  }
  return c;
}
```
- Mỗi chỗ bypass phải: (a) bọc `kDebugMode`/flavor dev, (b) giới hạn theo host, (c) có comment lý do, (d) không có trong flavor staging/prod.
  `security_grep.sh` sẽ báo CRITICAL (NET-01) với `badCertificateCallback` trả `true` vô điều kiện – chỉ bỏ qua bằng `security-ignore: <lý do>` sau khi người duyệt chấp nhận.
- Android debug: dùng `debug-overrides` trong network_security_config ✔ (§2) cho phần native thay vì đổi mã.
- Khi pinning bật, muốn soi traffic bản dev → tắt pinning bằng cờ flavor dev, không bằng cách xoá mã pin.
- Trên emulator, `localhost` của máy dev là `10.0.2.2` (Android) – http cho dev local, chỉ flavor dev.

## 6. Checklist review diff có network
- [ ] URL/base URL đều `https`; không `http://` literal mới (trừ dev local theo flavor).
- [ ] Không `badCertificateCallback`/`HttpOverrides.global` mới; nếu có – chỉ debug + host cố định + lý do.
- [ ] Token trong header `Authorization`, không trong query string; log đã redact (skill flutter-networking có interceptor log).
- [ ] Nếu dự án có pinning: pin mới có pin dự phòng; lịch xoay đã báo; test đỏ khi pin sai.
- [ ] Manifest/Info.plist không thêm cleartext/ATS-exception rộng; `network_security_config` không tin user CA ngoài debug.
