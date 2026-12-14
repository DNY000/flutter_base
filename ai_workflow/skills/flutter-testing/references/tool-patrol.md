# Patrol – test thao tác NATIVE trong app Flutter, và cách dùng chung với Maestro

Nguồn: [patrol.leancode.co/documentation](https://patrol.leancode.co/documentation) (cài đặt, finders, native automation), [pub.dev/packages/patrol](https://pub.dev/packages/patrol), bộ skill chính thức đi kèm gói (`<pub-cache>/hosted/pub.dev/patrol-<phiên bản>/skills/`: `patrol-setup`, `patrol-write-test`, `patrol-test-architecture`, `patrol-migrate-from-maestro`), [Flutter – Testing overview](https://docs.flutter.dev/testing/overview).
✔ = đã chạy thật khi biên soạn (Flutter 3.47.8, `patrol` 4.11.0, `patrol_cli` 4.9.0; emulator Android và iOS Simulator) · 📖 = từ tài liệu, chưa chạy · ◻ = chưa kiểm chứng. Mẫu file: `templates/patrol/` của dev-tools; khung: `dev test init --patrol`.

## 1. Patrol nằm ở tầng nào, kiểm gì?
Quy định phân tầng đầy đủ (6 tầng, cây quyết định, ví dụ): `../SKILL.md` mục "Phân tầng test" và `rule-layers.md`. Tóm tắt phần Patrol:
- **Kiểm:** luồng Flutter **cộng thao tác OS ngay trong test Dart** – hộp thoại quyền (cho phép/từ chối), thông báo (mở, bấm), về Home rồi mở lại app (state còn không), WebView/trình duyệt/app khác, bật-tắt Wi-Fi/dark mode/airplane, chọn ảnh từ thư viện.
- **Không kiểm:** kịch bản Flutter thuần (→ `integration_test`), chi tiết UI từng màn (→ widget), smoke trên app đã cài/backend thật (→ Maestro), logic (→ unit).
- **Khác Maestro:** Patrol chạy TRONG app (biết `Key`/widget/`Text`, nguồn dữ liệu thử, bản build kiểm thử riêng); Maestro chạy NGOÀI app thường đã cài (backend thật, YAML, không sửa native).
- **Cái giá:** `patrol_cli`, sửa native Android/iOS, bản build kiểm thử riêng, Flutter ≥ 3.32 (✔ Android: build đầu ≈ 168 giây, chạy ≈ 40 giây; ✔ iOS Simulator: build ≈ 59 giây, chạy ≈ 35 giây). Vì vậy **opt-in theo dự án**, và chỉ thêm khi đã có nhu cầu native thật.

## 2. Cài trên máy (một lần)
```bash
flutter pub global activate patrol_cli 4.9.0   # cần Dart ≥ 3.8 (Flutter ≥ 3.32; ✔ `patrol_cli-4.9.0/pubspec.yaml`); GHIM bản trên CI; PATH có $HOME/.pub-cache/bin
patrol doctor                               # xanh cho nền tảng định test
```
- ✔ **`patrol` chạy bằng `dart` ĐẦU TIÊN trên PATH**: `dart` cài riêng cũ (Homebrew, Dart 2.x) → lỗi "patrol_cli … doesn't support Dart 2.x". Đặt thư mục `bin` của Flutter/`.fvm/flutter_sdk` lên đầu `PATH` (`dev e2e nightly` tự làm). Skill `flutter-fvm` nếu dự án có.
- ✔ Sau khi nâng Flutter/Dart, lần chạy `patrol` đầu in rất nhiều dòng `FINE`/`SLVR`/"Can't load Kernel binary" và mất ~1 phút để dựng lại bản cài toàn cục – bình thường, chạy lại là gọn. ✔ `patrol doctor` phần Android cần `adb` và `$ANDROID_HOME`.
- ✔ Lần chạy đầu `patrol` tự cài file shell completion vào máy người dùng (in "Completion files installed") – báo cho người dùng, đừng bất ngờ.
- Dùng fvm: tuỳ chọn toàn cục `--flutter-command "fvm flutter"` hoặc biến `PATROL_FLUTTER_COMMAND` 📖.
- Tương thích phiên bản 📖: `patrol_cli` ≥ 4.7.0 ↔ `patrol` ≥ 4.9.0, Flutter ≥ 3.32.0 (bảng ở trang compatibility-table). Dự án ghim Flutter < 3.32 → không dùng Patrol 4.x.

## 3. Cài vào dự án
Thêm package là quyết định của người dùng (hỏi trước):
```bash
fvm flutter pub add patrol --dev
```
**a. `pubspec.yaml`** ✔ (`app_name`, và `android.package_name` = `applicationId`, `ios.bundle_id`; tuỳ chọn `test_directory` mặc định `patrol_test`, `flavor`, `screenshot_on_failure`):
```yaml
patrol:
  app_name: Tên hiển thị
  android:
    package_name: com.example.app
  ios:
    bundle_id: com.example.app
```
**b. Android – `android/app/build.gradle(.kts)`** ✔ (Kotlin DSL; Groovy ◻ mới kiểm bằng test chuỗi). Chạy script có sẵn thay cho sửa tay (idempotent, chỉ thêm dòng; thử trước bằng `--dry-run`; xem `git diff android/`):
```bash
python3 <dev-tools>/templates/patrol/android/patch_gradle.py android
```
Kết quả ✔ giống từng byte bản sửa tay đã chạy Patrol thật trên Android Emulator (Pixel_10, `patrol test` 1/1: nhập liệu + `pressHome` + `openApp`, build ≈ 81 giây, chạy ≈ 40 giây). Nội dung script thêm (nếu muốn sửa tay):
```kotlin
// trong android { defaultConfig { … } }
testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"
testInstrumentationRunnerArguments["clearPackageData"] = "true"
// trong android { … }
testOptions { execution = "ANDROIDX_TEST_ORCHESTRATOR" }
// cuối file
dependencies { androidTestUtil("androidx.test:orchestrator:1.5.1") }
```
và tạo `android/app/src/androidTest/java/<đường dẫn package>/MainActivityTest.java` (mẫu `templates/patrol/android/MainActivityTest.java.template`; **dòng `package` phải = `applicationId`**, nếu không báo "cannot resolve MainActivity"). `dev test init --patrol` tạo file này.
**c. iOS** – xem mục 4. **d. `.gitignore`** ✔: `**/test_bundle.dart`, `.patrol.env` (dart-define, có thể là bí mật).
**e. Test đầu tiên** (tự chứa, mục 5) đặt ở `patrol_test/` (`dev test init --patrol` tạo `patrol_test/example_test.dart.example`: sửa các TODO rồi **đổi tên thành `example_test.dart`**), chạy:
```bash
patrol test --device emulator-5554 --target patrol_test/example_test.dart
```
Khởi động và **chờ emulator boot xong hẳn** trước khi chạy (✔ `getprop sys.boot_completed` = 1). Lặp nhanh khi viết: `patrol develop --target …` (gõ `r` để hot restart test; dữ liệu app/quyền còn từ lần trước 📖).

## 4. iOS (CocoaPods) 
✔ Đã chạy thật trên iOS Simulator (iPhone 17 Pro, iOS 26.5, Xcode 26.5, Flutter 3.47.8, CocoaPods): 2/2 test đạt. Các bước:
1. **Dùng CocoaPods.** Dự án ghim Flutter ≤ 3.38 thường đã có `ios/Podfile`. Flutter 3.47 tạo dự án mới ở chế độ Swift Package Manager (không có Podfile): đặt `flutter: config: enable-swift-package-manager: false` trong `pubspec.yaml`, rồi chạy lệnh build iOS của Flutter với cờ `--config-only` và `--no-codesign` (người dùng chạy) để sinh Podfile và Pods (✔). Patrol ≥ 4.7 có hỗ trợ SPM nhưng cần thiết lập riêng (hướng dẫn iOS của Patrol) ◻ chưa kiểm chứng ở kit.
2. **Thêm target UI test `RunnerUITests`** (thay cho các bước bấm tay trong Xcode: File → New → Target → UI Testing Bundle). Chạy script có sẵn, tạo/ cập nhật project và scheme, **chạy lại nhiều lần vẫn an toàn**:
```bash
ruby <dev-tools>/templates/patrol/ios/add_runner_ui_tests.rb ios      # cần gem xcodeproj (có sẵn cùng CocoaPods)
```
   Script: tạo `ios/RunnerUITests/RunnerUITests.m` (nếu chưa có; mẫu `templates/patrol/ios/RunnerUITests.m.template` hoặc do `dev test init --patrol` tạo), target `bundle.ui-testing` phụ thuộc `Runner`, `TEST_TARGET_NAME=Runner`, `PRODUCT_NAME=$(TARGET_NAME)`, deployment target và xcconfig theo Runner, hai Run Script của Flutter (`xcode_backend build` trước Sources, `embed_and_thin` sau Frameworks), và đưa target vào phần Test của scheme `Runner`. Xem `git diff ios/` trước khi commit.
3. **Podfile** – thêm vào trong khối `target 'Runner'`, rồi `pod install` trong `ios/`:
```ruby
  target 'RunnerUITests' do
    inherit! :complete
  end
```
   Cảnh báo "CocoaPods did not set the base configuration … RunnerUITests" ✔ là bình thường (target dùng chung xcconfig của Flutter như cấu hình mẫu chính thức).
4. `pubspec.yaml`: khối `patrol:` có `ios: bundle_id:` (mục 3a). Chạy trên **Simulator của riêng mình** (không dùng máy ảo người khác đang mở):
```bash
patrol test --device <UDID Simulator> --target patrol_test/example_test.dart      # xcrun simctl list devices available
```
   Lần đầu ≈ 59 giây build + 35 giây chạy (✔).
- ✔ Lỗi gặp khi tự dựng target: `Multiple commands produce '…/-Runner.app/PlugIns/.xctest'` = target thiếu `PRODUCT_NAME` (tên sản phẩm rỗng). Script đã đặt; bản script cũ để lại target thiếu thì chạy lại script là tự sửa.
- 📖 Máy iOS thật cần cấu hình ký + `ideviceinstaller` (`patrol doctor` báo thiếu) – trang "Physical iOS devices" của Patrol. 📖 Flavor iOS: scheme = tên flavor, Build Configuration dạng `<BuildMode>-<flavor>`.
- 📖 iOS giữ dữ liệu app giữa các test (khác Android) → `--clear-permissions` / `--full-isolation` ở mục 5.

## 5. Viết test
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

void main() {
  patrolTest('mô tả hành vi', tags: ['native'], ($) async {      // ✔ patrolTest (4.11.0); `patrol(...)` chỉ có ở nhánh master
    await $.pumpWidgetAndSettle(const MyApp());                  // KHÔNG runApp()/WidgetsFlutterBinding.ensureInitialized()/đổi FlutterError.onError
    await $(#loginButton).tap();                                 // finder theo Key (Symbol) – tap tự chờ widget hiện
    await $(#nameField).enterText('Patrol');
    if (await $.platform.mobile.isPermissionDialogVisible()) {   // hộp thoại quyền: rẽ nhánh duy nhất được khuyến nghị
      await $.platform.mobile.grantPermissionWhenInUse();
    }
    await $.platform.mobile.pressHome();                         // ✔ native
    await $.platform.mobile.openApp();                           // ✔ native
    expect($(#counterText).text, '1');
  });
}
```
- **Khởi tạo app**: `main()` của app thường gọi `ensureInitialized` + `runApp`; tách phần khởi tạo dùng chung (Firebase, DI, env) vào một hàm, test gọi nó rồi `$.pumpWidgetAndSettle(app)` 📖. Không sửa `FlutterError.onError` trong test (công cụ giám sát có thể nuốt lỗi → test treo).
- **Finders** (✔ tên API biên dịch được với `patrol` 4.11.0 – `flutter analyze` 2026-11-12; hành vi chạy: 📖/✔ từng mục): `$('chữ')`, `$(#key)`, `$(Icons.x)`, `$(Widget)`, bọc finder của flutter_test `$(find.bySemanticsIdentifier('id'))` ✔ (KHÔNG cần `ensureSemantics()`: `patrolTest` mặc định `semanticsEnabled: true` – 📖 `common.dart`, hành vi giống `testWidgets` đã chạy ✔ ở host; chỉ khi đặt `semanticsEnabled: false` mới gọi `$.tester.ensureSemantics()` + `dispose` trong thân test), lồng `$(ListView).$('x')`, `.containing()`, `.scrollTo()`, `.waitUntilVisible()`. `tap()` chờ widget hiện (mặc định 10 giây). ✔ Sau thao tác gây gọi mạng (nightly truyền `API_BASE_URL` = API thật) chờ màn đích bằng `await $(…).waitUntilVisible()`, KHÔNG `expect($(…).exists, isTrue)` ngay: `exists` kiểm tức thời nên đỏ khi phản hồi chưa tới (đã gặp khi chạy `dev e2e nightly` trên Android).
- **Native** (`$.platform.mobile`; ✔ mọi tên dưới đây tồn tại trong `patrol` 4.11.0 – `flutter analyze`; hành vi trên máy ảo/máy thật 📖 chưa chạy): `grantPermissionWhenInUse()`, `grantPermissionOnlyThisTime()`, `denyPermission()`, `isPermissionDialogVisible()`, `openNotifications()`, `tapOnNotificationBySelector(...)`, `pressHome()`, `openApp()`, `enableDarkMode()`, `disableWifi()`, `enableAirplaneMode()`, `tap(Selector(text: …))` (WebView/app khác); riêng Android `$.platform.android.pressBack()`, iOS `$.platform.ios.…`. Kiểm từng hàm với đúng phiên bản `patrol` của dự án – API đổi giữa bản chính.
- Tap mở hộp thoại native/WebView/bản đồ/camera (màn không bao giờ "yên"): `tap(settlePolicy: SettlePolicy.noSettle)`, nếu không test treo 📖.
- **Tag** ✔: `patrolTest(..., tags: ['smoke'])` rồi `patrol test --tags smoke` chỉ chạy test gắn tag (thử: 1/2 test); loại trừ `--exclude-tags slow`.
- **Dữ liệu sạch giữa các test**: Android `clearPackageData` xoá dữ liệu app trước mỗi test (✔ cấu hình ở mục 3b); iOS giữ dữ liệu, dùng `--clear-permissions` (đặt lại quyền) hoặc `--full-isolation` (Simulator, thử nghiệm) 📖.
- Cấu trúc test lớn: mỗi file một test, tách `Modules`/`System`/`ApiClients`, `keys.dart` theo feature – xem skill `patrol-test-architecture` đi kèm gói 📖.

## 6. Dùng chung với Maestro (cùng một app, cùng một bộ định danh)
1. **Một nguồn định danh** ✔. Widget quan trọng có cả `Key` (Patrol/widget test) và `Semantics(identifier: 'login_button')` (Maestro – `id:`). Đã thử thật trên cùng một app: Patrol `$(find.bySemanticsIdentifier('increment_button')).tap()` và Maestro `tapOn: id: increment_button` đều bấm đúng nút, nên một số test có thể chỉ dùng id chung. Quy ước đặt tên: `tool-maestro-selectors.md`.
2. **Chia việc**, không trùng: smoke luồng chính trên bản cài thật → Maestro (`.maestro/`, tag `smoke`); luồng Flutter thuần với máy chủ thử → `integration_test/`; thao tác native → Patrol (`patrol_test/`). Đã có flow Maestro cho kịch bản nào thì giữ làm đặc tả, đừng viết lại bằng Patrol trừ khi cần native (di chuyển có chủ đích: skill `patrol-migrate-from-maestro` – từng flow một, flow Maestro giữ nguyên làm đặc tả, bảng ánh xạ lệnh nằm trong gói skill đó).
3. **Hai bản build khác nhau – đừng dùng lẫn** ✔: Maestro cần **app thường** (`dev e2e build`, hoặc build + cài bằng adb/simctl); Patrol tự build **bản kiểm thử** (điểm vào `test_bundle.dart`, màn hình **trắng** khi không có test chạy). Thử thật: sau `patrol test --no-uninstall`, Maestro `tapOn: id` báo "Element not found" vì cây giao diện trống; cài app thường (`flutter build apk --debug` + `adb install -r`) rồi chạy lại thì cùng flow đạt. Và `patrol test` mặc định **gỡ app (kèm APK test) trước và sau khi chạy** ✔ nên Maestro luôn phải cài lại app thường. Thứ tự đúng trên một máy ảo: Maestro (build + cài app thường) → `integration_test/` → Patrol cuối cùng; `dev e2e nightly` xếp như vậy. `--no-uninstall` chỉ để giữ bản kiểm thử cho việc gỡ lỗi tay, **không** để chuyển cho Maestro.
4. **`dev e2e nightly`** (`.devtools.env`): có thư mục `patrol_test/` thì tự chạy `patrol test` trên máy ảo đang dùng, ghi vào báo cáo là case `patrol_test`. Biến: `E2E_NIGHTLY_PATROL` (mặc định true), `E2E_PATROL_DIR` (khớp `test_directory`), `E2E_PATROL_TAGS` (lọc tag, vd. `smoke && !slow`), `E2E_PATROL_UNINSTALL=false` (thêm `--no-uninstall`, chỉ để gỡ lỗi); `E2E_FLAVOR` và `E2E_DART_DEFINES` dùng chung với Maestro/integration_test. Thiếu `patrol_cli` → case `patrol_test` FAIL kèm hướng dẫn cài (✔ chạy hàm này trên emulator thật: PASS, có lọc tag).
5. **Phần máy chạy**: Patrol cần build debug + instrumentation, chậm hơn Maestro (✔ Android: build đầu ≈ 168 giây, chạy ≈ 40 giây) → chạy hằng đêm (`dev e2e nightly`), không để mỗi MR (MR giữ unit/widget + lint). Emulator Android trên CI Linux/KVM ◻ chưa kiểm chứng; macOS (Simulator + emulator) là môi trường đã chạy thật.
6. **Báo cáo/flaky**: kit không đặt retry cho Patrol – test hay chập chờn thì sửa gốc; `dev e2e nightly` chỉ chạy lại flow Maestro, **không** chạy lại test Patrol.

## 7. Gỡ rối
| Triệu chứng | Nguyên nhân / xử lý |
|---|---|
| `patrol` báo không hỗ trợ Dart 2.x ✔ | `dart` cũ đứng đầu PATH → đặt SDK Flutter lên đầu (mục 2) |
| `The function 'patrol' isn't defined` ✔ | bản phát hành dùng `patrolTest`; `patrol(...)` chỉ ở nhánh master |
| Java: không resolve `MainActivity` | `package` trong `MainActivityTest.java` ≠ `applicationId` |
| Cảnh báo "plugins that apply Kotlin Gradle Plugin: patrol" ✔ | cảnh báo của Flutter 3.47 về Built-in Kotlin, không làm hỏng build |
| Test chạy một mình xanh, trong bộ thì đỏ | trạng thái rò giữa test (iOS giữ dữ liệu) → `--full-isolation`/dọn trong setup |
| Treo sau khi tap | màn không yên → `settlePolicy: SettlePolicy.noSettle` |
| Gradle: "Unsupported class file major version" 📖 | JDK không phải 17 (Patrol chính thức chạy trên JDK 17): `javac -version`, đặt Gradle JDK = 17 (FAQ patrol.leancode.co) |
| `patrol test`/`patrol build android` kẹt ở bước build có cờ `--config-only` (thấy bằng `--verbose`) 📖 | nâng `androidx.test:orchestrator` lên `1.6.1` trong `build.gradle` (FAQ patrol.leancode.co); mẫu kit đang ghim 1.5.1 |
| Android không chạy được test dù build xong 📖 | `AndroidManifest.xml` dùng `io.flutter.embedding.android.FlutterActivity` → trong `MainActivityTest.java` đổi `MainActivity.class` thành `io.flutter.embedding.android.FlutterActivity.class` |
| Test báo ít hơn dự kiến, dừng giữa chừng | app/instrumentation khác dùng cùng thiết bị → chỉ một lần chạy một thiết bị |
| Build lâu, kẹt | lần đầu Gradle/Xcode lâu (✔ ≈ 168 giây Android); chạy nền, đừng hủy sớm |
| Flavor iOS: "release/profile builds are only supported for physical devices" 📖 | tên Build Configuration phải dạng `<BuildMode>-<flavor>` (vd. `Debug-dev`), scheme = tên flavor |

## 8. Kiểm tra xong
- [ ] `patrol doctor` xanh; `pubspec.yaml` có khối `patrol:` đúng `package_name`/`bundle_id`; `.gitignore` có `test_bundle.dart`, `.patrol.env`.
- [ ] Một test mẫu tự chứa chạy xanh bằng `patrol test` trên emulator **và** trên Simulator (nếu dự án có iOS) – đã kiểm chứng cả hai trên app mẫu.
- [ ] Test Patrol chỉ chứa thao tác native cần thiết; kịch bản Flutter thuần nằm ở integration_test (không trùng với Maestro), không trùng.
- [ ] Chọn phần tử: `Key`/type nếu dự án không có Maestro; có Maestro (hoặc muốn một nguồn id chung) → `Semantics(identifier)` (`find.bySemanticsIdentifier`, `id:`) và flow Maestro/test Patrol dùng cùng bộ id; thiếu id → lập bảng đề xuất, không tự sửa `lib/`.
- [ ] `dev e2e nightly --no-notify` chạy đủ Maestro → integration_test → Patrol và báo cáo có case `patrol_test`.
