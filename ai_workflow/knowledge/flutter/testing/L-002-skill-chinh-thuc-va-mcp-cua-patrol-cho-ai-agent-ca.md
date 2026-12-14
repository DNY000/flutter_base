---
id: L-002
type: reference
area: flutter/testing
title: Skill chính thức và MCP của Patrol cho AI agent: cái gì, yêu cầu Dart, khi nào KHÔNG nên cài
tags: [patrol, agent-skills, mcp, patrol_mcp]
triggers: [dart run skills, patrol-write-test, patrol-test-architecture, patrol_mcp, npx skills add]
files: []
jira: 
source: https://raw.githubusercontent.com/leancodepl/patrol/master/skills/README.md
verified: official
created: 2026-11-09
updated: 2026-11-09
confidence: medium
status: active
---
## Link
- Skills: https://github.com/leancodepl/patrol/tree/master/skills (README + `patrol-write-test/SKILL.md` đọc ngày 2026-11-09, áp dụng Patrol 4.11.0).
- MCP: https://pub.dev/packages/patrol_mcp (0.2.2 lúc đọc; bản 0.3.0-dev.1 là prerelease). Trang `patrol` trên pub.dev nhắc cả hai.

## Dùng khi nào
Kết luận: **patrol_mcp đáng thử; bộ skill chính thức chỉ cài khi dự án đi đúng kiến trúc của họ.**

- 4 skill: `patrol-setup` (chỉ Android: cấu hình `pubspec`, native Android, test đầu tiên trên emulator), `patrol-write-test` (thứ tự làm việc, quy tắc API/assert, hộp thoại native, quy ước key), `patrol-test-architecture` (bổ sung cho kiến trúc Modules/System/ApiClients, mỗi file một test), `patrol-migrate-from-maestro`.
- Cài: `dart run skills@ get -p patrol -s <skill> --agent claude` cần **Dart ≥ 3.12**; Dart 3.10–3.11 dùng `dart pub global activate skills` rồi `dart pub global run skills get …`; SDK cũ hơn → `npx skills add leancodepl/patrol/skills -s <skill>` (bám `master`, không bám bản `patrol` đang dùng).
- `patrol-write-test` đòi: action viết thẳng trong test (không tạo method), chỉ tìm widget bằng key, assert dồn cuối test, không `patrolSetUp`/`patrolTearDown`, không `flutter test`. Nếu dự án dùng page object, tìm theo chữ l10n (toast không có key), chạy nhiều case trong MỘT phiên (iOS mỗi `patrolTest` là một process app mới, xem G-025) hoặc ghi nhận lỗi từng case rồi đi tiếp thì các quy tắc này MÂU THUẪN → đừng cài nguyên bộ (thêm nguồn quy tắc thứ ba cạnh skill của kit); chỉ nhặt quy tắc hợp: xin quyền bằng `$.platform.mobile.grantPermissionWhenInUse` thay vì tap thủ công, file key sắp theo alphabet và `key` là tham số đầu của widget.
- `patrol_mcp`: MCP cho agent chạy một test, giữ phiên develop, xem log, chụp màn hình và lấy cây native UI. Cài `dart pub add --dev patrol_mcp` + `.mcp.json` (`command: dart`, `args: [run, patrol_mcp]`, `env.PROJECT_ROOT`). Phụ thuộc `patrol_cli ^4.8.0`. Dưới FVM chạy `fvm dart run patrol_mcp` (không FVM có thể lỗi phân giải phiên bản).

## Khi nào quay lại dùng `patrol_mcp` (đã thử dry-run, chưa cài)
Chưa cài trên dự án dùng Flutter 3.32 (Dart 3.8) vì `dart pub add --dev patrol_mcp --dry-run` (quan sát 2026-11-09, `patrol` 4.11.0) cho thấy:
- thêm 18 gói dev, gồm `patrol_cli 4.9.0` (bị khoá thấp hơn `patrol` 4.11.0 → chưa rõ có tương thích), và nâng một gói có sẵn (`win32` 5.10.1 → 5.13.0) nên đổi cả `pubspec.lock`.
- Nếu lỗi do cặp CLI/package lệch, sẽ khó phân biệt với lỗi của chính test.

Quay lại dùng khi MỘT trong các điều sau đúng:
1. Đã nâng Flutter/Dart để `patrol_cli` phân giải được đúng cặp với `patrol` đang dùng (so bảng tương thích trong docs Patrol MCP).
2. Phải debug một case Patrol lặp đi lặp lại và muốn agent tự chạy một test, chụp màn hình, đọc cây native, giữ phiên develop thay cho vòng `patrol test` 2–10 phút.
3. Sau khi thêm, chạy thử trên iOS Simulator và ghi lại kết quả vào mục này (trang chính thức chưa xác nhận iOS Simulator).

Khi cài: làm trên nhánh riêng, chạy `fvm dart run patrol_mcp` nếu dùng FVM, và kiểm `git diff pubspec.lock` trước khi commit. Gỡ: xoá dòng `patrol_mcp` khỏi `pubspec.yaml` rồi `pub get`.

## Còn mở
- Trang `patrol_mcp` không xác nhận rõ iOS Simulator (chỉ nói chọn thiết bị theo thứ tự Android device, emulator, iOS device, iOS simulator) → cần chạy thử trước khi ghi `test`.
- Chưa cài và chạy thử skill nào; nội dung `patrol-setup` và `patrol-test-architecture` chỉ đọc qua trang tổng hợp (một phần), chưa đọc SKILL.md gốc.
