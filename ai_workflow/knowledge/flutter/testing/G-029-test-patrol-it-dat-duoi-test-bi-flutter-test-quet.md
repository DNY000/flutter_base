---
id: G-029
type: gotcha
area: flutter/testing
title: Test Patrol/IT đặt dưới test/ bị flutter test quét nhầm → đỏ LateInitializationError patrolAppService; đặt thư mục riêng ngoài test/
tags: [patrol, integration-test, layout, flutter-test]
triggers: [patrolAppService, LateInitializationError, Field 'patrolAppService' has not been initialized, test_directory]
files: []
jira: 
source: chạy flutter test với file Patrol đặt trong test/ (Patrol 4.11, Flutter 3.32)
verified: test
created: 2026-11-09
updated: 2026-11-09
confidence: medium
status: active
---
## Hiện tượng
Muốn tách ba tầng unit / widget / integration dưới cùng `test/` (vd. `test/patrol_test/`). Sau khi chuyển, `flutter test` (cũng là `dev-test run`, cổng chất lượng, CI) đỏ ở các file Patrol với `LateInitializationError: Field 'patrolAppService' has not been initialized`.

## Nguyên nhân
- `flutter test` không có khái niệm tầng: nó chạy MỌI `*_test.dart` dưới `test/`. File Patrol cần runner của `patrol test` (khởi tạo `patrolAppService` trên máy/simulator) nên chạy trên VM thường là hỏng.
- Loại trừ bằng `@Tags` + `skip` trong `dart_test.yaml` buộc phải gắn tag vào MỌI file Patrol, test vẫn bị nạp, báo "skipped" (không phải đạt), và chưa kiểm chứng `patrol test` có bị cấu hình đó ảnh hưởng không.

## Cách xử lý
- Đặt tầng Patrol Ở GỐC, cùng cấp `test/`, với tên riêng (vd. `it_test/`; kit dùng `patrol_test/`) và khai báo trong `pubspec.yaml`:
  ```yaml
  patrol:
    test_directory: it_test
  ```
- Giữ `test/unit/` và `test/widget/` dưới `test/` (cùng dùng `test/helpers`, `builders`). Mỗi tầng một lệnh chạy riêng (một script gọi `dev-test run test/unit`, `dev-test run test/widget test/helpers`, `patrol test …`).
- Đổi tên thư mục Patrol thì cập nhật: `pubspec.yaml`, `.gitignore` (file tài khoản test, `test_bundle.dart` do Patrol sinh), script chạy, comment trong code; và phía kit dev-tools còn gắn tên cũ ở `E2E_PATROL_DIR` (nightly) và cổng "bug fix phải có test" (`core/test_gate.py`).

## Cách tránh
- Không đặt thư mục có test cần thiết bị/simulator dưới `test/`. Chạy `dev-test run` ngay sau khi di chuyển thư mục để thấy đỏ sớm.
- IDE kéo-thả thư mục dễ làm `test/widget` lọt vào `test/widgets/widget` và vỡ import tương đối: chạy `dart analyze test` sau khi di chuyển.
