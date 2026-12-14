---
name: flutter-flavors
description: Môi trường dev/staging/prod cho Flutter – `--flavor` (Android productFlavors, iOS scheme) kết hợp `--dart-define-from-file`, Firebase riêng từng flavor (flutterfire configure), applicationId/bundle id có hậu tố, tên/icon theo flavor, chỗ đặt secret; nhận diện cách dự án đang làm trước. Dùng khi thêm/sửa flavor, đổi base URL theo môi trường, cài song song app dev/prod, lỗi "flavor not found", hỏi "chạy app staging thế nào".
---

# Flutter flavors & môi trường

Nguồn: docs.flutter.dev/deployment/flavors (Android), /deployment/flavors-ios, firebase.google.com/docs/flutter/setup
(flutterfire CLI), pub.dev `flutter_launcher_icons`.
**Quy tắc số 1: theo cơ chế môi trường dự án ĐANG dùng** – không thêm cơ chế thứ hai (vd. đã dùng `main_dev.dart` thì không
thêm `envied`; đã dùng `--dart-define-from-file` thì không thêm `flutter_dotenv`).

## 1. Nhận diện trước
```bash
ls lib/main*.dart config/ env/ .env* 2>/dev/null          # entrypoint theo flavor, file cấu hình
grep -nE "productFlavors|flavorDimensions|applicationIdSuffix|resValue" android/app/build.gradle*
ls ios/Runner.xcodeproj/xcshareddata/xcschemes/ 2>/dev/null
grep -rnE "String.fromEnvironment|appFlavor|flutter_dotenv|envied|flutter_config" lib | head
ls lib/firebase_options*.dart android/app/src/*/google-services.json ios/config 2>/dev/null
grep -nE "E2E_FLAVOR|RELEASE_FLAVOR|RELEASE_TARGET" .devtools.env.example 2>/dev/null
```
Ghi kết quả (tên flavor, entrypoint, nơi cấu hình) vào CLAUDE.md §Lệnh nếu còn thiếu. Lệnh chạy app/test của dự án phải nói rõ flavor.

## 2. Hai trục độc lập – đừng trộn
| Trục | Cơ chế | Quyết định |
|---|---|---|
| **Native** (bundle id, tên app, icon, file Firebase native, quyền) | `--flavor <tên>` → Android `productFlavors`, iOS scheme `<tên>` + build configuration `Debug-<tên>`/`Release-<tên>` | Cài song song dev/prod, mỗi môi trường một app trên store/Firebase |
| **Dart** (base URL, cờ tính năng, key public) | `--dart-define-from-file=config/<tên>.json` (hoặc entrypoint `-t lib/main_<tên>.dart`) | Giá trị đọc được trong Dart lúc compile |
Lệnh đầy đủ thường gồm cả hai: `--flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.json` (theo dự án).
Hằng `appFlavor` (`package:flutter/services.dart`) trả tên flavor đang build – dùng khi dự án không tách entrypoint.

## 3. Đọc cấu hình trong Dart
```dart
// ✅ Một chỗ duy nhất, kiểu rõ ràng, fail sớm khi thiếu
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const enableLogs = bool.fromEnvironment('ENABLE_LOGS');

  static void assertValid() {
    if (apiBaseUrl.isEmpty) throw StateError('Thiếu API_BASE_URL – chạy với --dart-define-from-file');
  }
}
```
```dart
// ❌ fromEnvironment không const → luôn trả rỗng; ❌ rải khắp code; ❌ if (flavor == 'prod') ở nhiều widget
final url = String.fromEnvironment('API_BASE_URL');
```
- `String/bool/int.fromEnvironment` phải gọi trong ngữ cảnh `const` mới nhận giá trị.
- Logic theo môi trường đi qua `AppConfig`/DI (inject `AppConfig` vào service) – test thay được.

## 4. Secret – để đâu
- Mọi thứ trong `--dart-define`/asset/binary **coi như công khai** (skill `flutter-security` MUST 1). Secret thật (client secret,
  private key) → backend, không vào app.
- File `config/<flavor>.json` chỉ chứa giá trị public (URL, Firebase apiKey, id). Có giá trị riêng mỗi máy/CI → commit
  `config/<flavor>.example.json`, file thật trong `.gitignore`, CI tạo file từ biến masked.
- Claude không đọc/sửa `.env*`, `.devtools.env` (settings deny) – cần giá trị mới → nhờ người dùng thêm, ghi tên biến vào `.example`.

