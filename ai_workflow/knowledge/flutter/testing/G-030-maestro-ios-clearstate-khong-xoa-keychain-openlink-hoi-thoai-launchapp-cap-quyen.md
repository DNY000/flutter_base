---
id: G-030
type: gotcha
area: flutter/testing
title: "Maestro iOS: clearState KHÔNG xoá Keychain (cần clearKeychain), launchApp mặc định cấp mọi quyền, openLink scheme riêng hiện hộp thoại 'Open in …?' thất thường"
tags: [maestro, flutter, e2e, ios, keychain, permissions, deeplink, openlink, clearstate, test]
triggers: [clearState, clearKeychain, flutter_secure_storage, vẫn đăng nhập sau clearState, Open in, openLink, setPermissions, launchApp permissions]
confidence: high
status: active
---
Kiểm chứng trên app mẫu: Maestro 2.12.0, Flutter 3.47, iOS Simulator 26.5. Android chưa thử.
## Hiện tượng
- Flow mở bằng `launchApp: {clearState: true}` mà app vẫn ở trạng thái đã đăng nhập (token lưu bằng Keychain/`flutter_secure_storage`).
- Muốn thấy trạng thái "chưa cấp quyền" nhưng quyền đã được cấp sẵn ngay lần mở đầu.
- `openLink: myapp://…` đôi khi dừng ở hộp thoại hệ thống "Open in “App”?" khiến bước sau lỗi, đôi khi không hiện.
## Nguyên nhân
- Trên iOS `clearState` xoá file/thư mục của app nhưng Keychain nằm ngoài sandbox dữ liệu → còn nguyên (đã đo: ghi item Keychain, `clearState`, item vẫn còn; file đã mất).
- `launchApp` mặc định `permissions: {all: allow}`.
- iOS hỏi xác nhận khi mở scheme riêng, không xác định được lúc nào.
## Cách xử lý
- Cần "chưa đăng nhập": `stopApp` → `clearKeychain` → `launchApp` (đã kiểm: item mất, file giữ nguyên), hoặc để app xoá token khi khởi động ở chế độ E2E.
- Kiểm trạng thái quyền chưa cấp: `launchApp: {clearState: true, permissions: {all: deny}}`, rồi `setPermissions` + `launchApp` lại.
- `openLink` scheme riêng: thêm `tapOn: {text: "Open", optional: true}` ngay sau (cả app đang chạy lẫn đã tắt đều nhận link).
- Chi tiết: skill flutter-testing → `references/rule-determinism.md`, `tool-maestro-yaml.md`.
