# Test bảo mật và quy trình báo lỗi

Lưu ý liên kết: skill `flutter-release`, `flutter-flavors`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-offline-storage`, `flutter-social-login`, `flutter-in-app-purchase`, `flutter-firebase`, `flutter-ci-gate`, `flutter-platform-channel` là module tuỳ chọn – chỉ theo liên kết khi dự án có skill đó.

Nguồn (tra 2026-11-06): github.com/gitleaks/gitleaks · github.com/trufflesecurity/trufflehog · github.com/MobSF/Mobile-Security-Framework-MobSF ·
github.com/MobSF/mobsfscan · mas.owasp.org/MASTG (v2.0.0, phát hành 2026-06) · pub.dev/packages/flutter_secure_storage (API `setMockInitialValues`) · dart.dev/tools/pub/security-advisories.
Ký hiệu: ✔ đã kiểm chứng với nguồn chính thức/đã chạy thật · 📖 theo tài liệu, chưa chạy thử · ◻ kinh nghiệm/chưa kiểm chứng.
Ví dụ test Dart bên dưới **đã chạy xanh** (12/12 test trong dự án mẫu, Flutter 3.47.8). `scripts/security_grep.sh` đã chạy thật trên 3 dự án mẫu (mục 1).
Bảng 6 tầng test và cây quyết định nằm ở skill **flutter-testing** (mục "Phân tầng test – QUY ĐỊNH") – file này chỉ nói *cái gì của bảo mật* rơi vào tầng nào.

## 1. `scripts/security_grep.sh` – quét nhanh, chỉ đọc
```bash
bash .claude/skills/flutter-security/scripts/security_grep.sh            # dự án hiện tại; thoát 1 nếu có CRITICAL/HIGH
bash .claude/skills/flutter-security/scripts/security_grep.sh --strict   # thoát 1 cả khi có MEDIUM
bash .claude/skills/flutter-security/scripts/security_grep.sh path/to/app --no-color
```
Quét `lib/` (bỏ `*.g.dart`, `*.freezed.dart`…), `android/` (manifest, `res/xml`, gradle, properties), `ios/` (Info.plist, xcconfig), `pubspec.yaml`, và file nhạy cảm bị git theo dõi (`.env`, `*.jks`, `key.properties`…). Không sửa file nào, không cần mạng.
| Nhóm mã | Bắt cái gì | MASVS |
|---|---|---|
| SEC-01..09 | secret hardcode (theo tên biến + giá trị, hoặc định dạng AWS/Stripe/GitHub/JWT/private key), `defaultValue` của dart-define, mật khẩu keystore trong gradle, `.env` trong assets, file nhạy cảm bị commit | STORAGE-1, CRYPTO-2 |
| NET-01..05, NSC-01..03, AND-01, IOS-01..03 | `badCertificateCallback` luôn true, `HttpOverrides.global`, `http://`, token trong query, cleartext/ATS/user CA/pin-set thiếu pin dự phòng | NETWORK-1/2 |
| LOG-01..02, STO-01..03 | log chứa token (nội suy biến), logger HTTP không `kDebugMode`, token vào SharedPreferences/Hive | STORAGE-1/2 |
| CRY-01..04 | ECB, khoá/IV cố định, MD5/SHA-1, `Random()` cho token/OTP | CRYPTO-1/2 |
| WEB-01..04 | WebView JS không có NavigationDelegate, file access, JS channel | PLATFORM-2 |
| AND-02..12, IOS-04..07 | `debuggable`, `allowBackup`, exported component, quyền nhạy cảm, ký release bằng debug key, usage description rỗng, thiếu PrivacyInfo | PLATFORM-1, STORAGE-2, PRIVACY, CODE |
Mức: CRITICAL/HIGH → thoát mã 1 (chặn); MEDIUM/LOW → chỉ báo. Giá trị trong `'...'` được che (`sk_t***`) để báo cáo không làm lộ secret thêm.
Bỏ qua một dòng đã được người duyệt: comment `security-ignore: <lý do>` cùng dòng (ví dụ mã mẫu trong tài liệu, mẫu pinning của dio có `validateCertificate` được tự nhận ra).
**Đã kiểm thử (macOS, bash 3.2 + BSD grep):**
- Dự án sạch (vừa tạo bằng lệnh create của Flutter): thoát 0; chỉ 1 MEDIUM + 2 LOW đúng sự thật (debug signing mặc định, thiếu allowBackup/PrivacyInfo); `--strict` thoát 1 vì MEDIUM đó.
- Dự án cài lỗi cố ý (secret, AWS key, mật khẩu, TLS tắt, `HttpOverrides`, prefs token, log token, token trong URL, WebView JS, debuggable, cleartext, provider exported, NSC user CA/1 pin, ATS tắt, `.env` bị commit, `.env` trong assets, mật khẩu keystore…): thoát 1, 7 CRITICAL + 13 HIGH + 10 MEDIUM.
- File "gần giống nhưng lành" (hằng `access_token` làm tên khoá, comment chứa key, `http://localhost`, `security-ignore`, `print('token refreshed')`, mẫu pinning dio): **0 báo giả**.
- Đường dẫn có khoảng trắng, thư mục không phải dự án / sai tuỳ chọn → thoát 2 với thông báo; repo không có git; dự án không bị sửa (chỉ đọc).
Chưa chạy: Linux/GNU grep (không có daemon Docker lúc kiểm), shellcheck (máy không cài) ◻. Đây là regex – **bỏ sót là chuyện bình thường**; xem §4 cho công cụ bổ sung.
Dùng trong CI: thêm bước sau bước analyze (flutter-ci-gate); lệnh thêm vào danh sách quyền Bash của kit là việc của người điều phối.