## 5. Firebase theo flavor
Mỗi môi trường một Firebase project (hoặc ít nhất một app riêng). Người dùng chạy (cần đăng nhập Firebase):
```bash
flutterfire configure --project=abc-dev --out=lib/firebase_options_dev.dart \
  --ios-bundle-id=com.example.abc.dev --android-package-name=com.example.abc.dev
flutterfire configure --project=abc-prod --out=lib/firebase_options_prod.dart \
  --ios-bundle-id=com.example.abc --android-package-name=com.example.abc
```
Tuỳ chọn ghi file native theo build configuration iOS / thư mục flavor Android khác nhau giữa các bản flutterfire_cli →
xem `flutterfire configure --help` của máy, không đoán cờ. Trong Dart chọn đúng options theo flavor (entrypoint hoặc `appFlavor`).
Android: `android/app/src/<flavor>/google-services.json`; iOS: một `GoogleService-Info.plist` cho mỗi build configuration (script copy trong build phase).

## 6. Native: id, tên, icon
Mẫu `productFlavors` (Kotlin DSL), scheme/xcconfig iOS, icon theo flavor → [references/native-setup.md](references/native-setup.md).
- applicationId/bundle id: hậu tố `.dev`, `.stg`; prod không hậu tố. Đổi id = app mới (mất dữ liệu, push token, deep link domain).
- Tên app: Android `resValue("string", "app_name", …)` + `@string/app_name` trong manifest; iOS `PRODUCT_NAME`/`APP_DISPLAY_NAME` theo build configuration.
- Icon: `flutter_launcher_icons` hỗ trợ file `flutter_launcher_icons-<flavor>.yaml`; icon dev có nhãn/màu khác để không nhầm.

## 7. Lỗi kinh điển
- iOS: thiếu build configuration `Debug-<flavor>` hoặc scheme không shared → "flavor not found" / build nhầm configuration.
- Pod chưa biết configuration mới → `pod install` lại sau khi thêm configuration (Podfile map `'Debug-dev' => :debug`).
- App dev ghi đè app prod trên máy vì quên `applicationIdSuffix`/bundle id riêng.
- `google-services.json` một bản cho mọi flavor → push/analytics của dev rơi vào project prod.
- Deep link/App Links, Google Sign-In, Facebook login cần đăng ký id + SHA/Team cho TỪNG flavor.
- Test/CI chạy không truyền define → `AppConfig` rỗng; `assertValid()` ở main bắt sớm.
- Thêm flavor mà quên cập nhật lệnh ở CLAUDE.md, `.maestro/`, `E2E_FLAVOR`/`RELEASE_FLAVOR` trong `.devtools.env` (người dùng sửa).

## 8. Kiểm chứng
- Unit test `AppConfig` (giá trị mặc định/thiếu) và chọn Firebase options theo flavor nếu là hàm thuần.
- Build từng flavor (Claude chạy được): `flutter build apk --debug --flavor dev`, `flutter build ios --simulator --flavor dev`
  (thêm `-t`/`--dart-define-from-file` theo dự án); `flutter analyze`; `flutter test`.
- Người dùng kiểm trên máy: dev và prod cài song song, tên/icon đúng, Firebase console nhận event đúng project.

## 9. Checklist
- [ ] Lệnh chạy/build mỗi flavor ghi trong CLAUDE.md, khớp `.maestro/` và cấu hình dev release/dev e2e
- [ ] Android productFlavors + iOS scheme/build configuration đủ cho mọi flavor
- [ ] Bundle id/applicationId, tên app, icon khác nhau giữa flavor
- [ ] Firebase options + file native đúng project cho từng flavor
- [ ] Cấu hình Dart đọc ở một chỗ (`AppConfig`), fail sớm khi thiếu
- [ ] Không secret thật trong file define/asset; file có giá trị riêng nằm trong `.gitignore`, có bản `.example`

## 10. Trong dev auto (không có người)
Thêm biến cấu hình public mới: sửa `AppConfig` + file `.example`/file define đã commit, ghi RULINGS.md. Cần giá trị thật (URL môi trường mới,
key) hoặc `flutterfire configure` (cần đăng nhập) → BLOCKED `access`. Thêm flavor mới / đổi bundle id mà AC không nói rõ → BLOCKED `requirements`.
Không có máy Mac để kiểm scheme iOS → ghi vào `manual_checks`.
