# Quy tắc cốt lõi từng phần: khởi tạo, Remote Config, Firestore, Auth/App Check, lỗi kinh điển, dev auto

Tách từ SKILL.md (nguyên văn các mục 3, 4, 5, 6, 8, 9). Mã chạy được từng phần ở `remote-config.md`, `firestore.md`, `auth-and-app-check.md`; khởi tạo chi tiết + flavor ở `compat-and-setup.md`.
Ký hiệu: ✔ đã kiểm chứng (chạy thật hoặc đọc nguồn chính thức) · 📖 theo tài liệu, chưa chạy · ◻ kinh nghiệm/chưa kiểm chứng.

## 1. Khởi tạo – thứ tự bắt buộc (chi tiết + flavor: `compat-and-setup.md`)
1. `WidgetsFlutterBinding.ensureInitialized()` → 2. `await Firebase.initializeApp(options: …)` → 3. **App Check `activate`** → 4. emulator/`settings`
(trước khi chạm dịch vụ) → 5. Remote Config defaults/settings → 6. (Crashlytics handler – `flutter-crash-analytics`) → 7. `runApp`.
- Lỗi `[core/no-app] No Firebase App '[DEFAULT]' has been created - call Firebase.initializeApp()` ✔ (tái hiện thật): chạm `*.instance` trước khi init, hoặc **trong test**
  mà chưa khởi tạo Firebase/trỏ Emulator (xem testing-and-emulator.md). Cũng gặp khi isolate nền (workmanager, FCM background) không gọi `initializeApp` lại.
- Mỗi flavor một project/options (`flutter-flavors`); kiểm tra đúng project bằng cách log `Firebase.app().options.projectId` ở debug.
- `firebase_options.dart` không phải secret (✔ doc setup) nhưng **API key vẫn phải hạn chế theo app** trong Google Cloud Console; bảo mật thật nằm ở Security Rules + App Check.

## 2. Remote Config – trọng tâm (đầy đủ: `remote-config.md`)
- **Luôn `setDefaults`**: app phải chạy đúng khi chưa fetch/mất mạng. Default của "ép cập nhật" = không ép (0).
- `minimumFetchInterval` mặc định **12 giờ** ✔ (đọc nguồn plugin: 43200 s); đặt `Duration.zero` chỉ ở debug – release đặt ngắn hàng loạt sẽ bị **throttled** (`lastFetchStatus == throttle`).
- `fetchAndActivate()` bọc try/catch `FirebaseException` (network-error, throttled…) – **không để lỗi fetch làm app không mở được**; có timeout (`fetchTimeout`) ngắn.
- Realtime `onConfigUpdated` ✔ (plugin ≥ 4.0): lắng nghe + `activate()`; bỏ qua minimumFetchInterval; **chỉ cho giá trị không làm UI nhảy bất ngờ** (flag, banner, force update), không đổi layout giữa chừng.
- Force update: so **build number** (không so chuỗi version), 2 mức `min_supported_build` (chặn) / `recommended_build` (nhắc); luôn có mặc định "không chặn" và quy trình rollback trong console.
- Không để secret/dữ liệu nhạy cảm trong Remote Config (người dùng đọc được mọi giá trị ✔ doc).

## 3. Firestore (đầy đủ: `firestore.md`)
- Mô hình theo **cách đọc** (query định hình schema), ít join; `withConverter<T>` cho mọi collection; không dùng `Map<String, dynamic>` ngoài repository.
- Query phức tạp cần **composite index**; lỗi `The query requires an index` kèm link tạo index → thêm vào `firestore.indexes.json` và commit (không chỉ bấm tạo trong console).
- Phân trang bằng `startAfterDocument` + `limit`; không dùng `offset` (không có), không tải cả collection.
- **Mọi `snapshots().listen` phải huỷ** (`StreamSubscription.cancel` / dùng StreamBuilder / provider autoDispose) – listener rò rỉ = đọc tính tiền liên tục + setState sau dispose.
- Chi phí: mỗi doc trả về = 1 read; query rỗng tối thiểu 1 read; listener tính read mỗi doc thay đổi ✔ (doc pricing). Free quota 50.000 read/ngày; thiết kế để màn hình không đọc lại thừa.
- **Security Rules là lớp bảo mật duy nhất thật sự**; viết + test bằng Emulator (§Test). `allow read, write: if true` / rule hết hạn theo ngày = lỗi chặn release.

