# Secret, lưu token và dữ liệu cục bộ (MASVS-STORAGE, MASVS-CRYPTO)

Lưu ý liên kết: skill `flutter-release`, `flutter-flavors`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-offline-storage`, `flutter-social-login`, `flutter-in-app-purchase`, `flutter-firebase`, `flutter-ci-gate`, `flutter-platform-channel` là module tuỳ chọn – chỉ theo liên kết khi dự án có skill đó.

Nguồn (tra 2026-11-06): docs.flutter.dev/deployment/obfuscate · pub.dev/packages/flutter_secure_storage (11.2.0) · pub.dev/packages/envied (1.3.10) ·
developer.android.com/identity/data/autobackup · mas.owasp.org/MASVS (controls STORAGE-1/2, CRYPTO-1/2).
Ký hiệu: ✔ đã kiểm chứng với nguồn chính thức · 📖 theo tài liệu, chưa chạy thử · ◻ kinh nghiệm/chưa kiểm chứng.
Ví dụ Dart bên dưới đã analyze sạch và chạy test thật trên Flutter 3.47.8 (dự án mẫu) – trừ chỗ ghi 📖.

## 1. Secret nằm ở đâu thì an toàn đến đâu
Nguyên tắc nền ✔ (Flutter obfuscate doc): `--obfuscate` chỉ đổi tên symbol, **không mã hoá** chuỗi/tài nguyên – "Don't store secrets in the app".
Mọi chuỗi trong binary (kể cả giá trị `--dart-define`, đầu ra của envied) trích ra được bằng công cụ phân tích tĩnh.

| Cách | Có trong binary? | Dùng cho | Không dùng cho |
|---|---|---|---|
| `--dart-define` / `--dart-define-from-file` (✔ cờ của Flutter) | Có (hằng compile-time, đọc bằng `String.fromEnvironment`) | Cấu hình theo môi trường: base URL, flavor, khoá **public** (Maps, Firebase apiKey, Sentry DSN) | Client secret, private key, mật khẩu, token dịch vụ |
| envied (`@Envied`, `obfuscate: true`) ✔ README | Có – chỉ bị mã hoá nhẹ; README nói rõ "a determined individual may still be able to retrieve them" | Giấu khoá public khỏi `grep` thô trong repo/binary, tránh commit `.env` | Bất kỳ thứ gì cần bí mật thật |
| Backend giữ secret, app gọi backend (BFF/proxy) | Không | Khoá dịch vụ bên thứ ba (payment, SMS, AI, S3), client secret OAuth | — (đây là đáp án đúng cho secret thật) |
| Token ngắn hạn cấp lúc chạy (pre-signed URL, custom token Firebase, App Check token) | Không | Upload/tải file, gọi dịch vụ có quota | — |

Quy tắc chọn: **secret thật → backend**. Khoá "public theo thiết kế" (Firebase `apiKey`, Maps key) → vẫn nằm trong app nhưng phải
*giới hạn* ở phía nhà cung cấp (restrict theo package name + SHA-1 / bundle id, giới hạn API, App Check) – xem checklist ở cuối.
Nếu người dùng yêu cầu "giấu API key cho an toàn" → giải thích bảng trên, đề xuất backend; không hứa envied là bảo mật.

```bash
# ✔ truyền cấu hình lúc build (file KHÔNG commit; commit file mẫu env.example.json)
flutter run --dart-define-from-file=env/dev.json
flutter build appbundle --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols/1.4.0+57
```
```dart
// ✔ đọc cấu hình; không đặt defaultValue là giá trị thật
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
// ✘ nằm trong binary dù có hay không có cờ --dart-define
const apiSecret = String.fromEnvironment('API_SECRET', defaultValue: 'sk_live_abc123...');
```
Kiểm tra repo không có secret: dùng `scripts/security_grep.sh` (mẫu SEC-01..09), thêm gitleaks/trufflehog cho lịch sử git – xem [security-testing.md](security-testing.md).
Đã lỡ commit secret → **xoay khoá ngay** (thu hồi và cấp mới); xoá khỏi lịch sử git là việc phụ, không thay thế việc xoay.
Cấu hình theo flavor (base URL, file dart-define từng môi trường) → skill flutter-flavors.

## 2. flutter_secure_storage (bản 11.2.0, tra 2026-11-06)
- **Android** ✔ README: từ 10.0.0 mặc định RSA-OAEP bọc khoá + AES-GCM lưu dữ liệu (Android Keystore); `encryptedSharedPreferences` của Jetpack Security
  **đã deprecated, không còn khuyến nghị**. minSdk 23. Dữ liệu cũ tự migrate khi đổi thuật toán (`migrateOnAlgorithmChange`, mặc định bật).
  Dự án đang dùng bản cũ (≤ 9.x) có tuỳ chọn `encryptedSharedPreferences: true` → **không tự đổi**, báo người dùng; nâng major theo skill flutter-upgrade.
- **iOS** ✔ README: `IOSOptions(accessibility: ...)` với `unlocked` (mặc định), `first_unlock`, `first_unlock_this_device`.
  Chọn theo nhu cầu: cần đọc khi app chạy nền sau khi máy khởi động (push silent, background fetch) → `first_unlock`/`first_unlock_this_device`;
  `_this_device` còn không chuyển sang máy mới qua backup. Không có nhu cầu nền → để `unlocked`.
- **Dữ liệu Keychain có thể còn lại sau khi gỡ app rồi cài lại** (iOS) ◻ – hành vi phổ biến, Apple không bảo đảm; README plugin không đề cập (✔ đã đọc, không có).
  Hệ quả: người dùng cài lại vẫn "đăng nhập sẵn" hoặc token cũ còn đó. Cách xử lý ◻ thường dùng: lưu cờ "đã chạy lần đầu" ở SharedPreferences
  (bị xoá khi gỡ app); lần chạy đầu thấy cờ chưa có → xoá sạch secure storage rồi mới dùng. **Tự kiểm trên máy thật** trước khi tin.
- **Android backup** ✔ README: Auto Backup có thể khôi phục file prefs nhưng khoá Keystore không đi theo → lỗi `InvalidKeyException: Failed to unwrap key`.
  README khuyến nghị `android:allowBackup="false"` hoặc loại file prefs của plugin khỏi backup. Xem §4.
- macOS cần entitlement `keychain-access-groups` (✔ README); mô tả ngắn, không phải trọng tâm của kit.

```dart
// ✔ bọc sau một lớp (inject được, test bằng FlutterSecureStorage.setMockInitialValues)
class TokenStore {
  TokenStore([FlutterSecureStorage? s])
      : _s = s ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
            );
  final FlutterSecureStorage _s;
  static const _kRefresh = 'refresh_token';
  Future<void> saveRefresh(String v) => _s.write(key: _kRefresh, value: v);
  Future<String?> readRefresh() => _s.read(key: _kRefresh);
  Future<void> clearOnLogout() => _s.deleteAll();
}
```
```dart
// ✘ token vào SharedPreferences – file XML/plist đọc được trên máy root/jailbreak và có trong backup
await prefs.setString('access_token', token);
```
Chọn kho theo loại dữ liệu (token → secure storage; cờ UI → shared_preferences; DB) và dữ liệu theo user → skill **flutter-offline-storage**. Skill này chỉ chặn sai chỗ lưu secret.
Access token ngắn hạn có thể giữ trong bộ nhớ (biến của repository); chỉ **refresh token** cần xuống secure storage.

## 3. Xoá khi logout / xoá tài khoản (STORAGE-2, PRIVACY-4)
Logout phải xoá: token (secure storage), cache/DB gắn với user, file tải về riêng tư, push token trên server (huỷ đăng ký), cookie WebView
(`WebViewCookieManager().clearCookies()` 📖), ảnh/PDF tạm; reset state trong bộ nhớ (provider/bloc). `deleteAll()` xoá **mọi** key của app
trong namespace plugin – nếu có key không thuộc user (cờ "đã xem onboarding" nằm ở prefs, không phải ở đây) thì chọn xoá từng key.
Test: unit test với `FlutterSecureStorage.setMockInitialValues` (dữ liệu mẫu) – gọi logout bằng code thật → mọi key rỗng (mẫu ở [security-testing.md](security-testing.md)).

## 4. Android backup / data extraction (STORAGE-2)
✔ developer.android.com/identity/data/autobackup: Auto Backup mặc định bao gồm shared preferences, `filesDir`, thư mục database, external files; `cache`/`noBackupFiles` bị loại.
`allowBackup` mặc định `true`; Android 12+ (targetSdk ≥ 31) dùng `android:dataExtractionRules` (cloud-backup, device-transfer); Android ≤ 11 dùng `android:fullBackupContent`.
Chú ý ✔: với targetSdk ≥ 31, trên một số máy `allowBackup="false"` tắt backup lên cloud nhưng **không tắt device-to-device transfer** → dùng `dataExtractionRules` để chặn cả hai.
```xml
<!-- AndroidManifest.xml -->
<application
    android:allowBackup="false"
    android:dataExtractionRules="@xml/data_extraction_rules"
    android:fullBackupContent="@xml/backup_rules" ... >

