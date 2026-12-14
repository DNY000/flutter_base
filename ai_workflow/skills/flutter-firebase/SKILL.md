---
name: flutter-firebase
description: Firebase làm backend cho app Flutter – khởi tạo đúng thứ tự (flutterfire configure, flavor, App Check), Remote Config (force update, feature flag), Firestore (model, index, phân trang, listener, Security Rules), Auth cơ bản; bọc sau repository, test bằng Emulator. Dùng khi đụng firebase_remote_config/cloud_firestore/firebase_auth/firebase_app_check. Crashlytics → flutter-crash-analytics; social login → flutter-social-login (nếu dự án có).
---

# Flutter + Firebase (backend)

Nguồn (tra 2026-11-06): firebase.google.com/docs (flutter/setup, remote-config, firestore, rules unit-tests, emulator-suite, app-check) · pub.dev (firebase_core, firebase_auth, cloud_firestore, firebase_remote_config, firebase_app_check,
Emulator Suite) + mã nguồn gói trong pub cache · docs.flutter.dev (swift-package-manager). Danh sách đầy đủ: [references/core-rules.md](references/core-rules.md) §7.
Ký hiệu: ✔ đã kiểm chứng (chạy thật hoặc đọc nguồn chính thức) · 📖 theo tài liệu, chưa chạy · ◻ kinh nghiệm/chưa kiểm chứng.
**Quy tắc số 1: theo cách dự án ĐANG làm** (đã có `firebase_options*.dart`, wrapper, repository nào thì dùng tiếp); thêm package Firebase mới = hỏi người dùng trước.
Phiên bản, mốc iOS/Android, bảng package ↔ Flutter/Dart: [references/compat-and-setup.md](references/compat-and-setup.md) (dự án Dart 2.x/Flutter cũ đọc trước).

## Nhận diện trước
```bash
grep -nE "^\s+(firebase_[a-z_]+|cloud_firestore|flutterfire_ui):" pubspec.yaml
ls lib/firebase_options*.dart android/app/google-services.json ios/Runner/GoogleService-Info.plist ios/config 2>/dev/null
grep -rnE "Firebase\.initializeApp|useFirestoreEmulator|useAuthEmulator|FirebaseAppCheck" lib | head
grep -rlE "FirebaseFirestore\.instance|FirebaseAuth\.instance|FirebaseRemoteConfig\.instance" lib
```
Dòng cuối: file nào gọi Firebase trực tiếp (nên chỉ còn lớp data/repository, không phải widget/state).

## Quy tắc kết nối với kiến trúc (xem `flutter-architecture`)
- **Firebase chỉ nằm ở lớp data**: `FirebaseFirestore`/`FirebaseAuth`/`FirebaseRemoteConfig` được **inject qua constructor** vào repository; UI/state chỉ biết interface (`ItemRepository`, `AuthRepository`, `AppConfigSource`). Không gọi `*.instance` trong widget, `build()`, Cubit/Notifier.
- **Không để kiểu Firebase lọt ra ngoài**: `DocumentSnapshot`, `Timestamp`, `User`, `FirebaseException` được map sang model/lỗi của app ngay trong repository (trừ cursor phân trang – bọc trong `ItemPage`). Test không cần Firebase; đổi backend không sửa UI.
- **Một nguồn cấu hình**: tên collection, key Remote Config là hằng số trong 1 file; không rải chuỗi `'users'` khắp nơi.
- Ví dụ chạy được (analyze + test xanh với firebase_core 5.1.0 / cloud_firestore 7.1.0 / firebase_auth 7.0.1 / firebase_remote_config 7.0.1, Flutter 3.47.8, 2026-11-06): remote-config.md, firestore.md, auth-and-app-check.md.

## Quy tắc cốt lõi (rút gọn – nguyên văn ở [references/core-rules.md](references/core-rules.md))
- **Khởi tạo, thứ tự bắt buộc**: `ensureInitialized` → `await Firebase.initializeApp` → **App Check `activate`** → emulator/settings → Remote Config defaults → (Crashlytics nếu dự án có) → `runApp`. Mỗi flavor một project/options.
- **Remote Config**: luôn `setDefaults`; `minimumFetchInterval` mặc định 12 giờ (✔), `Duration.zero` chỉ ở debug; `fetchAndActivate` bọc try/catch + timeout; force update so **build number**; không để secret trong RC.
- **Firestore**: mô hình theo cách đọc, `withConverter<T>`, composite index commit vào `firestore.indexes.json`, phân trang `startAfterDocument` + `limit`, **mọi listener phải huỷ**, **Security Rules là lớp bảo mật duy nhất thật sự** (test bằng Emulator).
- **Auth**: guard nghe `authStateChanges()`; token mới → `idTokenChanges()`; map `FirebaseAuthException.code` → lỗi app; `requires-recent-login` → `reauthenticateWithCredential`; đăng xuất dọn cache.
- **App Check**: `activate` ngay sau `initializeApp`, debug dùng debug provider; bật enforcement chỉ sau khi xem metrics.

