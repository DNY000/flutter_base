---
name: flutter-permissions
description: Quyền hệ thống Flutter với permission_handler (hoặc plugin dự án dùng) – xin đúng lúc kèm giải thích, từ chối/từ chối vĩnh viễn (mở Settings), usage string Info.plist, AndroidManifest (POST_NOTIFICATIONS, photo picker, vị trí nền), test với channel trả dữ liệu mẫu, chạy nền. Dùng khi xin quyền camera/ảnh/vị trí/thông báo, dialog quyền không hiện, store từ chối vì quyền, task chạy nền. (Test hộp thoại quyền → flutter-testing)
---

# Flutter permissions

Nguồn: pub.dev `permission_handler` (setup iOS Podfile macros, Android manifest) và `workmanager`; developer.android.com/training/permissions,
/about/versions/13/behavior-changes-13, /training/data-storage/shared/photopicker; Play Console Help "Permissions and APIs that access sensitive information"; Apple "Requesting access to protected resources".
**Quy tắc số 1: đi qua lớp quyền dự án ĐANG có** (vd. `PermissionService`) và plugin đang dùng. Plugin chuyên dụng tự xin quyền
(`image_picker`, `firebase_messaging.requestPermission`, `geolocator`) → theo cách dự án đang gọi, không xin trùng hai đường.

## 1. Nhận diện trước
```bash
grep -nE "^\s+(permission_handler|geolocator|location|image_picker|camera|firebase_messaging|flutter_local_notifications|workmanager|background_fetch):" pubspec.yaml
grep -rnE "Permission\.|requestPermission|openAppSettings|checkPermission" lib | head
grep -nE "uses-permission" android/app/src/main/AndroidManifest.xml
grep -nE "UsageDescription|UIBackgroundModes|BGTaskSchedulerPermittedIdentifiers" ios/Runner/Info.plist
ls ios/Podfile; grep -nE "PERMISSION_" ios/Podfile        # Podfile chỉ có ý nghĩa với nhánh CocoaPods; SPM dùng Info.plist (platform-matrix.md)
```

## 2. Quy trình xin một quyền
1. **Cần thật không?** Có cách không cần quyền thì dùng: chọn ảnh → photo picker hệ thống (`image_picker` trên Android mới dùng photo picker,
   không cần quyền đọc bộ nhớ); vị trí gần đúng thay chính xác; "When in use" thay "Always".
2. **Khai báo native**: iOS usage string (mô tả cụ thể việc dùng, qua l10n `InfoPlist.strings` nếu app đa ngôn ngữ) + macro Podfile của
   permission_handler cho đúng quyền; Android `<uses-permission>` (kèm `maxSdkVersion` khi chỉ cần ở bản cũ). Bảng → [references/platform-matrix.md](references/platform-matrix.md).
3. **Xin đúng lúc**: khi người dùng bấm vào tính năng cần quyền (không ở splash/màn đầu). Trước dialog hệ thống → màn/sheet giải thích của app
   (pre-prompt) nếu quyền nhạy cảm hoặc đã bị từ chối một lần.
4. **Xử lý mọi trạng thái** (§3) – không bao giờ để nút "không làm gì".
5. **Kiểm lại khi quay về app** (`AppLifecycleState.resumed`) – người dùng có thể bật/tắt ở Settings.
6. **Test** (§6).