<!-- res/xml/data_extraction_rules.xml : chỉ giữ thứ không nhạy cảm; một khi có <include>, mọi thứ khác KHÔNG được sao lưu -->
<data-extraction-rules>
  <cloud-backup disableIfNoEncryptionCapabilities="true">
    <include domain="sharedpref" path="settings.xml"/>
  </cloud-backup>
  <device-transfer>
    <include domain="sharedpref" path="settings.xml"/>
  </device-transfer>
</data-extraction-rules>

<!-- res/xml/backup_rules.xml (Android ≤ 11) -->
<full-backup-content>
  <include domain="sharedpref" path="settings.xml"/>
</full-backup-content>
```
Chọn A (tắt hẳn `allowBackup=false`) khi app có dữ liệu nhạy cảm và không cần khôi phục; chọn B (rules) khi muốn giữ cài đặt người dùng. Đừng để mặc định nếu app lưu token/PII.
Tên file prefs của `shared_preferences` Android là `FlutterSharedPreferences.xml` ◻ (kiểm trong thư mục shared_prefs khi cần loại trừ chính xác).
iOS: file trong Documents mặc định vào iCloud/iTunes backup; dữ liệu cache tái tạo được → đặt ở thư mục Caches hoặc đánh dấu loại khỏi backup (`isExcludedFromBackup`) 📖.

## 5. Crypto trong app (CRYPTO-1/2) – dùng ít, đúng
Ưu tiên **không tự mã hoá**: để TLS bảo vệ đường truyền, Keychain/Keystore bảo vệ khoá. Cần mã hoá dữ liệu cục bộ (DB, file) → sinh khoá ngẫu nhiên lần đầu,
cất trong secure storage, dùng AES-GCM với nonce ngẫu nhiên mỗi lần (✘ ECB, ✘ IV cố định/zero, ✘ khoá ghi trong mã). Mật khẩu người dùng **không** băm ở client để "thay" server.
- `Random.secure()` cho token/nonce/salt; `Random()` không an toàn cho bảo mật.
- MD5/SHA-1 không dùng cho mật khẩu, chữ ký, token (checksum không bảo mật thì được).
- Thư viện `encrypt`: 📖 `IV.fromLength(n)` tạo IV toàn số 0 – dùng `IV.fromSecureRandom(n)`; `scripts/security_grep.sh` báo mẫu CRY-01..04.
- Mã hoá DB cục bộ (SQLCipher…) → flutter-offline-storage (mục ghi chú mã hoá).

## 6. Checklist khoá "public" (Firebase/Maps…) ◻ theo console nhà cung cấp – kiểm tay
- [ ] API key Google Cloud: restrict "Android apps" (package + SHA-1 của upload/app signing key) và "iOS apps" (bundle id) + giới hạn danh sách API.
- [ ] Firebase: Security Rules chặt (không `allow read, write: if true`); bật App Check cho dịch vụ dùng (skill flutter-firebase nếu có).
- [ ] Khoá có hạn mức/billing alert; có quy trình xoay khoá khi nghi lộ.
