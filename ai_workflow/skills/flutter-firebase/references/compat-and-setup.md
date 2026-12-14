# Tương thích phiên bản, mốc nền tảng & khởi tạo Firebase

Nguồn (tra 2026-11-06): API pub.dev (`pubdev_check.py` + metadata từng phiên bản), mã nguồn các gói trong pub cache và bản tải về của firebase_core 2.32.0 / 3.15.2 / 4.15.2 / 5.1.0
(podspec, `android/local-config.gradle`, `firebase_sdk_version.rb`), CHANGELOG firebase_core/firebase_auth/firebase_app_check, firebase.google.com/docs/flutter/setup,
docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers. Kèm: tạo dự án mẫu Flutter 3.47.8, `pub add` 5 gói Firebase + 3 gói test,
`flutter analyze`, `flutter test`, **`flutter build apk --debug` thành công** (✔).

## 1. Phiên bản hiện hành (✔ pub.dev, 2026-11-06)
| Gói | Bản | Publish | Dart | Flutter tối thiểu (theo pubspec) |
|---|---|---|---|---|
| `firebase_core` | **5.1.0** | 2026-10-23 | ^3.6.0 | 3.27.0 |
| `firebase_auth` | **7.0.1** | 2026-10-23 | ^3.6.0 | 3.16.0 (nhưng phụ thuộc firebase_core 5 → thực tế ≥ 3.27) |
| `cloud_firestore` | **7.1.0** | 2026-10-23 | ^3.6.0 | 3.27.0 |
| `firebase_remote_config` | **7.0.1** | 2026-10-23 | ^3.6.0 | 3.27.0 |
| `firebase_app_check` | **0.5.1** | 2026-10-23 | ^3.6.0 | 3.27.0 |
| `flutterfire_cli` (công cụ dòng lệnh) | 1.4.1 | 2026-08-03 | ^3.6.0 | – (publisher invertase.io, 120/160 điểm) |
Cả 5 gói Firebase: publisher `firebase.google.com`, 150–160/160 điểm, không cờ cảnh báo. Các gói cùng họ phải cùng "thế hệ" (firebase_core 5 ↔ auth 7 ↔ firestore 7 ↔ remote_config 7 ↔ app_check 0.5): **nâng đồng loạt, một MR**, không trộn.
Cũng ✔: nâng major lần này (core 5.0.0 / auth 7.0.0 / app_check 0.5.0) là **BREAKING** vì Firebase iOS SDK 13.0.0, Android BoM 35, **minSdk 24**, macOS 11 (Swift packages) – CHANGELOG.

## 2. Họ phiên bản cho dự án cũ (✔ metadata pub.dev; ghép theo thế hệ firebase_core)
| Thế hệ core | firebase_core | firebase_auth | cloud_firestore | firebase_remote_config | firebase_app_check | Dart | Flutter tối thiểu |
|---|---|---|---|---|---|---|---|
| 5 (nay) | 5.1.0 | 7.0.1 | 7.1.0 | 7.0.1 | 0.5.1 | ^3.6 | 3.27 |
| 4 | 4.15.2 | 6.7.1 | 6.10.2 | 6.7.1 | 0.4.9 | ^3.6 | 3.27 |
| 3 | 3.15.2 | 5.7.0 | 5.6.12 | 5.5.0 | 0.3.2 | ≥3.2 <4 | 3.3 (auth 3.16) |
| 2 | 2.32.0 | 4.20.0 | 4.17.5 | 4.4.7 | 0.2.2 | ≥2.18 <4 (auth 4.20: ≥3.2) | 3.3 |
- Cột là **bản mới nhất của từng thế hệ** (cuối dòng); bản đầu dòng đòi SDK thấp hơn một chút. **Dự án Dart 2.x** (≥ 2.18): chỉ thế hệ core 2 (firebase_core 2.x, cloud_firestore 4.x, remote_config 4.x, app_check 0.2.x; firebase_auth thì chọn bản 4.x còn hỗ trợ Dart 2 – để pub tự chọn). Đừng nâng Flutter chỉ vì Firebase: dùng `pub add` để pub chọn bản tương thích, rồi **đọc `pubspec.lock`** (`flutter-widget-packages/references/flutter-compat.md`).
- Bản đầu dòng của thế hệ 4 (`firebase_core 4.0.0`, 2025-07-28) cho phép Dart ≥3.2/Flutter 3.3; các bản 4.x sau nâng lên ^3.6/3.27 → nếu Flutter dự án < 3.27, pub sẽ chọn bản 4.x cũ nhất phù hợp hoặc thế hệ 3.

