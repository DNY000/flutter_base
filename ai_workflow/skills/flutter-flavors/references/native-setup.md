# Flavor – cấu hình native

Nguồn: docs.flutter.dev/deployment/flavors, /deployment/flavors-ios, pub.dev `flutter_launcher_icons`.
Tên ví dụ: flavor `dev`, `stg`, `prod`; id gốc `com.example.abc`.

## Android – `android/app/build.gradle.kts`
```kotlin
android {
    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "ABC Dev")
        }
        create("stg") {
            dimension = "env"
            applicationIdSuffix = ".stg"
            resValue("string", "app_name", "ABC Stg")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "ABC")
        }
    }
}
```
- `AndroidManifest.xml`: `android:label="@string/app_name"` (không để chuỗi cứng).
- File theo flavor: `android/app/src/dev/google-services.json`, `android/app/src/dev/res/mipmap-*/` (icon).
- Dự án Groovy (`build.gradle`): cùng ý, cú pháp `productFlavors { dev { dimension "env"; applicationIdSuffix ".dev" } }`.

## iOS – scheme + build configuration
Làm trong Xcode (người dùng, hoặc Claude hướng dẫn từng bước – sửa tay `project.pbxproj` rất dễ hỏng):
1. Project Runner → Info → Configurations: nhân bản `Debug`, `Release`, `Profile` thành `Debug-dev`, `Release-dev`, `Profile-dev` (mỗi flavor).
2. Product → Scheme → New Scheme tên **trùng tên flavor** (`dev`), tick **Shared**; Run/Test/Analyze dùng `Debug-dev`, Profile dùng `Profile-dev`, Archive dùng `Release-dev`.
3. Build Settings của target Runner theo configuration: `PRODUCT_BUNDLE_IDENTIFIER` = `com.example.abc.dev`; tên hiển thị qua
   user-defined setting (vd. `APP_DISPLAY_NAME`) và `CFBundleDisplayName = $(APP_DISPLAY_NAME)` trong Info.plist.
4. `ios/Podfile`: khai báo configuration mới để CocoaPods map đúng
   ```ruby
   project 'Runner', {
     'Debug-dev' => :debug, 'Profile-dev' => :release, 'Release-dev' => :release,
     'Debug-prod' => :debug, 'Profile-prod' => :release, 'Release-prod' => :release,
   }
   ```
   rồi `pod install` (người dùng chạy trên máy Mac).
5. `GoogleService-Info.plist` theo flavor: đặt ở `ios/config/<flavor>/`, Run Script build phase copy file đúng theo `${CONFIGURATION}`
   vào bundle (hoặc dùng cách flutterfire configure tạo sẵn – xem `--help`).
6. Icon: asset catalog `AppIcon-dev` + `ASSETCATALOG_COMPILER_APPICON_NAME` theo configuration.

## Icon theo flavor – flutter_launcher_icons
`flutter_launcher_icons-dev.yaml`, `flutter_launcher_icons-prod.yaml` ở gốc dự án:
```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon/icon_dev.png"
```
Người dùng chạy (sinh lại icon mọi flavor có file cấu hình):
```bash
dart run flutter_launcher_icons
```

## Asset chỉ cho một flavor (Flutter mới)
pubspec hỗ trợ asset theo flavor:
```yaml
flutter:
  assets:
    - assets/common/
    - path: assets/debug_tools/
      flavors:
        - dev
```

## Lệnh mẫu
| Mục đích | Lệnh |
|---|---|
| Chạy dev (người dùng) | `flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.json` |
| Build kiểm (Claude) | `flutter build apk --debug --flavor dev` + tham số Dart của dự án |
| Release (người dùng/CI) | theo skill `flutter-release` / dev release `--flavor prod` |
