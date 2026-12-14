# Firebase Auth (cơ bản) & App Check

Nguồn (2026-11-06): mã nguồn `firebase_auth` 7.0.1 (dartdoc các mã lỗi, `authStateChanges/idTokenChanges/userChanges`, `setPersistence`, `useAuthEmulator`),
`firebase_app_check` 0.5.1 + `firebase_app_check_platform_interface` 0.5.1+3 (CHANGELOG, các lớp provider), firebase.google.com/docs/app-check/flutter/default-providers.
Đăng nhập Google/Apple/Facebook: skill `flutter-social-login`. Lưu token/secret: `flutter-security`. Ví dụ AuthRepository/test ✔ chạy thật (Flutter 3.47.8).

## 1. Ba stream – chọn đúng (✔ dartdoc plugin)
| Stream | Phát khi | Dùng cho |
|---|---|---|
| `authStateChanges()` | đăng nhập / đăng xuất | router guard, chuyển Login ↔ Home |
| `idTokenChanges()` | như trên **+ token được làm mới** | cập nhật header gọi API riêng nếu bạn tự giữ token |
| `userChanges()` | tất cả trên **+ đổi hồ sơ, link/unlink provider** | màn hình hồ sơ cần phản ứng đổi tên/email/provider (khỏi `reload()` thủ công) |
- 📖 Stream phát giá trị đầu tiên sau khi SDK khôi phục phiên từ máy (◻ phần diễn giải về lỗi "bị đá ra Login" là kinh nghiệm) → **trước khi có sự kiện đầu, app chưa biết đã đăng nhập hay chưa**: splash/loading, đừng mặc định "chưa đăng nhập" rồi đá người dùng ra Login (nguyên nhân hay gặp của "bị đăng xuất mỗi lần mở app" ở màn hình, trong khi phiên vẫn còn). Dùng `currentUser` đồng bộ chỉ cho đọc nhanh, không dùng để quyết định điều hướng lúc khởi động.
- `User` là kiểu Firebase → map sang model app ở repository (uid, email, displayName, isAnonymous…).

## 2. Mẫu AuthRepository (✔ biên dịch + test)
```dart
enum AuthFailure { invalidCredentials, emailInUse, weakPassword, tooManyRequests, network, disabled, unknown }
class AuthException implements Exception { const AuthException(this.failure); final AuthFailure failure; }

AuthFailure mapAuthCode(String code) => switch (code) {                     // Dart 3 switch expression
      'invalid-credential' || 'wrong-password' || 'user-not-found' || 'invalid-email' => AuthFailure.invalidCredentials,
      'email-already-in-use' => AuthFailure.emailInUse,
      'weak-password' => AuthFailure.weakPassword,
      'too-many-requests' => AuthFailure.tooManyRequests,
      'network-request-failed' => AuthFailure.network,
      'user-disabled' => AuthFailure.disabled,
      _ => AuthFailure.unknown,
    };

class AuthRepository {
  AuthRepository(this._auth);                                                // inject FirebaseAuth
  final FirebaseAuth _auth;
  Stream<String?> get uidChanges => _auth.authStateChanges().map((u) => u?.uid);
  Future<void> signIn(String email, String password) async {
    try { await _auth.signInWithEmailAndPassword(email: email, password: password); }
    on FirebaseAuthException catch (e) { throw AuthException(mapAuthCode(e.code)); }
  }
  Future<void> signOut() => _auth.signOut();
}
```
Dự án Dart 2.x: thay `switch` expression bằng `switch`/if truyền thống (không dùng patterns).
- Thông điệp UI lấy từ l10n theo `AuthFailure` (`flutter-i18n`), **không hiển thị `e.message`** của Firebase (tiếng Anh, lộ chi tiết). Form: lỗi hiện dưới ô (`flutter-forms`). Thông điệp sai thông tin đăng nhập nên chung chung ("Email hoặc mật khẩu không đúng") – không tiết lộ email có tồn tại.

## 3. Mã lỗi `FirebaseAuthException.code` hay gặp (✔ từ dartdoc plugin 7.0.1)
| Hàm | Mã |
|---|---|
| `signInWithEmailAndPassword` | `invalid-email`, `user-disabled`, **`invalid-credential`** (thay cho `user-not-found`/`wrong-password` – hai mã này đánh dấu *deprecated*; khi bật email enumeration protection SDK chỉ báo invalid-credential), `too-many-requests`, `user-token-expired`, `network-request-failed`, `operation-not-allowed` |
| `createUserWithEmailAndPassword` | `email-already-in-use`, `invalid-email`, `operation-not-allowed`, `weak-password`, `too-many-requests`, `network-request-failed` |
| `User.linkWithCredential` | `provider-already-linked`, `invalid-credential`, **`credential-already-in-use`**, `email-already-in-use`, `operation-not-allowed`, `invalid-email`, `invalid-verification-code`, `invalid-verification-id` |
| Hành động nhạy cảm (đổi mật khẩu/email, xoá tài khoản) | `requires-recent-login` 📖 → yêu cầu nhập lại mật khẩu rồi `reauthenticateWithCredential` |
| Đăng nhập khác cách cho cùng email | `account-exists-with-different-credential` 📖 (thường từ social login – xem `flutter-social-login`) |
- `too-many-requests`: hiển thị "thử lại sau", **không** tự retry; `network-request-failed`: cho phép thử lại.
- Dùng mã dạng chuỗi, không so `e.message`. Mã không biết → `unknown` + log non-fatal (không kèm email/PII; `flutter-crash-analytics`).

