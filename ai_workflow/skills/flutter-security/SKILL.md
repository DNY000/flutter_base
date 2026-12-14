---
name: flutter-security
description: Rule bảo mật bắt buộc cho app Flutter theo OWASP MASVS v2 – secret/API key, lưu token, HTTPS và certificate pinning, log PII, WebView, deep link, chặn screenshot, root/jailbreak, obfuscate, Privacy Manifest iOS và Data safety, xoá tài khoản; kèm script quét security_grep.sh. Dùng khi code đụng tới auth/token, dữ liệu người dùng, network, storage, WebView, file, quyền hệ thống, hoặc khi review/audit bảo mật.
---

# Flutter security rules (bắt buộc)

Chuẩn: OWASP MASVS v2.1.0 – 24 control, 8 nhóm (STORAGE, CRYPTO, AUTH, NETWORK, PLATFORM, CODE, RESILIENCE, PRIVACY) + MASTG v2 (✔ đã đối chiếu 2026-11-06).
Nguồn: mas.owasp.org/MASVS · docs.flutter.dev/security (chủ yếu về báo lỗ hổng của Flutter SDK, giữ SDK/dependency mới) · docs.flutter.dev/deployment/obfuscate ·
developer.android.com (security-config, autobackup) · developer.apple.com (privacy manifest) · Play Console Help (Data safety). Mỗi reference có danh sách nguồn riêng và ký hiệu ✔ đã kiểm chứng · 📖 theo tài liệu · ◻ kinh nghiệm.
**Quy tắc số 1: làm theo cơ chế dự án ĐANG có** (lớp secure storage, ApiClient, pinning, logger…) – không thêm package/migrate ngoài phạm vi; dự án Dart 2.x/Flutter cũ: package mới có thể không cài được (flutter-widget-packages/references/flutter-compat.md).

## Nhận diện trước
Đọc code, không đoán: secure storage nào, client HTTP nào, có pinning/logger/flavor không. Rồi quét nhanh (chỉ đọc, thoát 1 nếu có CRITICAL/HIGH):
```bash
bash .claude/skills/flutter-security/scripts/security_grep.sh            # --strict: cả MEDIUM · --no-color · [thư mục dự án]
```
Soát `lib/`, `android/`, `ios/`, `pubspec.yaml`, file nhạy cảm bị commit; che giá trị secret trong kết quả. Là bộ lọc regex: **không thấy gì ≠ an toàn**, báo hiệu cần đọc mã (bỏ qua dòng đã duyệt bằng comment `security-ignore: <lý do>`).

## Quy trình khi nhận task đụng bảo mật
1. Nhận diện cách dự án đang làm; chạy script quét ở trên.
2. Đọc reference đúng chủ đề (bảng dưới); sửa trong phạm vi task theo MUST.
3. Việc cần dependency mới / đổi kiến trúc / migrate dữ liệu cũ → hỏi người dùng trước.
4. Viết test ở tầng thấp nhất (rules-and-review §3; mẫu hồi quy theo flutter-testing); ghi phát hiện còn lại theo mẫu báo lỗi; chạy lại script và `Kiểm tra xong`.

## MUST (rút gọn – nguyên văn từng rule: [references/rules-and-review.md](references/rules-and-review.md) §1)
1. **Không secret trong code/repo**; mọi thứ trong binary coi như công khai (envied/obfuscate chỉ làm khó); secret thật ở backend; lỡ commit → xoay khoá. Firebase `apiKey` là public – bảo vệ bằng App Check + restrict key + Rules.
2. **Token/credential chỉ ở secure storage** (Keychain/Keystore); xoá khi logout; Android loại backup dữ liệu nhạy cảm; code cũ dùng prefs → báo, không tự migrate.
3. **Chỉ HTTPS**, không `badCertificateCallback => true`, không `NSAllowsArbitraryLoads`/cleartext; cấu hình native **không** áp cho `dart:io` → chặn http ở tầng Dart; pinning chỉ khi dự án đã có cơ chế (kèm pin dự phòng).
4. **Log không chứa** token, mật khẩu, OTP, Authorization, PII, số thẻ; log debug chỉ ở `kDebugMode`.
5. **Auth**: 401 → refresh 1 lần rồi logout; OAuth dùng PKCE + system browser (không WebView); thao tác nhạy cảm xác thực lại phía server; biometric chỉ là lớp mở khoá cục bộ.
6. **Input không tin cậy** (deep link, push, QR, clipboard, WebView message, API): validate, whitelist host/route (so khớp **bằng**, không `contains`), `Uri.https(...)`, không ghép chuỗi vào URL/SQL/HTML.
7. **WebView**: whitelist URL, JS chỉ bật khi cần, validate `JavaScriptChannel`, chặn điều hướng ra domain lạ, không đưa token vào URL.
8. **File/ảnh/upload**: kiểm tra kích thước + MIME/đuôi; file tạm trong thư mục app và xoá sau dùng.
9. **Quyền hệ thống**: xin đúng lúc, tối thiểu, xử lý bị từ chối; usage description rõ (iOS).
10. **Màn nhạy cảm**: cân nhắc chặn screenshot/che ở background (thử máy thật); không để dữ liệu nhạy cảm trong notification preview.
11. **Dependency mới** cần lý do, maintainer uy tín, không discontinued; kiểm quyền native và SDK thu thập gì; thêm package = hỏi người dùng.
12. **Release**: `--obfuscate --split-debug-info` (lưu symbols theo version); không bật debug flag/endpoint dev ở flavor prod.
13. **Tài khoản & riêng tư**: app cho tạo tài khoản → có xoá tài khoản trong app (✔ Apple 5.1.1(v), Google Play); thêm SDK thu thập dữ liệu → cập nhật Privacy Manifest, App Privacy, Data safety.
14. **Root/jailbreak detection, pinning, chặn screenshot toàn app** là quyết định sản phẩm: chỉ thêm khi được yêu cầu; nói rõ giới hạn.

