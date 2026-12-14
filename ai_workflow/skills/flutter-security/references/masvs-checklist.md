# MASVS v2 checklist cho Flutter (kèm lệnh kiểm tra nhanh)

Lưu ý liên kết: skill `flutter-release`, `flutter-flavors`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-offline-storage`, `flutter-social-login`, `flutter-in-app-purchase`, `flutter-firebase`, `flutter-ci-gate`, `flutter-platform-channel` là module tuỳ chọn – chỉ theo liên kết khi dự án có skill đó.

Nguồn (tra 2026-11-06): mas.owasp.org/MASVS và github.com/OWASP/masvs (thư mục controls/) – bản MASVS v2.1.0 (2024-01) là bản mới nhất; MASTG v2.0.0 (2026-06).
✔ Đã đối chiếu đủ **24 control** (8 nhóm: STORAGE, CRYPTO, AUTH, NETWORK, PLATFORM, CODE, RESILIENCE, PRIVACY) với file control chính thức; tên dưới đây là nguyên văn rút gọn.
Áp dụng lên file thay đổi: thay `<files>` bằng danh sách file (hoặc `lib` cho toàn dự án). Quét tự động: `scripts/security_grep.sh` (cột "Mã quét").

| Control (MASVS v2) | Yêu cầu (nguyên văn rút gọn) | Kiểm tra trong Flutter | Mã quét · tài liệu |
|---|---|---|---|
| STORAGE-1 | The app securely stores sensitive data | token/password/PII không ở SharedPreferences/Hive thường/file; secure storage; không secret trong repo/binary | SEC-*, STO-* · [secrets-and-storage](secrets-and-storage.md) |
| STORAGE-2 | The app prevents leakage of sensitive data | log, Crashlytics, analytics, clipboard, notification, screenshot/app switcher, backup Android (`allowBackup`, dataExtractionRules) | LOG-*, AND-03/04 · [secrets-and-storage](secrets-and-storage.md) §4, [platform-hardening](platform-hardening.md) |
| CRYPTO-1 | Current strong cryptography, used per best practices | không MD5/SHA-1 cho bảo mật, không ECB, IV ngẫu nhiên, `Random.secure()` | CRY-01/03/04 |
| CRYPTO-2 | Key management per best practices | không hardcode key; khoá trong Keystore/Keychain | CRY-02, SEC-07 |
| AUTH-1 | Secure authentication and authorization protocols | token ngắn hạn + refresh, PKCE, logout xoá token, xử lý 401; OAuth không trong WebView (flutter-social-login) | — (review tay) |
| AUTH-2 | Local authentication securely per platform best practices | `local_auth` gắn với khoá Keychain/Keystore, không chỉ bool | [platform-hardening](platform-hardening.md) §5 |
| AUTH-3 | Sensitive operations secured with additional authentication | đổi mật khẩu/thanh toán/xoá tài khoản xác thực lại phía server | [privacy-and-compliance](privacy-and-compliance.md) §5 |
| NETWORK-1 | Secures all network traffic per current best practices | HTTPS, không tắt verify TLS, không cleartext; **chú ý: cấu hình native không bảo vệ lời gọi dart:io** | NET-*, NSC-*, AND-01, IOS-01..03 · [network-and-pinning](network-and-pinning.md) §1–2 |
| NETWORK-2 | Identity pinning for all remote endpoints under the developer's control | theo cơ chế dự án (nếu có); pin dự phòng, kế hoạch xoay | NSC-03 · [network-and-pinning](network-and-pinning.md) §3 |
| PLATFORM-1 | Uses IPC mechanisms securely | deep link/intent/method channel validate input; component `exported` có lý do; Universal/App Links thay custom scheme cho việc nhạy cảm | AND-07..10, IOS-05 · [platform-hardening](platform-hardening.md) §1, §2.3, §4 |
| PLATFORM-2 | Uses WebViews securely | whitelist host, JS hạn chế, validate JavaScriptChannel | WEB-* · [platform-hardening](platform-hardening.md) §3 |
| PLATFORM-3 | Uses the user interface securely | che dữ liệu nhạy cảm ở app switcher, FLAG_SECURE màn nhạy cảm, không lộ trong notification | [platform-hardening](platform-hardening.md) §1.4, §2.1 |
| CODE-1 | Requires an up-to-date platform version | minSdk/iOS deployment target theo chính sách (flutter-upgrade) | AND-11 |
| CODE-2 | Has a mechanism for enforcing app updates | force update (remote config/API) hoạt động | — |
| CODE-3 | Only uses software components without known vulnerabilities | pub client báo advisory khi resolve, `pub outdated`, package discontinued/stale, quyền native package kéo vào | [security-testing](security-testing.md) §4 |
| CODE-4 | Validates and sanitizes all untrusted inputs | deep link, push payload, API response, QR, form, WebView message | WEB-04 · [platform-hardening](platform-hardening.md) §4 |
| RESILIENCE-1 | Validates the integrity of the platform | root/jailbreak detection (chỉ khi app thật sự cần) | [platform-hardening](platform-hardening.md) §6 |
| RESILIENCE-2 | Implements anti-tampering mechanisms | kiểm chữ ký/integrity, server-side attestation (Play Integrity/App Attest 📖) | như trên |
| RESILIENCE-3 | Implements anti-static analysis mechanisms | `--obfuscate --split-debug-info` (chỉ đổi tên symbol, không mã hoá) | AND-02/12 · [platform-hardening](platform-hardening.md) §7 |
| RESILIENCE-4 | Implements anti-dynamic analysis techniques | phát hiện debugger/hook (Frida) – tuỳ yêu cầu | như trên |
| PRIVACY-1 | Minimizes access to sensitive data and resources | quyền tối thiểu, đúng lúc | AND-05 · flutter-permissions |
| PRIVACY-2 | Prevents identification of the user | không PII trong analytics; không fingerprint tái dụng | [privacy-and-compliance](privacy-and-compliance.md) §6 |
| PRIVACY-3 | Is transparent about data collection and usage | privacy policy, Privacy Manifest, App Privacy, Data safety khớp thực tế | IOS-04/06 · [privacy-and-compliance](privacy-and-compliance.md) §2–4 |
| PRIVACY-4 | Offers user control over their data | xoá tài khoản trong app, tắt analytics | [privacy-and-compliance](privacy-and-compliance.md) §5–6 |
Lưu ý phạm vi RESILIENCE: MASVS xếp nhóm này là *tuỳ rủi ro* (profile MAS-R); không bắt buộc cho app thông thường. Các nhóm còn lại là nền tảng cho mọi app.

## Lệnh grep nhanh (bổ sung cho script; chạy tay khi cần xem chi tiết)
```bash
# Secret hardcode
grep -nEi "(api[_-]?key|secret|password|token|client[_-]?secret)\s*[:=]\s*['\"][^'\"]{12,}" <files>
# Token/PII vào storage không an toàn
grep -nE "SharedPreferences|Hive\.box|File\(.*\)\.writeAs" <files> | grep -iE "token|password|pass|otp|email|phone|card"
# TLS bị tắt / cleartext
grep -rnE "badCertificateCallback|HttpOverrides|onBadCertificate|http://" <files>
grep -n "usesCleartextTraffic\|android:allowBackup\|android:exported\|dataExtractionRules" android/app/src/main/AndroidManifest.xml
grep -n -A2 "NSAllowsArbitraryLoads" ios/Runner/Info.plist
# Log dữ liệu nhạy cảm
grep -nE "(print|debugPrint|log|Logger\.[a-z]+)\(.*(token|password|authorization|otp|email|phone)" -i <files>
# WebView & deep link
grep -nE "JavaScriptMode\.unrestricted|addJavaScriptChannel|loadRequest|NavigationDelegate" <files>
grep -nE "Uri\.parse\(|queryParameters\[|getInitialLink|uriLinkStream|onGenerateRoute" <files>
# Random không an toàn cho mục đích bảo mật
grep -nE "Random\(\)" <files>
# Secret trong binary đã build (kiểm chứng sau release)
unzip -p build/app/outputs/flutter-apk/app-release.apk lib/arm64-v8a/libapp.so | strings | grep -E "AKIA|sk_live_|BEGIN .*PRIVATE KEY"
```
Phần grep tay có nhiều báo giả hơn script (vd. tên khoá lưu trữ `'access_token'`); script lọc comment, tên khoá không có chữ số, mẫu pinning hợp lệ.

## Mức độ (tiêu chí chi tiết: [security-testing](security-testing.md) §5)
- **CRITICAL**: secret/credential lộ trong repo/binary, TLS tắt ở prod, token gửi qua HTTP, bypass xác thực.
- **HIGH**: token trong storage không mã hoá, log token/PII ra Crashlytics, WebView load URL tuỳ ý + JS channel, deep link điều hướng tới thao tác nhạy cảm không xác thực.
- **MEDIUM**: thiếu validate input, allowBackup chứa dữ liệu nhạy cảm, quyền thừa, dependency bỏ hoang.
- **LOW**: thiếu obfuscate, thiếu che app switcher, hardening khác.