## 2. Test tự động theo 6 tầng
| Tầng | Kiểm cái gì (bảo mật) | Ví dụ |
|---|---|---|
| 1. Unit | Logic an toàn thuần Dart | parser deep link/URL whitelist với ca độc hại; interceptor chặn `http://`; redact log; logout xoá hết storage; xử lý 401 (refresh 1 lần rồi logout); validate payload push; không log token (so chuỗi log thật bắt được) |
| 2. Widget | Hành vi UI nhạy cảm | lớp che khi `inactive`; ô mật khẩu `obscureText`; màn OTP không hiện dữ liệu thô; nút "Xoá tài khoản" bắt xác nhận; màn nhạy cảm gọi bật FLAG_SECURE (handler MethodChannel chỉ ghi nhận lời gọi/trả dữ liệu mẫu) |
| 3. Golden | (gần như không dùng cho bảo mật) | — |
| 4. Integration | Luồng nhiều màn dùng storage thật của test | login → logout → quay lại: không còn dữ liệu user cũ; deep link sai không điều hướng; route guard chặn khi chưa đăng nhập |
| 5. Patrol | Thứ cần OS | WebView bị chặn điều hướng ra domain lạ; về Home rồi mở lại (lớp che/khoá sinh trắc); hộp thoại quyền; **không** kiểm được ảnh app switcher/proxy MITM → thủ công |
| 6. Maestro | Smoke bản build thật | mở link `https://app.example.com/transfer/100` (ca độc hại) → app không crash, không vào màn chuyển tiền (`openLink` ✔ với https – xem flutter-testing/references/tool-maestro-yaml.md) |
Quy tắc "mỗi hành vi một tầng": logic parse link → unit; **không** lặp lại ở Maestro ngoài 1 ca smoke. Test hồi quy cho lỗi bảo mật đã sửa: viết test fail trước ở tầng thấp nhất (flutter-testing/references/rule-regression.md).

