---
id: G-031
type: gotcha
area: environment
title: Flutter báo 'CocoaPods not installed' dù pod đã cài – IDE mở từ Dock thiếu /opt/homebrew/bin trong PATH
tags: [flutter, ios, cocoapods, path, ide, homebrew]
triggers: [CocoaPods not installed or not in valid state, Skipping pod install, Error launching application on iPhone]
files: []
jira: 
created: 2026-11-11
updated: 2026-11-11
confidence: medium
status: active
---
## Hiện tượng

Chạy app iOS từ IDE: `Warning: CocoaPods not installed. Skipping pod install.` rồi
`CocoaPods not installed or not in valid state. Error launching application on iPhone ...`.
Trong terminal `pod --version` và `flutter doctor` vẫn báo CocoaPods bình thường.

## Nguyên nhân

Flutter (3.32.8, `flutter_tools/lib/src/macos/cocoapods.dart:126-139`) kiểm `which pod` trong PATH của
chính tiến trình Flutter; thất bại → `notInstalled` → đúng câu cảnh báo trên. IDE mở từ Dock/Spotlight chỉ có PATH GUI
(`/usr/bin:/bin:/usr/sbin:/sbin`), không có `/opt/homebrew/bin` nơi Homebrew đặt `pod`.
Tái hiện: `env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin pod --version` → `No such file or directory`.
Suy luận IDE là thủ phạm chưa kiểm trực tiếp (lúc điều tra không có IDE nào đang chạy).

Đã loại trừ: locale (Flutter tự đặt `LANG` khi chạy `pod --version`; bỏ LANG vẫn exit 0),
cảnh báo `Ignoring ffi ... extensions are not built` (chỉ là cảnh báo), phiên bản CocoaPods.
Không phải `brokenInstall` (nhánh đó in thông báo khác).

## Cách xử lý

- Thoát hẳn IDE (Cmd+Q), mở lại từ terminal (`code .` / `studio .`) hoặc chạy `flutter run` trong terminal.
- Muốn IDE mở từ Dock cũng chạy được: `sudo ln -s /opt/homebrew/bin/pod /usr/local/bin/pod` (người dùng tự chạy, cần sudo).

## Cách tránh

Đừng cài lại CocoaPods hay `pod install` mù quáng khi gặp lỗi này – kiểm PATH của tiến trình chạy Flutter trước.
