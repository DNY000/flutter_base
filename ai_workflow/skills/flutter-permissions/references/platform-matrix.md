# Quyền theo nền tảng – bảng khai báo

Nguồn: pub.dev `permission_handler` README (Podfile macros, `permission_handler_apple`), developer.android.com/reference/android/Manifest.permission,
developer.apple.com/documentation/bundleresources/information_property_list. Tên macro/quyền đổi theo bản plugin/OS → đối chiếu README bản đang dùng.

## Bảng quyền thường gặp
| Tính năng | iOS Info.plist | iOS Podfile macro (permission_handler) | Android manifest |
|---|---|---|---|
| Camera | `NSCameraUsageDescription` | `PERMISSION_CAMERA=1` | `android.permission.CAMERA` |
| Micro | `NSMicrophoneUsageDescription` | `PERMISSION_MICROPHONE=1` | `RECORD_AUDIO` |
| Chọn ảnh (picker) | `NSPhotoLibraryUsageDescription` (iOS bản cũ / truy cập thư viện) | `PERMISSION_PHOTOS=1` nếu kiểm quyền bằng permission_handler | Không cần (photo picker) |
| Đọc toàn bộ ảnh/video | `NSPhotoLibraryUsageDescription` | `PERMISSION_PHOTOS=1` | `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO` (13+), `READ_MEDIA_VISUAL_USER_SELECTED` (14+), `READ_EXTERNAL_STORAGE` `maxSdkVersion="32"` |
| Lưu ảnh vào thư viện | `NSPhotoLibraryAddUsageDescription` | `PERMISSION_PHOTOS_ADD_ONLY=1` | Không cần với MediaStore (Android 10+) |
| Vị trí khi dùng app | `NSLocationWhenInUseUsageDescription` | `PERMISSION_LOCATION_WHENINUSE=1` (bản cũ: `PERMISSION_LOCATION=1`) | `ACCESS_COARSE_LOCATION` (+ `ACCESS_FINE_LOCATION` nếu cần chính xác) |
| Vị trí nền | + `NSLocationAlwaysAndWhenInUseUsageDescription`, `UIBackgroundModes` `location` | `PERMISSION_LOCATION=1` | + `ACCESS_BACKGROUND_LOCATION` (khai báo Play) |
| Thông báo | (không có key; xin qua plugin push) | `PERMISSION_NOTIFICATIONS=1` nếu dùng `Permission.notification` | `POST_NOTIFICATIONS` (13+) |
| Danh bạ | `NSContactsUsageDescription` | `PERMISSION_CONTACTS=1` | `READ_CONTACTS` |
| Lịch | `NSCalendarsFullAccessUsageDescription` (iOS 17+; bản cũ `NSCalendarsUsageDescription`) | `PERMISSION_EVENTS_FULL_ACCESS=1` / `PERMISSION_EVENTS=1` | `READ_CALENDAR`, `WRITE_CALENDAR` |
| Bluetooth | `NSBluetoothAlwaysUsageDescription` | `PERMISSION_BLUETOOTH=1` | `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT` (12+); bản cũ `BLUETOOTH` + vị trí |
| Báo thức chính xác | — | — | `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` (chỉ app báo thức/lịch – chính sách Play) |
| Sinh trắc học | `NSFaceIDUsageDescription` | — (local_auth) | `USE_BIOMETRIC` (plugin tự thêm) |

## Hai chế độ iOS của permission_handler 📖 (README/CHANGELOG 12.0.x–13.0.x, chưa chạy build iOS ◻)
- **Swift Package Manager (13.x mặc định khi dự án bật SPM)**: quyền được bật theo **key Info.plist** (plugin tìm file qua `INFOPLIST_FILE`); không còn macro Podfile.
  Không tìm thấy Info.plist → mọi quyền bị biên dịch ra và `request()` trả `denied`. Flavor: cần `permission_handler.yaml` + chạy `permission_handler_apple:select <flavor>` (đối chiếu README).
- **CocoaPods**: macro trong Podfile như mục dưới.
- Phân biệt: `ls ios/Podfile` và cài đặt SPM của Flutter (người dùng kiểm; lệnh cấu hình Flutter chưa nằm trong quyền của kit). `PERMISSION_NOTIFICATIONS` mặc định BẬT (tắt bằng `=0`), `PERMISSION_CRITICAL_ALERTS` mặc định tắt. Chẩn đoán: biến môi trường `PERMISSION_HANDLER_VERBOSE=1` khi build.

## Podfile – macro permission_handler (chỉ nhánh CocoaPods)
Trong `post_install` (theo README; chỉ bật quyền app dùng – quyền không bật thì `request()` trả denied):
```ruby
post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= [
        '$(inherited)',
        'PERMISSION_CAMERA=1',
        'PERMISSION_PHOTOS=1',
        'PERMISSION_NOTIFICATIONS=1',
      ]
    end
  end
end
```
Sửa Podfile → người dùng chạy `pod install` trên máy Mac (hoặc build iOS tự chạy).

## Usage string – viết thế nào
- ✅ "Ứng dụng dùng camera để chụp ảnh sản phẩm đính kèm vào đơn hàng." – nói tính năng + lợi ích.
- ❌ "Cần quyền camera." / "Để ứng dụng hoạt động." – App Review từ chối.
- Đa ngôn ngữ: `ios/Runner/<lang>.lproj/InfoPlist.strings` với cùng key.

## Android – mẫu manifest
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<!-- chỉ bản Android cũ cần; bản mới dùng photo picker -->
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
<!-- camera không bắt buộc để cài app -->
<uses-feature android:name="android.hardware.camera" android:required="false" />
```
Gỡ quyền do plugin gộp vào mà app không dùng: `<uses-permission android:name="..." tools:node="remove" />` (cần `xmlns:tools`).

## Background – khai báo
| Nền tảng | Khai báo |
|---|---|
| iOS BGTaskScheduler | `BGTaskSchedulerPermittedIdentifiers` (mảng id task), `UIBackgroundModes`: `fetch` / `processing` |
| Android WorkManager | Không cần quyền riêng; foreground service cần `FOREGROUND_SERVICE` + loại cụ thể (Android 14+: `FOREGROUND_SERVICE_<TYPE>` và `foregroundServiceType`) |