### 2.1 Unit – deep link và whitelist (đã chạy)
```dart
group('DeepLinkParser', () {
  test('link hợp lệ', () {
    expect(DeepLinkParser.parse(Uri.parse('https://app.example.com/orders/ab-12')), '/orders/ab-12');
  });
  for (final bad in [
    'http://app.example.com/orders/1',              // không https
    'https://evil.com/orders/1',                     // host lạ
    'https://app.example.com.evil.com/orders/1',     // host "chứa" domain mình
    'https://app.example.com/orders/../admin',       // path traversal
    'https://app.example.com/orders/1%2F..%2Fpay',   // encode
    'myapp://orders/1',                              // custom scheme không xác minh
    'https://app.example.com/transfer/100',          // route nhạy cảm không đi qua link
  ]) {
    test('từ chối $bad', () => expect(DeepLinkParser.parse(Uri.parse(bad)), isNull));
  }
});
```
### 2.2 Unit – chặn cleartext, dùng HTTP THẬT tới máy chủ cục bộ (◻ mẫu đã đổi từ bản cũ dùng adapter giả, chưa chạy lại)
```dart
test('từ chối http:// trước khi gửi request (máy chủ cục bộ không nhận được gì)', () async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  var hits = 0;
  server.listen((r) { hits++; r.response..write('{}')..close(); });
  addTearDown(() => server.close(force: true));
  final dio = Dio()..interceptors.add(HttpsOnlyInterceptor());           // interceptor THẬT của app
  await expectLater(dio.get('http://127.0.0.1:${server.port}/x'), throwsA(isA<DioException>()));
  expect(hits, 0);
});
```
Nhánh `https://` được phép: cần chứng chỉ → kiểm với API dev thật (`@Tags(['network'])`, đọc base URL từ cấu hình test) hoặc `HttpServer.bindSecure` (chứng chỉ tự ký) ◻.
### 2.3 Unit – logout xoá secure storage (đã chạy; `FlutterSecureStorage.setMockInitialValues` ✔ có trong plugin)
```dart
test('logout xoá sạch secure storage', () async {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({'refresh_token': 'r1'});
  final store = TokenStore();
  expect(await store.readRefresh(), 'r1');
  await store.clearOnLogout();
  expect(await store.readRefresh(), isNull);
});
```
### 2.4 Widget – lớp che khi app inactive (đã chạy)
```dart
testWidgets('PrivacyShield che nội dung khi inactive, hiện lại khi resumed', (tester) async {
  await tester.pumpWidget(const PrivacyShield(child: Directionality(textDirection: TextDirection.ltr, child: Text('OTP 123456'))));
  expect(find.byType(ColoredBox), findsNothing);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  await tester.pump();
  expect(find.byType(ColoredBox), findsOneWidget);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
  expect(find.byType(ColoredBox), findsNothing);
});
```
Widget test **không** chứng minh iOS snapshot sạch (race native) – cần thử tay trên máy thật (platform-hardening §2.1).
### 2.5 Ý tưởng test khác 📖 (chưa chạy)
- Log: chạy luồng login THẬT với token mẫu `tok-SECRET-123`, bắt log thật (`debugPrint`/handler của logger dự án) và khẳng định không dòng log nào chứa chuỗi đó.
- Pinning: dựng `HttpServer.bindSecure` cục bộ với chứng chỉ tự ký trong test, khẳng định client pin từ chối chứng chỉ khác và chấp nhận đúng chứng chỉ ◻ (cần tạo chứng chỉ test; chi phí cao, chỉ làm với app bắt buộc pinning).

## 3. Kiểm tay không tự động hoá được (đưa vào checklist release)
- Proxy MITM với bản staging: pinning bật phải làm lời gọi API **thất bại**; xem traffic của bản dev OK (network-and-pinning §5).
- App switcher iOS và Recents Android không lộ màn nhạy cảm; chụp màn hình bị chặn nơi đã bật FLAG_SECURE.
- Gỡ app → cài lại: không còn đăng nhập sẵn bằng Keychain cũ (secrets-and-storage §2).
- Backup: kiểm tra `adb shell bmgr`/"Test backup and restore" của Android theo developer.android.com/guide/topics/data/testingbackup 📖 để xem prefs có đi vào backup không.
- Bản release: lấy APK/IPA đã build, chạy `strings`/giải nén tìm chuỗi secret và URL dev (kiểm chứng "không secret trong binary").