## 3. Trạng thái → hành vi
| Trạng thái (`PermissionStatus`) | Ý nghĩa | UI |
|---|---|---|
| `granted` | Có quyền | Làm tiếp |
| `limited` (iOS ảnh) / chọn một phần ảnh (Android 14+) | Chỉ một phần thư viện | Làm với phần được chọn; có nút chọn thêm |
| `denied` | Chưa hỏi hoặc từ chối lần này | Giải thích + nút thử lại (gọi `request()`) |
| `permanentlyDenied` | Hệ thống không hiện dialog nữa | Giải thích + nút "Mở Cài đặt" → `openAppSettings()`. **Android (permission_handler ≥13.0.2)**: `status` luôn trả `denied`, chỉ kết quả của `request()` mới ra `permanentlyDenied` 📖 (README/CHANGELOG gói; xác nhận trên máy thật ◻) |
| `restricted` (iOS) | Bị chặn bởi kiểm soát của phụ huynh/MDM | Thông báo, không có nút mở Settings |
| `provisional` (iOS thông báo) | Thông báo im lặng | Coi như được, có thể mời nâng cấp sau |
```dart
// ✅ Bọc sau interface → test được; một hàm trả kết quả có nghĩa cho UI
enum CameraAccess { granted, denied, openSettings, unavailable }

class PermissionService {
  Future<CameraAccess> ensureCamera() async {
    var status = await Permission.camera.status;
    if (status.isGranted || status.isLimited) return CameraAccess.granted;
    if (status.isPermanentlyDenied) return CameraAccess.openSettings;   // chỉ iOS ra được ở đây; Android rơi xuống request() bên dưới
    if (status.isRestricted) return CameraAccess.unavailable;
    status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) return CameraAccess.granted;
    return status.isPermanentlyDenied ? CameraAccess.openSettings : CameraAccess.denied;
  }
}
```
```dart
// ❌ Xin hàng loạt ở main(), bỏ qua kết quả
await [Permission.camera, Permission.location, Permission.notification].request();
```
- Android: lần từ chối thứ hai thường thành "vĩnh viễn"; `Permission.x.shouldShowRequestRationale` (chỉ Android) cho biết nên hiện giải thích.
- iOS: chỉ hỏi được **một lần**; sau đó chỉ Settings. Vì vậy pre-prompt quan trọng hơn trên iOS.

## 4. Quy định theo nền tảng (đọc khi đụng tới)
- **Thông báo**: Android 13+ cần `POST_NOTIFICATIONS` runtime; iOS qua `requestPermission` của plugin push. Luồng push: skill `flutter-push-deeplink` nếu dự án có.
- **Ảnh/video**: Android 13+ tách `READ_MEDIA_IMAGES`/`READ_MEDIA_VIDEO`; Play chỉ cho app có nhu cầu cốt lõi dùng quyền này – app chỉ chọn ảnh
  → photo picker, không khai báo quyền. `READ_EXTERNAL_STORAGE` chỉ cho bản cũ (`maxSdkVersion`).
- **Vị trí nền**: xin "khi dùng app" trước, rồi mới xin nền (Android 11+ đưa người dùng tới Settings); Play yêu cầu khai báo + video giải thích;
  iOS cần cả `NSLocationWhenInUseUsageDescription` và `NSLocationAlwaysAndWhenInUseUsageDescription`. Chỉ làm khi AC yêu cầu rõ.
- **Báo thức chính xác**: `SCHEDULE_EXACT_ALARM` bị từ chối mặc định trên Android 14+ với đa số app – ưu tiên alarm không chính xác.
- Nâng targetSdk thường đổi hành vi quyền → đọc "behavior changes" của bản Android đó (skill `flutter-upgrade`).

## 5. Chạy nền (ngắn)
| Nền tảng | Thực tế |
|---|---|
| Android (`workmanager` → WorkManager) | Định kỳ tối thiểu 15 phút; hệ thống gộp/hoãn theo pin, Doze; có constraint mạng/sạc |
| iOS (BGTaskScheduler) | Hệ thống quyết định khi nào chạy (có thể không chạy nhiều giờ/ngày); người dùng vuốt tắt app → thường không chạy; cần `BGTaskSchedulerPermittedIdentifiers` + `UIBackgroundModes` |
- Callback chạy ở isolate riêng: hàm top-level có `@pragma('vm:entry-point')`, khởi tạo lại plugin cần dùng, không đụng state/UI của app.
- Không hứa với người dùng "đồng bộ mỗi 15 phút" trên iOS. Việc phải chắc chắn → push từ server hoặc làm khi app mở (outbox – skill `flutter-offline-storage` nếu dự án có).
- Theo dõi vị trí/âm thanh liên tục là foreground service (Android) / background mode riêng (iOS) – cần khai báo store, chỉ khi AC yêu cầu.