## 3. Mốc nền tảng theo thế hệ (✔ đọc podspec/gradle của từng bản)
| firebase_core | Firebase Android BoM | **minSdk** plugin đòi | Java (plugin) | Firebase iOS SDK | **iOS deployment target** |
|---|---|---|---|---|---|
| 5.1.0 | 35.1.0 | **24** | 17 | CocoaPods 12.19.3 · SwiftPM 13.1.1 | **15.0** |
| 4.15.2 | 34.19.0 | 23 | 17 | 12.19.3 | 15.0 |
| 3.15.2 | 33.16.0 | 21 | 17 | 11.15.0 | 13.0 |
| 2.32.0 | 32.8.0 | 19 | 1.8 | 10.25.0 | 11.0 |
- Doc cài đặt Firebase (2026-11) ✔: ứng dụng nhắm **iOS 15**, macOS 11, Android **API 24 (Nougat) trở lên**; doc không nêu phiên bản Flutter/Dart/Xcode tối thiểu.
- minSdk app thấp hơn mức plugin đòi → build lỗi (manifest merger, "minSdkVersion X cannot be smaller than version 24 declared in library") 📖 chưa tái hiện; sửa: nâng `minSdk` của app (và cân nhắc ảnh hưởng thị phần thiết bị ở Play Console) hoặc **ở lại thế hệ cũ** – quyết định của người dùng/PM (`flutter-upgrade`). Flutter 3.47 mặc định `minSdkVersion = 24` ✔ (đọc `FlutterExtension.kt`).
- iOS: nâng `platform :ios, '15.0'` trong `ios/Podfile` **và** `IPHONEOS_DEPLOYMENT_TARGET` trong Xcode project (các build configuration) khi lên core ≥ 4. Cả ba nơi (Podfile, Runner project, Flutter `AppFrameworkInfo.plist` MinimumOSVersion) nên khớp ◻.
- **Gradle/AGP/Kotlin**: plugin Firebase không còn ghim AGP/KGP riêng (CHANGELOG core 4.14/app_check 0.4.7: "remove plugin-local AGP and KGP pins", KGP 2.3.0, Java 17). App phải theo yêu cầu của Flutter hiện dùng. Mẫu Flutter 3.47.8 mới tạo ✔ chạy tốt với **AGP 9.1.0, Gradle 9.3.1, Kotlin 2.4.0, Java 17** + 5 gói Firebase ở bản hiện hành.
- ⚠ Cảnh báo thật khi build (✔): "Your app uses the following plugins that apply Kotlin Gradle Plugin (KGP): firebase_app_check, firebase_auth, firebase_core, firebase_remote_config – Future versions of Flutter will fail to build if your app uses plugins that apply KGP." → theo dõi CHANGELOG plugin khi nâng Flutter (`flutter-upgrade`); không tự sửa plugin.
- Plugin `com.google.gms.google-services` (Android) do `flutterfire configure` thêm vào Gradle 📖 (doc setup: thêm Gradle plugin cho Crashlytics/Performance); kiểm tra file Gradle sau khi chạy, đừng sửa tay trùng.

## 4. iOS: CocoaPods → Swift Package Manager (✔)
- Flutter **3.44 bật SwiftPM mặc định** cho iOS/macOS; CocoaPods chuyển sang chế độ duy trì và **registry CocoaPods chuyển read-only ngày 2026-12-02** (docs.flutter.dev). Plugin còn dùng CocoaPods nếu chưa hỗ trợ SwiftPM.
- Firebase plugin (đọc mã nguồn): CocoaPods bị **ghim ở Firebase iOS SDK 12.19.3** ("New releases stop publishing in October 2026"), còn SwiftPM dùng **13.1.1**. Hệ quả: dự án vẫn ở CocoaPods sẽ không nhận SDK iOS mới → chuyển SwiftPM khi nâng lên Flutter ≥ 3.44.
- Dự án Flutter < 3.44: bật thủ công (xem docs.flutter.dev); mọi plugin khác trong dự án cũng phải hỗ trợ SwiftPM, nếu không Flutter vẫn dùng CocoaPods cho phần đó.
```bash
flutter config --enable-swift-package-manager      # chỉ khi Flutter < 3.44 và đã kiểm các plugin; người dùng chạy
cd ios && pod deintegrate                          # chỉ khi muốn bỏ hẳn CocoaPods (docs.flutter.dev), sau khi mọi plugin hỗ trợ SwiftPM
```

## 5. Thiết lập (người dùng chạy các lệnh cần đăng nhập)
```bash
firebase login                                      # người dùng chạy – cần trình duyệt
dart pub global activate flutterfire_cli            # cài CLI (chỉ khi dự án chưa có)
flutterfire configure --project=abc-dev --out=lib/firebase_options_dev.dart \
  --ios-bundle-id=com.example.abc.dev --android-package-name=com.example.abc.dev
flutter pub add firebase_core firebase_remote_config cloud_firestore firebase_auth firebase_app_check
```
- `flutterfire configure` tạo app trên Firebase, sinh `lib/firebase_options*.dart` (định danh **không bí mật** ✔ doc setup), cập nhật cấu hình native. Chạy lại khi thêm nền tảng hoặc sản phẩm Firebase mới. Cờ theo flavor khác nhau giữa các bản CLI → xem `flutterfire configure --help` (`flutter-flavors` mục 5).
- Thêm package Firebase = hỏi người dùng; AI không chạy `flutterfire configure`/`firebase login` (cần quyền) → BLOCKED `access` trong dev auto.
- Hạn chế API key trong Google Cloud Console theo app (package name + SHA-1 / bundle id) ◻.