## 4. Phiên đăng nhập, persist, đăng xuất
- Mobile: SDK **tự lưu phiên** (Keychain/Android) – không tự lưu token vào SharedPreferences; `setPersistence` **chỉ web** ✔ (dartdoc: "only supported on web based platforms").
- Đăng xuất = (1) huỷ listener Firestore/stream của người dùng, (2) `signOut()`, (3) xoá cache cục bộ gắn với người dùng (`flutter-offline-storage`), (4) xoá token FCM trên server nếu có (`flutter-push-deeplink`), (5) `clearPersistence()` của Firestore chỉ làm được lúc khởi động – nếu cần tách dữ liệu giữa tài khoản trên cùng thiết bị, tắt persistence hoặc xoá khi mở app lần sau.
- Gọi API backend riêng với ID token: lấy bằng `user.getIdToken()` (SDK tự làm mới khi hết hạn); đừng cache chuỗi token lâu dài (`flutter-networking` – interceptor lấy token mỗi request).

## 5. Link provider / nâng cấp tài khoản ẩn danh
```dart
// Người dùng ẩn danh → gắn email để giữ dữ liệu cũ (cùng uid)
final cred = EmailAuthProvider.credential(email: email, password: password);
try {
  await FirebaseAuth.instance.currentUser!.linkWithCredential(cred);
} on FirebaseAuthException catch (e) {
  if (e.code == 'credential-already-in-use' || e.code == 'email-already-in-use') {
    // tài khoản đã tồn tại: hỏi người dùng muốn đăng nhập vào đó (mất dữ liệu ẩn danh?) hay dùng email khác
  }
}
```
- 📖 theo tài liệu: ẩn danh → `linkWithCredential` giữ nguyên `uid` (dữ liệu Firestore gắn uid không phải di chuyển); nếu đăng nhập thẳng vào tài khoản có sẵn thì uid đổi → phải gộp dữ liệu (Cloud Function/server).
- Ẩn danh bị xoá app/dữ liệu là mất tài khoản vĩnh viễn → UI nhắc liên kết email/social sớm.

## 6. App Check (✔ đọc nguồn 0.5.1 + doc default-providers)
- Mục đích: backend Firebase (Firestore, RC, Storage, Functions…) chỉ nhận request từ **app chính hãng**; không thay Security Rules.
- **API đã đổi ở 0.5.0 (BREAKING)** ✔ CHANGELOG: `activate` không còn nhận `webProvider/androidProvider/appleProvider` (kiểu enum `AndroidProvider`, `AppleProvider`), dùng `providerWeb`, `providerAndroid`, `providerApple` với lớp provider. **Trang doc Firebase vẫn hiển thị cú pháp cũ (`androidProvider: AndroidProvider.debug`)** → theo bản package dự án đang cài, đọc CHANGELOG khi nâng.
```dart
await FirebaseAppCheck.instance.activate(            // ✔ biên dịch với firebase_app_check 0.5.1
  providerAndroid: kReleaseMode ? const AndroidPlayIntegrityProvider() : const AndroidDebugProvider(),
  providerApple: kReleaseMode
      ? const AppleAppAttestWithDeviceCheckFallbackProvider()
      : const AppleDebugProvider(),
);
```
| Nền tảng | Provider release | Ghi chú |
|---|---|---|
| Android | Play Integrity (mặc định) ✔ | Cần app có trên Google Play/đã khai báo trong console; một số thiết bị cần "Meets basic device integrity" ✔ doc |
| iOS/macOS | App Attest (iOS ≥ 14) hoặc **App Attest có fallback DeviceCheck** ✔ | Mặc định của plugin là DeviceCheck ✔; App Attest cần iOS 14.0+/macOS 14.0+ ✔ |
| Debug | `AndroidDebugProvider`/`AppleDebugProvider` | In **debug token** ra log lần chạy đầu → đăng ký ở console: App Check → Apps → Manage debug tokens ✔. Giữ token ngoài git (`flutter-security`); CI/emulator dùng token riêng |
- Gọi `activate` **sau `initializeApp`, trước các dịch vụ khác** ✔ doc. Apple: không gọi `FirebaseApp.configure()` trong `AppDelegate` trừ khi đã `setAppCheckProviderFactory`, nếu không `providerApple` bị bỏ qua trên máy thật ✔ dartdoc plugin.
- TTL token 30 phút – 7 ngày (mặc định theo console); ngắn hơn = an toàn hơn nhưng thêm độ trễ + quota ✔ doc.
- **Enforcement** (bật chặn): chỉ sau khi phát hành bản có App Check và theo dõi metrics đủ lâu; bản app cũ không gửi token sẽ bị chặn ✔ doc. Bật theo từng dịch vụ (Firestore, RC…).
- **Emulator Suite không kiểm App Check** 📖 → test tích hợp bằng Emulator không phụ thuộc App Check; trên project thật dùng debug provider cho CI.
- Kiểm thử: không tự động được cho Play Integrity/App Attest thật (cần máy thật, bản cài từ store/TestFlight) → `manual_checks`: build release cài từ track nội bộ → gọi một request Firestore, xem metrics App Check "verified".
- Web (nếu có): `ReCaptchaV3Provider`/`ReCaptchaEnterpriseProvider` ✔ lớp có trong plugin; ngoài phạm vi skill mobile.
