---
id: G-023
type: gotcha
area: flutter/testing
title: Patrol iOS: FLUTTER_TARGET đặt cứng trong project.pbxproj đè --target → 'Patrol app did not become ready on port 8082', Total 0 (exit code vẫn 0)
tags: [patrol, ios, flutter, flavor, e2e]
triggers: [did not become ready on port 8082, Total: 0, FLUTTER_TARGET, Patrol app did not become ready]
files: []
jira: 
created: 2026-11-07
updated: 2026-11-07
confidence: high
status: active
---
## Hiện tượng
- `patrol test --flavor dev` build + cài app xong nhưng ~60 giây sau: `Assertion Failure at RunnerUITests.m:5: failed - Patrol app did not become ready on port 8082`, `Test summary: Total: 0`, **exit code vẫn 0**.
- Log app (trong .xcresult) in ra dòng của app thật (base URL, khởi tạo Crashlytics/Remote Config) dù test không gọi `main()`.

## Nguyên nhân
- `ios/Runner.xcodeproj/project.pbxproj` đặt cứng `FLUTTER_TARGET = lib/main_dev.dart` ở build configuration của target Runner (`Debug-dev`, `Release-dev`, `Profile-dev`). Build setting ở target đè lên `FLUTTER_TARGET` trong `ios/Flutter/Generated.xcconfig` mà `patrol` vừa ghi (`--target patrol_test/test_bundle.dart`).
- Hệ quả: app luôn chạy `main_dev`; `test_bundle.dart` (nơi `PatrolAppService` khởi động) không bao giờ chạy → runner native chờ cổng 8082 hết giờ → 0 test.
- Patrol CLI không có tuỳ chọn truyền build setting cho xcodebuild.

## Cách xử lý
- Kiểm: `grep -n FLUTTER_TARGET ios/Runner.xcodeproj/project.pbxproj ios/Flutter/Generated.xcconfig`. Generated.xcconfig trỏ `test_bundle.dart` mà pbxproj còn `lib/main_*.dart` = dính bẫy này.
- Xoá dòng `FLUTTER_TARGET = …` ở cấu hình Debug của flavor đang test. Đã chứng minh (dự án A, 2026-11-07): xoá → test thăm dò PASSED.
- `flutter run -t lib/main_dev.dart` không đổi (truyền `-t` tường minh). Rủi ro: bấm Run trong Xcode có thể build nhầm entrypoint → đây là quyết định của chủ dự án, hỏi trước khi giữ lâu dài. Phương án chưa thử: flavor/scheme riêng cho test không đặt `FLUTTER_TARGET`.

## Cách tránh
- Trước khi thêm Patrol vào dự án có flavor iOS: `grep FLUTTER_TARGET` pbxproj; luôn chạy test thăm dò (không gọi code app) trước khi viết test thật. Quy trình chẩn đoán: [[R-004]]. Liên quan: [[G-024]], [[G-025]].
