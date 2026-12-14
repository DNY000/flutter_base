---
id: G-026
type: gotcha
area: flutter/testing
title: Patrol iOS: getNativeViews của Safari không lộ nội dung trang, openApp quay lại app, tree chỉ có Return to
tags: [patrol, ios, safari, url_launcher, test]
triggers: [getNativeViews,mobilesafari,launchUrl,Return to]
files: []
jira: 
created: 2026-11-07
updated: 2026-11-07
confidence: medium
status: active
---
## Hiện tượng
- Test Patrol bấm nút gọi `launchUrl(..., LaunchMode.externalApplication)` (vd. "Download app" mở App Store) trên iOS Simulator. `$.platform.ios.getNativeViews(null, appId: 'com.apple.mobilesafari')` chỉ trả: `SBSwitcherWindow:Main`, `AppSwitcherContentView`, thẻ `Safari`, `Return to <tên app>`, thanh trạng thái — KHÔNG có URL/nội dung trang (đã thử 30s, iOS 18.6, patrol 4.11).

## Nguyên nhân
- Simulator không có App Store nên link apps.apple.com mở Safari; XCUITest chỉ thấy lớp SpringBoard/app switcher của Safari, không thấy nội dung trang. (Chưa xác định chắc cơ chế; đây là quan sát.)

## Cách xử lý
- Chỉ xác nhận được "máy đã rời app sang Safari" qua nhãn `Return to <tên app>`; ghi rõ giới hạn đó vào sổ case, đừng tuyên bố đã kiểm URL đích.
- Sau đó quay lại app bằng `$.platform.mobile.openApp()` (app giữ nguyên state, dialog còn mở). Case này xếp gần cuối phiên vì rời app.
- Polling giữa các lần hỏi native phải chờ thật (`Future.delayed`), vì app ở nền không có khung hình để `pump`.

## Cách tránh
- Muốn kiểm URL thật: đặt handler channel `url_launcher` ở tầng widget test (chỉ trả kết quả mẫu và đọc URL từ lời gọi, code app vẫn chạy thật), hoặc kiểm trên máy thật/Android (`adb shell dumpsys`), không dựa vào Simulator iOS.
