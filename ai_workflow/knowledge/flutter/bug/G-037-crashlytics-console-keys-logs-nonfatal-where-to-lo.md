---
id: G-037
type: gotcha
area: flutter/bug
title: Crashlytics console: dữ liệu custom nằm ở tab Keys/Logs (không phải Data), non-fatal ở bộ lọc Non-fatals – luôn đọc Stack trace trước khi gán event cho một lỗi
tags: [crashlytics, custom-key, non-fatal, keys, console, firebase, debug]
triggers: [không thấy data log trên Crashlytics, setCustomKey không hiện, Non-fatals trống, flutter_error_exception, tab Data Crashlytics]
files: []
jira: 
verified: community
created: 2026-11-16
updated: 2026-11-16
confidence: medium
status: active
---
## Hiện tượng

Đã gọi `setCustomKey` / `log` / `recordError(fatal: false)` nhưng "không thấy data" trên Firebase Crashlytics. Thực tế gặp: mở một event fatal, xem tab **Data** (chỉ có Device/OS/Crash date) rồi kết luận dữ liệu không lên; bộ lọc Non-fatals trống.

## Nguyên nhân

- Tab **Data** chỉ là thông tin thiết bị. Custom key ở tab **Keys**, `Crashlytics.log(...)` ở tab **Logs & Breadcrumbs**.
- Dashboard mặc định/URL có `types=crash` = chỉ fatal. `recordError(..., fatal: false)` nằm ở bộ lọc **Non-fatals** và là issue riêng (nhóm theo frame đầu của stack, tức frame trong hàm đang gọi `recordError`).
- Event fatal đang xem có thể là lỗi KHÁC (vd null check lúc khởi động). Key `flutter_error_exception` do plugin đặt ở MỌI `recordError` (fatal lẫn non-fatal), giá trị = message của exception Dart; có `reason` thì thêm `flutter_error_reason` = "thrown <reason>" (đã đọc source firebase_crashlytics 3.5.7, Android `FlutterFirebaseCrashlyticsPlugin.java:160`, iOS `FLTFirebaseCrashlyticsPlugin.m:168`). Vì vậy giá trị key này cho biết event là lỗi nào. Thiếu key tự đặt (vd `auth_*`) nghĩa là code log chưa chạy TRƯỚC event này trong phiên đó.
- Tham số `information` của `recordError` KHÔNG thành key: plugin đưa nó vào `crashlytics.log(information)` nên xuất hiện ở tab **Logs & Breadcrumbs** (đã đọc source 3.5.7: Android `FlutterFirebaseCrashlyticsPlugin.java:176-178`, iOS `FLTFirebaseCrashlyticsPlugin.m:140-142`). Muốn thấy ở tab Keys phải `setCustomKey`.
- Custom key là trạng thái cả phiên, gắn vào report nào được tạo SAU khi đặt key. Non-fatal thường chỉ gửi ở lần mở app kế tiếp; mỗi phiên giữ tối đa 8 non-fatal (theo tài liệu Firebase, chưa tự kiểm).
- Hàm log bọc `catch (_) {}` ở ngoài sẽ nuốt lỗi và dừng im lặng giữa chừng.

## Cách xử lý

1. Mở event → đọc tab **Stack trace** để biết đúng là lỗi nào, rồi mới xem **Keys** và **Logs & Breadcrumbs**.
2. Đổi bộ lọc sang **Non-fatals**, mở rộng thời gian (30–90 ngày), chọn đúng app (Android và iOS là hai app riêng). Tìm theo tên exception đã đặt.
3. Debug chắc chắn: bản debug in dòng `Logger.log` ngay trước `recordError`; nếu in mà không lên console thì xem `adb logcat -s FirebaseCrashlytics` (bật `setprop log.tag.FirebaseCrashlytics DEBUG` trước khi chạy app). Sau khi gây lỗi, đóng hẳn app và mở lại, chờ vài phút.
   Dòng log xác nhận đã gửi (tài liệu Firebase, đọc 2026-11-16): Android "Crashlytics report upload complete" hoặc code `204`; iOS thêm launch argument `-FIRDebugEnabled` (Xcode > Edit Scheme > Run > Arguments) rồi tìm "Completed report submission". Chỉ cần soi log nếu sau 5 phút console vẫn trống. Nguồn: https://firebase.google.com/docs/crashlytics/flutter/test-implementation
4. Muốn tìm theo người: `setUserIdentifier(<id số, không phải email>)`.
5. Analytics `logEvent`: tham số chỉ xem trong báo cáo sau khi đăng ký Custom definitions; xem ngay bằng DebugView (`adb shell setprop debug.firebase.analytics.app <package>`).

## Cách tránh

- Đừng gán một event fatal cho nguyên nhân bạn đang nghi nếu chưa đọc stack trace (đã nhầm một lần: tưởng là 401 chưa bắt, thực ra là null check khi khởi động).
- Không dùng `catch (_) {}` trong code telemetry mà không `Logger.log`.
- Ghi tối thiểu vào `reason` của `recordError` để dữ liệu quan trọng đi cùng event, không chỉ dựa vào custom key.