## Tình huống / việc → rule · đọc file nào (thư mục `references/`)
| Tình huống / việc | Rule | Đọc |
|---|---|---|
| Soát checklist 24 control MASVS + lệnh grep + mức độ | — | [masvs-checklist.md](references/masvs-checklist.md) |
| "Lưu token ở đâu", token trong prefs; "giấu API key", lộ key trên GitHub; dart-define vs envied vs backend; backup Android; logout | 1, 2 | [secrets-and-storage.md](references/secrets-and-storage.md) §1–3, §6 |
| HTTPS/ATS/cleartext, network_security_config, cert pinning (dio/http), `badCertificateCallback`, proxy/SSL error khi dev | 3 | [network-and-pinning.md](references/network-and-pinning.md) §1, §3, §5 |
| Chặn screenshot, ảnh app switcher; root/jailbreak; WebView, JS channel; obfuscate/release | 7, 10, 12, 14 | [platform-hardening.md](references/platform-hardening.md) §1.4, §2.1, §3, §6, §7 |
| Deep link/push mở màn nhạy cảm | 6 | platform-hardening §4 (+ nếu dự án có skill `flutter-push-deeplink`) |
| Privacy Manifest / required reason API, App Privacy, Data safety, xoá tài khoản, consent analytics | 11, 13 | [privacy-and-compliance.md](references/privacy-and-compliance.md) §2–6 |
| Quét tự động, viết test bảo mật theo tầng, công cụ ngoài, mẫu báo lỗi | — | [security-testing.md](references/security-testing.md) §2, §5 |
| Nguyên văn 14 rule, soát diff theo loại file, quy trình báo phát hiện | 1–14 | [rules-and-review.md](references/rules-and-review.md) |

## Khi review diff
Xem theo loại file đổi (`pubspec.yaml`, `*.dart`, `AndroidManifest.xml`/gradle, `Info.plist`/entitlements/`PrivacyInfo.xcprivacy`, CI/script, logout/xoá tài khoản):
danh sách soát từng loại ở [rules-and-review.md](references/rules-and-review.md) §2. Mỗi diff: chạy script quét, rồi đọc mã theo checklist cuối từng reference.
Phát hiện → ghi mức độ, MASVS control, `file:line`, kịch bản khai thác, cách sửa; trong phạm vi task → sửa + test hồi quy; ngoài phạm vi → báo người dùng, không tự sửa/migrate. Không dán secret thật vào báo cáo.

## Liên kết
Lõi: `flutter-networking` (client, token refresh, log) · `flutter-permissions` · `flutter-testing` (tầng test) · `flutter-upgrade` (advisory, nâng package).
Nếu dự án có skill tương ứng: `flutter-offline-storage` (kho, logout, mã hoá DB) · `flutter-push-deeplink` (route an toàn từ payload/link) ·
`flutter-release` (ký app, symbols, privacy manifest, store) · `flutter-flavors` (cấu hình/secret theo môi trường) ·
`flutter-crash-analytics` (PII, consent) · `flutter-social-login` (OAuth PKCE, Sign in with Apple) · `flutter-in-app-purchase` (xác thực biên lai ở server) · `flutter-firebase` (App Check, Security Rules).

## Kiểm tra xong
- [ ] Đã chạy security_grep.sh trên dự án; mọi CRITICAL/HIGH đã sửa hoặc báo (kèm lý do nếu dùng `security-ignore`)
- [ ] Không secret/key/token trong code, asset, `.env` bị commit; secret thật nằm ở backend
- [ ] Token chỉ ở secure storage; logout/xoá tài khoản xoá sạch dữ liệu cục bộ; Android backup đã xử lý
- [ ] Chỉ HTTPS, không tắt verify TLS; (nếu có pinning) có pin dự phòng + kế hoạch xoay
- [ ] Không log token/PII; input từ link/push/WebView/API đã whitelist + có test ca độc hại
- [ ] Màn nhạy cảm đã quyết định che/chặn screenshot (đã thử máy thật) hoặc ghi lý do không cần
- [ ] Release: obfuscate + symbols đã lưu; Privacy Manifest, App Privacy, Data safety khớp SDK đang dùng
- [ ] Phát hiện ngoài phạm vi đã báo người dùng (mức độ, MASVS ID, file:line, cách sửa)