## 6. Kiểm chứng
- Unit/widget: `PermissionService` THẬT; chỉ ranh giới plugin trả dữ liệu mẫu – handler của channel `flutter.baseflow.com/permissions/methods` (`setMockMethodCallHandler`; ✔ chạy thật permission_handler 13.0.2: `checkPermissionStatus` trả `PermissionStatus.x.index`, `requestPermissions` trả `{Permission.camera.value: index}`, `openAppSettings` trả `true`; cần `TestWidgetsFlutterBinding.ensureInitialized()`) trả từng trạng thái → đúng UI (nút thử lại, nút mở Settings, thông báo restricted); `openAppSettings`
  được gọi khi bấm (ghi lại lời gọi channel – là dữ liệu, không `verify` đối tượng app); resume app sau khi cấp quyền → tính năng chạy. Không `Fake`/`Mock` `PermissionService` (TS009; `flutter-testing` → `references/rule-real-stack.md`, mục Plugin native). Plugin dùng platform interface liên bang mà handler channel không đủ → gán `…Platform.instance` bằng bản trả dữ liệu mẫu, kèm `// real-stack: ignore <lý do>`.
- Dialog hệ thống thật (chọn tầng theo `flutter-testing`): cần **cả cho phép lẫn từ chối** (kể cả "vĩnh viễn") → **Patrol**; chỉ bấm "Cho phép" đơn giản, hoặc dự án chưa có Patrol → **Maestro** (cấp trên máy ảo). Phần không tự động được → `manual_checks`.
- Native: `flutter build apk --debug`, `flutter build ios --simulator` sau khi sửa manifest/Info.plist/Podfile; `flutter analyze`, `flutter test`.

## 7. Lỗi kinh điển
- iOS thiếu khai báo của permission_handler → `request()` luôn trả denied mà không hiện dialog: CocoaPods thiếu macro Podfile; SPM (13.x) thiếu key Info.plist hoặc không tìm thấy Info.plist (xem `references/platform-matrix.md`).
- Thiếu usage string iOS → app crash khi truy cập tài nguyên; usage string chung chung → App Review từ chối.
- Xin quyền ở màn đầu tiên → người dùng từ chối theo phản xạ, iOS không hỏi lại được.
- Không xử lý `permanentlyDenied` → nút bấm không phản hồi.
- Khai báo `READ_MEDIA_IMAGES`/vị trí nền "cho chắc" → Play từ chối bản cập nhật.
- Plugin thêm quyền vào manifest gộp mà team không biết → kiểm manifest đã gộp của bản release khi thêm plugin.

## 8. Checklist
- [ ] Quyền thật sự cần; đã cân nhắc photo picker/quyền nhẹ hơn
- [ ] Usage string iOS cụ thể (+ bản dịch), macro Podfile, manifest Android đúng và tối thiểu
- [ ] Xin tại thời điểm dùng, có giải thích trước khi xin quyền nhạy cảm
- [ ] Đủ nhánh granted/limited/denied/permanentlyDenied/restricted; kiểm lại khi resume
- [ ] Khai báo store (Data safety, quyền nhạy cảm, background location) đã báo người phát hành (skill `flutter-release` nếu dự án có)
- [ ] Widget test với service THẬT + channel trả dữ liệu mẫu; Patrol/Maestro cho dialog hệ thống (§6) hoặc ghi `manual_checks`

## 9. Trong dev auto (không có người)
Thêm quyền thường (camera, ảnh qua picker, thông báo) theo AC: làm, viết usage string theo ngữ cảnh AC và ghi RULINGS.md (người review duyệt câu chữ).
Quyền nhạy cảm cần khai báo store (vị trí nền, đọc toàn bộ ảnh, exact alarm, foreground service) mà AC không nêu rõ lý do → BLOCKED `requirements`.
Không tự kiểm được dialog hệ thống → ghi `manual_checks` (iOS + Android, cấp/từ chối/từ chối vĩnh viễn).