## 4. Công cụ ngoài (đều cần người dùng đồng ý cài/chạy; kit không tự cài)
| Công cụ | Dùng để | Lệnh/ghi chú (✔ đọc README 2026-11-06, chưa chạy trên máy này) |
|---|---|---|
| gitleaks | quét secret trong **lịch sử git** và thư mục | ✔ README: cài bằng Homebrew/Docker/binary; quét git: `gitleaks git <path>`; quét thư mục: `gitleaks dir <path>`; thoát 1 nếu có rò rỉ, 0 nếu sạch. Lệnh cũ `detect`/`protect` đã deprecated. README ghi dự án chỉ còn vá bảo mật (chuyển sang Betterleaks) – kiểm tình trạng trước khi đưa vào CI |
| trufflehog | quét secret, có xác minh credential còn sống | ✔ README: `trufflehog git file://. --results=verified`, `trufflehog filesystem . --results=verified`; thoát 183 nếu thấy kết quả khi dùng cờ fail, 1 nếu lỗi |
| MobSF | phân tích tĩnh/động APK/AAB/IPA (manifest, plist, quyền, mã native) | ✔ README: chạy bằng Docker (image `opensecurity/mobile-security-framework-mobsf`, cổng 8000, đăng nhập mặc định mobsf/mobsf – **đổi mật khẩu**, chỉ chạy nội bộ); có REST API/CLI cho CI. ◻ Dart đã biên dịch AOT nên MobSF nhìn rõ manifest/plist/quyền/thư viện native hơn là logic Dart |
| mobsfscan | quét mã nguồn Android/iOS (Java, Kotlin, XML, Info.plist, Swift, Obj-C) | ✔ README: `pip install mobsfscan`; `mobsfscan <path>`; **không liệt kê Dart/Flutter** → chỉ quét thư mục `android/` và `ios/`, không thay cho review Dart |
| pub get (advisory) | cảnh báo gói có lỗ hổng đã công bố | ✔ dart.dev/tools/pub/security-advisories: pub client báo advisory (GitHub Advisory Database) khi resolve; bỏ qua có chủ đích bằng `ignored_advisories` trong pubspec. ✔ **Không có lệnh pub audit** (đã thử: Dart 3.13.7 không có subcommand này) – đừng bịa lệnh đó |
| pub outdated | tìm gói quá cũ/discontinued | quy trình nâng cấp → flutter-upgrade; kiểm package mới → flutter-widget-packages (script `pubdev_check.py`) |
| OWASP MASTG | quy trình kiểm thử thủ công theo MASVS | MASTG v2.0.0 (2026-06) tổ chức theo test/technique/tool/demo; tra theo ID control (vd. MASVS-STORAGE-1) để chọn test |
Không gửi APK/IPA/mã nguồn của khách hàng lên dịch vụ MobSF/scan **bên ngoài** (dùng bản chạy nội bộ). Báo cáo của công cụ là *gợi ý* – xác minh từng mục trước khi coi là lỗi (có báo giả).

## 5. Quy trình báo một phát hiện bảo mật
Dùng khi review/audit hoặc khi `security_grep.sh` báo. Mỗi phát hiện một khối, đủ 6 trường:
```
[HIGH] MASVS-STORAGE-1 – refresh token lưu SharedPreferences
File:   lib/data/auth_storage.dart:42
Kịch bản: máy root/jailbreak hoặc backup Android (allowBackup=true) cho phép đọc file prefs → lấy refresh token → chiếm phiên không cần mật khẩu.
Bằng chứng: prefs.setString('refresh_token', token) (dòng 42); manifest allowBackup=true.
Cách sửa: chuyển sang flutter_secure_storage (TokenStore), đặt allowBackup=false; đã tách migration: đọc key cũ → ghi secure → xoá key cũ (cần người dùng duyệt phạm vi).
Trạng thái: sửa trong task / báo ngoài phạm vi.
```
Mức độ (giữ như checklist cũ, thêm tiêu chí để bớt tranh luận):
| Mức | Tiêu chí | Ví dụ |
|---|---|---|
| CRITICAL | Khai thác từ xa/không cần quyền trên máy; lộ secret dùng chung; tắt cơ chế bảo vệ ở prod | secret/credential trong repo hoặc binary, TLS tắt ở prod, token qua HTTP, bypass xác thực, keystore bị commit |
| HIGH | Cần quyền cục bộ hoặc điều kiện vừa phải nhưng ảnh hưởng tài khoản người dùng | token ở storage không mã hoá, log token/PII ra Crashlytics, WebView URL tuỳ ý + JS channel, deep link thao tác nhạy cảm không xác thực, provider exported |
| MEDIUM | Thiếu lớp phòng thủ, khai thác cần nhiều điều kiện | thiếu validate input, allowBackup với dữ liệu nhạy cảm, quyền thừa, dependency bỏ hoang, pin-set không có pin dự phòng |
| LOW | Hardening/thông tin | thiếu obfuscate, thiếu che app switcher, custom URL scheme, thiếu PrivacyInfo khi chưa gọi API bắt buộc |
Quy tắc xử lý: trong phạm vi task → sửa + test hồi quy; ngoài phạm vi → **báo, không sửa** (kể cả migrate prefs → secure storage); CRITICAL liên quan secret → báo ngay và nhắc **xoay khoá** (không chỉ xoá khỏi code). Không dán giá trị secret thật vào báo cáo/commit/issue (che `abcd***`).
Không tự chạy khai thác thật trên hệ thống người khác; chỉ đọc code, chạy test/quét trên repo và bản build của chính dự án.