## Triệu chứng → nguyên nhân → đọc
| Triệu chứng | Nguyên nhân thường gặp | Đọc |
|---|---|---|
| `[core/no-app] No Firebase App '[DEFAULT]' has been created` | Chạm `*.instance` trước init, hoặc trong test chưa khởi tạo Firebase/Emulator, hoặc isolate nền không init lại | core-rules §1, compat-and-setup §7 |
| `The query requires an index` | Query composite chưa có index → thêm vào `firestore.indexes.json` và commit | firestore.md |
| `PERMISSION_DENIED` / "Missing or insufficient permissions" | Security Rules; kiểm bằng Emulator | firestore.md, testing-and-emulator §6 |
| Fetch Remote Config không ra giá trị mới / `throttled` | Interval quá ngắn ở release, fetch mỗi lần mở màn | remote-config.md, core-rules §2 |
| Listener Firestore tốn tiền / không dừng khi rời màn | Không `cancel`, đặt listener trong `build()` | core-rules §3 |
| `invalid-credential`, `requires-recent-login`, `credential-already-in-use`; user bị đăng xuất bất ngờ | Mã lỗi Auth, reauth, link provider | auth-and-app-check.md |
| App Check chặn request khi debug | Chưa đăng ký debug token / bật enforcement quá sớm | auth-and-app-check.md |
| Nâng `firebase_*` major | minSdk 24, iOS 15, Java 17 (điểm hay nhầm) | compat-and-setup.md |

## Việc → đọc file nào (thư mục `references/`)
| Việc | Đọc |
|---|---|
| Phiên bản, mốc nền tảng, thiết lập, `main()` theo flavor, lỗi khởi tạo | [compat-and-setup.md](references/compat-and-setup.md) |
| Remote Config: default, force update, feature flag, realtime | [remote-config.md](references/remote-config.md) |
| Firestore: model, query, index, phân trang, listener, offline, rules | [firestore.md](references/firestore.md) |
| Storage (upload, rules, xoá khi xoá tài khoản), Cloud Functions callable (region, lỗi), Realtime Database (presence, index) | [storage-functions-rtdb.md](references/storage-functions-rtdb.md) |
| Auth cơ bản, mã lỗi, link provider, App Check | [auth-and-app-check.md](references/auth-and-app-check.md) |
| Test: Emulator, Security Rules, bảng tầng test | [testing-and-emulator.md](references/testing-and-emulator.md) |
| Quy tắc từng phần (nguyên văn), lỗi kinh điển, dev auto, nguồn | [core-rules.md](references/core-rules.md) |

## Test và dev auto (tóm tắt)
- Unit: model ↔ document, query, listener, map lỗi (repository thật + Emulator); widget: UI + state + repository thật, nguồn dữ liệu là Emulator.
- Integration cần hành vi thật → Emulator (project `demo-…`); **Security Rules** → bộ test riêng (`@firebase/rules-unit-testing`), không thay bằng bản giả. Không tự động được: giá trị RC thật, App Check thật, index thật → `manual_checks`.
- dev auto: làm field/collection/flag + repository + test (Emulator); BLOCKED `access`/`requirements` khi cần tạo project, `flutterfire configure`, bật enforcement, publish template RC, deploy rules/indexes, thêm package Firebase mới.

## Kiểm tra xong
- [ ] Firebase chỉ trong lớp data; UI/state dùng interface; không còn `*.instance` trong widget/state
- [ ] Thứ tự khởi tạo đúng; mỗi flavor đúng project; test không phụ thuộc `initializeApp`
- [ ] Remote Config: có default, try/catch fetch, interval hợp lý, listener realtime được huỷ; force update so build number
- [ ] Firestore: converter, index đã commit, listener huỷ, phân trang, không đọc thừa; rules + test rules (Emulator) cho thay đổi quyền
- [ ] Auth: map mã lỗi, xử lý requires-recent-login, đăng xuất dọn cache; không thêm persistence/lưu token thủ công
- [ ] App Check: debug provider cho debug, enforcement chỉ bật sau khi theo dõi metrics
- [ ] Unit/widget với code thật + Emulator; integration nếu có luồng đa màn; điều không tự động được đã ghi `manual_checks`
- [ ] `flutter analyze` + `flutter test` xanh; build Android/iOS sau khi đổi package Firebase (minSdk/iOS target – compat-and-setup)

Liên kết (nếu dự án có skill tương ứng): `flutter-flavors` (project theo môi trường), `flutter-crash-analytics` (Crashlytics/Analytics),
`flutter-push-deeplink` (FCM), `flutter-social-login` (Google/Apple/Facebook), `flutter-offline-storage` (dọn cache khi đăng xuất).
