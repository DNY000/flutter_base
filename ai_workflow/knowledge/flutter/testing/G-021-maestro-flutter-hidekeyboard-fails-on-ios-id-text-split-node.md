---
id: G-021
type: gotcha
area: flutter/testing
title: "Maestro + Flutter: hideKeyboard lỗi trên iOS, id+text trên nút bọc Semantics không khớp, tab/text khớp nguyên chuỗi, SemanticsHandle dispose"
tags: [maestro, flutter, e2e, ios, android, semantics, identifier, integration_test, test]
triggers: [Couldn't hide the keyboard, hideKeyboard, Element not found, Id matching regex, Text matching regex, Tab 2 of 3, A SemanticsHandle was active at the end of the test, Semantics are not enabled]
confidence: high
status: active
---
Kiểm chứng trên app mẫu: Maestro 2.12.0, Flutter 3.47, iOS Simulator 26.5 (iPhone 17), Android Emulator (Pixel 10).
## Hiện tượng
- `hideKeyboard` sau `inputText` báo `Couldn't hide the keyboard` trên iOS (Android chạy bình thường).
- `assertVisible: {id: login_submit, text: "Đăng nhập"}` FAIL dù cả id lẫn nhãn đều có trên nút.
- `tapOn: "Kế hoạch"` lỗi `Text matching regex: Kế hoạch` dù tab hiển thị; `assertVisible: "Màn hồ"` không khớp "Màn hồ sơ".
- `tapOn` ngay sau `launchApp: {clearState: true}` lỗi `Element not found` đúng một lần (Android, app mới cài).
- Widget/integration test: `A SemanticsHandle was active at the end of the test` hoặc `StateError: Semantics are not enabled`.
## Nguyên nhân
- Flutter TextField không phơi hành động đóng bàn phím chuẩn trên iOS; chạm vùng trống không unfocus (Flutter không tự làm).
- `Semantics(identifier)` bọc `ElevatedButton`/`IconButton` cho ra HAI node cùng bounds: một node `resource-id`, một node nhãn
  (`accessibilityText`). Selector AND (`id` + `text`) cần cả hai trên MỘT node. Khi `Semantics(identifier:, label:, button: true)` ở cùng một node thì khớp.
- Text/id là regex khớp NGUYÊN chuỗi; nhãn tab là `"Tên\nTab n of m"`; nhãn gộp nhiều dòng cũng vậy (`.` khớp cả xuống dòng).
- App vừa cài dựng khung đầu chậm hơn lần sau.
- `tester.ensureSemantics()` trả handle phải `dispose()` TRONG thân test – `addTearDown` chạy sau bước kiểm tra nên Flutter ném assertion;
  `find.bySemanticsIdentifier` ném StateError nếu chưa bật semantics.
## Cách xử lý
- Đóng bàn phím bằng `pressKey: Enter` (chạy cả hai nền tảng; ô nhiều dòng thì `tapOn: {id: Done}` trên iOS).
- Chọn `id:` HOẶC `text:`, không gộp trên nút bọc Semantics; muốn gộp thì đặt `identifier`+`label` cùng một Semantics.
- Tab: `'Kế hoạch[\s\S]*'` hoặc đặt identifier cho tab; text gộp: `'[\s\S]*Từ khoá[\s\S]*'`.
- Sau `launchApp` luôn `extendedWaitUntil: visible` phần tử đầu tiên.
- Test Dart: `final h = tester.ensureSemantics(); try { … } finally { h.dispose(); }`.
- `dev-e2e lint` cảnh báo `hideKeyboard`; `dev-e2e ids --live` cho thấy id/nhãn thật. Chi tiết: skill flutter-testing → `references/tool-maestro-selectors.md`, `tool-maestro-yaml.md`.
