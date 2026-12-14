---
id: G-005
type: gotcha
area: flutter/bug
title: setState() or markNeedsBuild() called during build – gọi setState/notifyListeners/showDialog trong build
tags: [flutter, state, provider, build, dialog, changenotifier]
triggers: [setState() or markNeedsBuild() called during build, called during build, notifyListeners during build]
source: https://docs.flutter.dev/testing/common-errors
verified: official
updated: 2026-11-09
confidence: high
status: active
---
## Nguyên nhân
`setState`, `notifyListeners()` (Provider) hoặc `showDialog`/`Navigator.push` chạy trong `build()` hoặc trong lúc cây đang build (ví dụ gọi `load()` của ChangeNotifier ngay trong `build`/`didChangeDependencies` và hàm đó notify đồng bộ).
## Cách xử lý
- Gọi từ callback (`onPressed`) hoặc `initState` qua `WidgetsBinding.instance.addPostFrameCallback((_) { ... })`.
- Trong ChangeNotifier: không `notifyListeners()` đồng bộ khi được gọi từ build; khởi tạo dữ liệu ở post-frame.
## Đã thử nhưng sai
Bọc `Future.microtask`/`Future.delayed(Duration.zero)` rải rác – che lỗi, khó đoán thứ tự.
## Nguồn
Docs xác nhận tên lỗi và nguyên nhân `setState`/`showDialog` trong `build`; phần `notifyListeners()` của Provider và `post-frame callback` là kinh nghiệm của team (chưa có trong trang docs).