## 6. `main()` – thứ tự và theo flavor (✔ biên dịch với 5 gói bản hiện hành)
```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();                        // 1
  await Firebase.initializeApp(options: optionsForFlavor());        // 2 – đúng project theo flavor
  await FirebaseAppCheck.instance.activate(                         // 3 – ngay sau initializeApp, trước dịch vụ khác
    providerAndroid: kReleaseMode ? const AndroidPlayIntegrityProvider() : const AndroidDebugProvider(),
    providerApple: kReleaseMode ? const AppleAppAttestWithDeviceCheckFallbackProvider() : const AppleDebugProvider(),
  );
  // 4 – emulator (chỉ dev/test) HOẶC settings Firestore, trước khi chạm dịch vụ
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: 100 * 1024 * 1024);
  final config = FirebaseAppConfigSource(FirebaseRemoteConfig.instance, debug: kDebugMode);
  await config.init();                                              // 5 – defaults + settings
  unawaited(config.refresh());                                      // fetch nền, không chặn khởi động
  // 6 – handler Crashlytics: skill flutter-crash-analytics
  runApp(const App());                                              // 7
}
```
```dart
import 'package:flutter/services.dart' show appFlavor;                // ✔ biên dịch
FirebaseOptions optionsForFlavor() => switch (appFlavor) {           // Dart 3; Dart 2: dùng if/else
      'prod' => prodOptions.DefaultFirebaseOptions.currentPlatform,   // import 'firebase_options_prod.dart' as prodOptions;
      'dev' || null => devOptions.DefaultFirebaseOptions.currentPlatform,
      final other => throw StateError('Flavor không hỗ trợ: $other'),
    };
```
- Nếu dự án dùng entrypoint theo flavor (`main_dev.dart`…) thì giữ cách đó (`flutter-flavors`: theo cách dự án đang làm).
- Muốn phát hiện nhầm project: ở debug `debugPrint(Firebase.app().options.projectId)`; so với flavor.
- Nhiều `Firebase.initializeApp` (app phụ) → `Firebase.initializeApp(name: …, options: …)` + `FirebaseFirestore.instanceFor(app: …)`; hiếm, hỏi trước.

## 7. Lỗi khởi tạo thường gặp
| Thông báo / hiện tượng | Nguyên nhân & cách xử lý |
|---|---|
| `[core/no-app] No Firebase App '[DEFAULT]' has been created - call Firebase.initializeApp()` ✔ (tái hiện thật) | Chạm `FirebaseX.instance` trước `initializeApp` (provider khởi tạo sớm, `static final` toàn cục, plugin gọi sớm); isolate nền không `initializeApp` lại; **test** gọi code Firebase mà chưa khởi tạo Firebase/trỏ Emulator |
| `[core/duplicate-app]` | `initializeApp` gọi hai lần (hot restart + native auto-init) – dùng `Firebase.apps.isEmpty` để bảo vệ 📖 |
| `PlatformException(channel-error)` / `MissingPluginException` khi gọi Firebase | Thiếu build lại sau khi thêm plugin (hot reload không đủ); thiếu `google-services.json`/`GoogleService-Info.plist` đúng flavor |
| App crash lúc khởi động iOS sau khi nâng | iOS deployment target thấp hơn 15; Podfile/Xcode chưa đồng bộ |
| Android: minSdk lỗi manifest merger | Plugin đòi minSdk 24 (core 5) – xem §3 |
| RC trả giá trị rỗng/0, Firestore `permission-denied` ngay khi mở app | Sai project (flavor), hoặc App Check enforcement bật nhưng debug token chưa đăng ký |
| Dự án chạy tốt dev nhưng prod sai dữ liệu | `firebase_options` hoặc file native của flavor prod trỏ project dev |

## 8. Checklist khi thêm/nâng Firebase
- [ ] Các gói Firebase cùng thế hệ, nâng một MR; đã đọc CHANGELOG (breaking: provider App Check, SDK iOS 13/minSdk 24)
- [ ] minSdk/iOS target/Java khớp bảng §3; build Android + iOS (simulator) xanh; xem cảnh báo KGP
- [ ] `firebase-tools` (Emulator) chạy được với JDK ≥ 21 – test dùng Emulator, không dùng gói fake
- [ ] Thứ tự `main()` đúng; options theo flavor; `Firebase.app().options.projectId` kiểm ở debug
- [ ] Người dùng đã tự chạy `firebase login`/`flutterfire configure`; không commit khoá/secret ngoài file options + google-services (public) theo quy ước dự án
