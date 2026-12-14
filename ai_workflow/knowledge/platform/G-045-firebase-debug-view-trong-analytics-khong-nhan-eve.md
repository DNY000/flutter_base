---
id: G-045
type: gotcha
area: platform
title: Firebase DebugView trống / Analytics không nhận event: IS_ANALYTICS_ENABLED=false trong GoogleService-Info.plist, google-services.json thiếu analytics_service (Google Analytics chưa liên kết)
tags: [firebase, analytics, debugview, ios, android]
triggers: [DebugView trống, IS_ANALYTICS_ENABLED, analytics_service, FIRDebugEnabled, debug.firebase.analytics.app]
files: []
jira: 
verified: 
created: 2026-11-19
updated: 2026-11-19
confidence: low
status: active
---
## Hiện tượng
Firebase Console → DebugView không có thiết bị/event nào dù code đã gọi `FirebaseAnalytics.instance.logEvent`. Crashlytics vẫn chạy bình thường (nó không dùng event của Analytics) nên dễ tưởng cả Firebase hỏng.

## Nguyên nhân (đã thấy trong file config; chưa thử bật rồi kiểm lại DebugView)
Kiểm theo thứ tự, mỗi mục độc lập:
1. **Google Analytics chưa liên kết với Firebase project.** Dấu hiệu trong file tải từ console:
   - iOS `GoogleService-Info.plist`: `IS_ANALYTICS_ENABLED` = `false`.
   - Android `google-services.json`: client không có `services.analytics_service`.
   Cả hai cùng xuất hiện = project chưa có GA, hoặc file config được tải trước khi bật GA (file cũ).
2. **Thiếu cờ debug** (lỗi riêng, hay gặp cùng lúc): iOS cần launch argument `-FIRDebugEnabled` trong Xcode scheme (Run → Arguments); Android cần `adb shell setprop debug.firebase.analytics.app <applicationId>`. Bản archive/TestFlight không bật được DebugView.
3. Có ai gọi `setAnalyticsCollectionEnabled(false)` hoặc đặt `FIREBASE_ANALYTICS_COLLECTION_DEACTIVATED` (Info.plist) / `firebase_analytics_collection_enabled=false` (AndroidManifest) không.

## Cách xử lý
- Console → Project settings → Integrations → Google Analytics: bật/liên kết, rồi **tải lại** plist + json của mọi flavor, thay vào thư mục flavor (đừng chỉ sửa tay `IS_ANALYTICS_ENABLED`, file thiếu các key GA khác).
- Thêm cờ debug như mục 2, build lại, mở DebugView.
- Lệnh kiểm nhanh: `PlistBuddy -c "Print :IS_ANALYTICS_ENABLED" <plist>`; Android: parse json, xem `client[].services.analytics_service`.

## Cách tránh
- Khi cấp project Firebase mới cho app: liên kết GA ngay lúc tạo, rồi mới tải config.
- Kiểm cả plist **trong archive** (`<x>.xcarchive/Products/Applications/Runner.app/GoogleService-Info.plist`), không chỉ file nguồn: dự án nhiều flavor chép plist bằng build phase riêng.

## Chưa xác nhận
Gặp ở dự án A. Chưa ai bật GA rồi xác nhận DebugView hiện event, nên `confidence: low`; cập nhật khi có kết quả.
