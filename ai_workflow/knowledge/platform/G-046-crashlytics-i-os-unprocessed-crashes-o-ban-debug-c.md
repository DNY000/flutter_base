---
id: G-046
type: gotcha
area: platform
title: Crashlytics iOS 'unprocessed crashes' ở bản Debug: code app nằm trong Runner.debug.dylib (UUID riêng), upload-symbols chỉ gửi UUID của Runner trong Runner.app.dSYM
tags: [crashlytics, dsym, ios, debug-dylib, xcode, simulator]
triggers: [unprocessed crashes, Upload 2 dSYM files, Missing (required), Runner.debug.dylib, ENABLE_DEBUG_DYLIB]
files: []
jira: 
created: 2026-11-19
updated: 2026-11-19
confidence: medium
status: active
---
## Hiện tượng
Chạy app Flutter iOS bằng `flutter run` / Xcode Run (config Debug, simulator hoặc máy thật): log in đủ "FIREBASE CRASHLYTICS…" (fatal, non-fatal, key, log) nhưng console Crashlytics hiện 0 event, banner "This app has N unprocessed crashes. Upload M dSYM files", tab dSYMs liệt kê UUID "Missing (required)". Đã upload `Runner.app.dSYM` mà vẫn thiếu. Event bị giữ là TẤT CẢ event của bản đó (kể cả non-fatal có key mình cần xem).

## Nguyên nhân
- Xcode 16+ bật `ENABLE_DEBUG_DYLIB` cho Debug: `Runner` chỉ là vỏ, code thật nằm trong `Runner.app/Runner.debug.dylib` với UUID RIÊNG. Crash cần dSYM của UUID đó.
- `Runner.app.dSYM` chứa 2 file DWARF (Runner + Runner.debug.dylib), nhưng `upload-symbols -p ios <dir>` chỉ báo "submitted" UUID của `Runner` (đã thấy ở FirebaseCrashlytics pod 10.x/11.x, dự án A, 2026-11-19), UUID debug dylib không được gửi.
- Mỗi lần sửa code rồi build Debug, debug dylib có UUID mới; build cũ bị ghi đè trong `build/ios/` thì dSYM đó mất luôn.
- Bản Release/Profile/TestFlight không có debug dylib → không bị.

## Cách xử lý
1. Tìm binary của UUID thiếu: `for f in $(find build/ios/<Config>-iphonesimulator/Runner.app -type f); do dwarfdump --uuid "$f"; done | grep -i <UUID>` (thường khớp `Runner.debug.dylib`).
2. Tạo dSYM riêng: `xcrun dsymutil build/ios/<Config>/Runner.app/Runner.debug.dylib -o <scratch>/Runner.debug.dylib.dSYM` (kiểm `dwarfdump --uuid` ra đúng UUID).
3. Upload: `ios/Pods/FirebaseCrashlytics/upload-symbols -gsp <plist của flavor> -p ios <scratch>/Runner.debug.dylib.dSYM` (đẩy dữ liệu lên Firebase → hỏi người dùng trước).
4. Kiểm hàng đợi trên simulator nếu nghi chưa gửi: `xcrun simctl get_app_container booted <bundleId> data` → `Library/Caches/com.crashlytics.data/<bundleId>/v5/reports/{active,prepared,processing}`; `active/*/sdk.log` ghi "Recording an exception structure on demand" (fatal, gửi ngay) và "Recording an exception structure (0)" (non-fatal, gửi ở lần mở app kế tiếp).

## Cách tránh
- Muốn xem log/key trên console: chạy `--profile`/`--release` thay vì Debug.
- Hoặc đặt `ENABLE_DEBUG_DYLIB = NO` cho các config Debug (đổi cấu hình dự án, cần người dùng đồng ý).

## Chưa xác nhận
Chưa thấy console xử lý xong sau khi upload dSYM tạo bằng dsymutil (dự án A, chờ người dùng upload). Liên quan [[G-044]] (dSYM sai app theo flavor), [[G-037]] (Keys/Logs/Non-fatals).
