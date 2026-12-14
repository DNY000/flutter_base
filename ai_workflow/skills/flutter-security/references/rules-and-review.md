# 14 rule MUST (bản đầy đủ), soát diff theo loại file, test và báo phát hiện

Lưu ý liên kết: skill `flutter-release`, `flutter-flavors`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-offline-storage`, `flutter-social-login`, `flutter-in-app-purchase`, `flutter-firebase`, `flutter-ci-gate`, `flutter-platform-channel` là module tuỳ chọn – chỉ theo liên kết khi dự án có skill đó.

Tách từ SKILL.md (SKILL.md giữ bản rút gọn từng rule). Đọc khi cần nguyên văn lý do/ngoại lệ của một rule, hoặc khi review diff.
Ký hiệu: ✔ đã kiểm chứng · 📖 theo tài liệu · ◻ kinh nghiệm.

## 1. MUST – không có ngoại lệ nếu chưa hỏi người dùng
1. **Không secret trong code/repo**: không hardcode API secret, client secret, private key, token. Cấu hình theo flavor qua
   `--dart-define`/`--dart-define-from-file` (file không commit) hoặc backend. Mọi thứ trong app binary coi như công khai –
   kể cả khi dùng envied/obfuscate (✔ chỉ làm khó, không mã hoá). Secret thật → backend giữ, app gọi backend.
   (Firebase `apiKey` là public theo thiết kế – bảo vệ bằng App Check + restrict key + Security Rules.) Lỡ commit → xoay khoá, không chỉ xoá khỏi code.
2. **Token/credential** chỉ lưu bằng secure storage (Keychain/Keystore, ví dụ `flutter_secure_storage`), không
   SharedPreferences/Hive thường/file. Xoá sạch khi logout. Code cũ đang dùng prefs → báo cáo, không tự migrate ngoài phạm vi.
   Android: tắt/loại backup cho dữ liệu nhạy cảm (`allowBackup`, `dataExtractionRules`).
3. **Network**: chỉ HTTPS; không `badCertificateCallback => true`, không tắt verify TLS kể cả debug commit;
   Android `usesCleartextTraffic=false`, iOS không mở `NSAllowsArbitraryLoads`. Pinning cho API của mình khi dự án đã có cơ chế (có pin dự phòng).
   ✔ Lưu ý: cấu hình native (network_security_config, ATS) **không** áp dụng cho lời gọi `dart:io` (http/dio) → cần chặn http ở tầng Dart (network-and-pinning §1).
4. **Log**: không log token, mật khẩu, OTP, header Authorization, body request/response chứa PII, số thẻ.
   Log debug chỉ chạy ở `kDebugMode`; Crashlytics không gắn PII (dùng user id nội bộ, không email/số điện thoại).
5. **Auth**: 401 → refresh token 1 lần rồi logout; không lưu mật khẩu; OAuth dùng PKCE + system browser, không WebView.
   Thao tác nhạy cảm (đổi mật khẩu, thanh toán, xoá tài khoản) cần xác thực lại phía server; biometric chỉ là lớp mở khoá
   cục bộ, không thay thế xác thực server.
6. **Input không tin cậy** (deep link, push payload, QR, clipboard, WebView message, response API): validate kiểu/phạm vi,
   whitelist host/route (so khớp host **bằng**, không `contains`); không ghép chuỗi vào URL/SQL/HTML; dùng `Uri.https(...)` hoặc encode tham số.
7. **WebView**: chỉ load URL whitelist; JavaScript chỉ bật khi cần; `JavaScriptChannel` validate message;
   chặn điều hướng ra domain lạ (`NavigationDelegate`); không inject token vào URL.
8. **File/ảnh/upload**: kiểm tra kích thước + MIME/đuôi; file tạm trong thư mục app, xoá sau dùng; không lưu dữ liệu nhạy cảm ra bộ nhớ chung.
9. **Quyền hệ thống**: xin đúng lúc cần, tối thiểu, xử lý bị từ chối; khai báo usage description rõ ràng (iOS) – MASVS-PRIVACY.
10. **Màn hình nhạy cảm** (OTP, thanh toán, thông tin sức khoẻ): cân nhắc chặn screenshot (FLAG_SECURE)/che khi app ở background (cần thử máy thật); không đưa dữ liệu nhạy cảm vào notification preview.
11. **Dependency**: package mới phải có lý do, maintainer uy tín (pub.dev verified publisher/popularity), không bản bị discontinued; kiểm tra quyền native nó thêm vào và SDK đó thu thập gì (Privacy Manifest/Data safety). Thêm package = hỏi người dùng.
12. **Release**: build với `--obfuscate --split-debug-info=<dir>` (lưu symbols theo version – flutter-release); không bật debug flag/endpoint dev trong flavor prod; không để `debugPrint` dữ liệu nhạy cảm.
13. **Tài khoản & quyền riêng tư**: app cho tạo tài khoản → phải có xoá tài khoản trong app (✔ Apple 5.1.1(v), Google Play); thêm SDK thu thập dữ liệu → cập nhật Privacy Manifest, App Privacy, Data safety.
14. **Root/jailbreak detection, pinning, chặn screenshot toàn app** là quyết định sản phẩm: chỉ thêm khi người dùng/yêu cầu hợp đồng đòi; luôn nói rõ giới hạn (kẻ tấn công có quyền trên máy qua mặt được).

## 2. Khi review diff (xem theo loại file đổi)
- **`pubspec.yaml`**: dependency mới (rule 11, hỏi người dùng); asset `.env`/khoá/chứng chỉ riêng tư; `dependency_overrides`/git dependency không ghim.
- **`lib/**/*.dart`**: secret/URL http; log có biến nhạy cảm; `badCertificateCallback`/`HttpOverrides`; lưu token ngoài secure storage; `Random()` cho token; WebView/deep link thiếu whitelist; `Uri.parse` ghép chuỗi từ input ngoài.
- **`AndroidManifest.xml`, `res/xml/*.xml`, `*.gradle(.kts)`**: component `exported`; `allowBackup`/`dataExtractionRules`; cleartext; user CA/pin-set; quyền mới; `debuggable`; signingConfig và mật khẩu keystore.
- **`ios/Runner/Info.plist`, `*.entitlements`, `PrivacyInfo.xcprivacy`**: ATS exception; URL scheme; usage description; khai báo API required-reason; entitlement mới.
- **CI/script/`.gitignore`**: secret in log CI; file `.env`, keystore, `key.properties` có trong `.gitignore`; bước quét secret.
- **Logout/xoá tài khoản/auth**: xoá đủ token, cache, DB, cookie WebView, push token; xác thực lại ở server.
- Mỗi diff: chạy script quét, rồi đọc mã theo checklist ở cuối từng reference.

## 3. Test và phát hiện
Test bảo mật đặt ở tầng thấp nhất kiểm được (unit: parser/whitelist/logout/interceptor; widget: lớp che, ô mật khẩu; Patrol/Maestro chỉ phần cần OS/bản build thật) – bảng tầng ở **flutter-testing**, ví dụ chạy được ở security-testing §2.
Phát hiện → ghi mức độ, MASVS control, `file:line`, kịch bản khai thác, cách sửa (mẫu security-testing §5). Trong phạm vi task → sửa + test hồi quy; ngoài phạm vi → báo người dùng, không tự sửa/migrate. Không dán giá trị secret thật vào báo cáo.

## Kiểm tra xong
- [ ] Mỗi rule 1–14 đã đối chiếu với diff/mã đang sửa
- [ ] Phát hiện ghi đủ mức độ, MASVS control, `file:line`, kịch bản khai thác, cách sửa; không dán giá trị secret thật