## 4. Auth cơ bản & App Check (đầy đủ: `auth-and-app-check.md`)
- Router/guard nghe **`authStateChanges()`** (đăng nhập/đăng xuất); cần token mới để gọi API riêng → `idTokenChanges()`; cần phản ứng đổi hồ sơ/link provider → `userChanges()` ✔.
- Trên mobile, phiên đăng nhập **tự được lưu**; `setPersistence` chỉ web ✔. Đăng xuất phải xoá luôn cache người dùng cũ (`flutter-offline-storage`), kể cả Firestore persistence (`clearPersistence` chỉ gọi được khi instance chưa chạy).
- Map `FirebaseAuthException.code` → lỗi của app trong repository; code mới `invalid-credential` thay `user-not-found`/`wrong-password` (bật email enumeration protection) ✔ đọc nguồn plugin.
- Hành động nhạy cảm (đổi mật khẩu, xoá tài khoản) → `requires-recent-login` → `reauthenticateWithCredential`.
- Đăng nhập Google/Apple/Facebook → skill `flutter-social-login` (không lặp ở đây).
- App Check: `activate` ngay sau `initializeApp`; debug build dùng **debug provider** + đăng ký token trong console; chỉ bật **enforcement** sau khi xem metrics. Dự án đang chạy mà bật enforcement bừa → người dùng bản cũ bị chặn.

## 5. Lỗi kinh điển
- Gọi `*.instance` trong widget/test → không test được, `[core/no-app]`.
- Fetch Remote Config mỗi lần mở màn hình + `minimumFetchInterval: 0` ở release → throttled, giá trị không bao giờ mới.
- Quên `setDefaults` → `getInt` trả 0, `getBool` false, `getString` rỗng; flag mặc định sai nghĩa.
- Listener Firestore không cancel; đặt listener trong `build()` → mỗi rebuild mở listener mới.
- Đọc cả collection để đếm → dùng `count()`; lọc phía client sau khi tải hết.
- `serverTimestamp()` chưa về → `Timestamp?` null ở snapshot local; converter không chịu null → crash.
- Chỉ test repository mà không test Security Rules bằng Emulator rồi tin rules đúng; rule `request.auth != null` cho phép MỌI user đọc dữ liệu của nhau.
- Bật App Check enforcement khi chưa đăng ký debug token / chưa phát hành bản có App Check.
- Xem **"Điểm hay nhầm"** về nâng major (firebase_* 5→7 đòi minSdk 24, iOS 15, Java 17) ở compat-and-setup.

## 6. Trong dev auto (không có người)
Làm: thêm field/collection/flag theo AC, repository + test (unit/widget, Emulator), cập nhật `firestore.indexes.json`/`firestore.rules` kèm test rules nếu repo có sẵn.
BLOCKED `access`/`requirements`: tạo project Firebase, `flutterfire configure` (cần đăng nhập), bật enforcement App Check, publish template Remote Config, deploy rules/indexes, thêm package Firebase mới, đổi chính sách rule rộng hơn.
Ghi `manual_checks`: giá trị RC thật, App Check thật, index thật.

## 7. Nguồn đã tra
Nguồn (tra 2026-11-06): firebase.google.com/docs/flutter/setup · /docs/remote-config/flutter/get-started · /docs/remote-config/loading ·
/docs/firestore/pricing, /manage-data/enable-offline, /query-data/queries · /docs/rules/unit-tests · /docs/emulator-suite/connect_firestore ·
/docs/app-check/flutter/default-providers · pub.dev (firebase_core, firebase_auth, cloud_firestore, firebase_remote_config, firebase_app_check,
Emulator Suite) + mã nguồn gói trong pub cache · docs.flutter.dev/packages-and-plugins/swift-package-manager.

## Kiểm tra xong
- [ ] Thứ tự khởi tạo đúng; Remote Config có default + try/catch fetch; Firestore có converter/index/listener huỷ; Auth map mã lỗi; App Check enforcement chỉ bật sau metrics
- [ ] Không còn mục nào ở "Lỗi kinh điển" trong diff đang làm
