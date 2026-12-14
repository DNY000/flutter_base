---
id: G-043
type: gotcha
area: flutter/testing
title: Hive box.put trong testWidgets (fake async) không bao giờ xong → Hive.close() ở tearDownAll treo tới timeout
tags: [hive, testwidgets, fake-async, teardown, timeout, runasync]
triggers: [tearDownAll did not complete, Test timed out after, Hive.close treo, test đạt nhưng tearDownAll không kết thúc]
files: []
jira: 
verified: test
created: 2026-11-18
updated: 2026-11-19
confidence: high
status: active
---

## Triệu chứng
Mọi test trong file đều đạt nhưng `(tearDownAll)` không kết thúc – lệnh test treo tới khi bị timeout BÊN NGOÀI giết (ở dự án gốc: "Test timed out after 12 minutes" / "did not complete"; dev-tools: `TEST_TIMEOUT_MINUTES`, mặc định 30). `tearDownAll` gọi `await Hive.close()`.

## Nguyên nhân
Code app gọi `box.put(...)` (không await, fire-and-forget) trong lúc test `testWidgets` chạy ở FakeAsync zone. Ghi file của Hive là IO thật, callback bị ràng vào fake zone nên không bao giờ chạy → thao tác ghi treo → `Hive.close()` chờ mãi. Setup trong `setUpAll` (zone thật) thì không sao.
Kiểm ở dự án gốc: tạm bỏ lệnh put → test đạt ngay (xảy ra sau khi thêm ghi Hive mỗi request thành công vào lớp gọi API).

## Cách xử lý
- Ưu tiên xem lại code: ghi đĩa sau MỖI request thường không cần – giữ trong bộ nhớ, ghi khi `AppLifecycleState.paused` (cách dự án gốc đã chọn).
- Nếu buộc phải ghi trong luồng đó: test bọc bước gây ghi bằng `await tester.runAsync(() async { ... })` để IO chạy ở zone thật.
- Không nới timeout / bỏ `Hive.close()` để test qua.
- Muốn lộ treo nhanh: giới hạn từ bên ngoài – `TEST_TIMEOUT_MINUTES=2 dev test run`, hoặc `perl -e 'alarm 60; exec @ARGV' flutter test <file>`. KHÔNG dựa vào `flutter test --timeout`: thử `--timeout 20s` vẫn treo quá 90 s (timeout theo từng test không cắt được `tearDownAll`).

## Đã tái hiện (2026-11-19, Flutter 3.47.8, hive 2.2.3, dự án tạm)
`setUpAll` mở box thật (thư mục tạm) · `testWidgets` pump một `MaterialApp` rồi `box.put('k','v')` KHÔNG await · `tearDownAll` gọi `Hive.close()` → test báo `+1` rồi dừng ở `(tearDownAll)`, bị giết sau 90 s. Cùng file nhưng đổi bước put thành `await tester.runAsync(() async { box.put('k','v'); await Future<void>.delayed(const Duration(milliseconds: 50)); })` → xanh, `box.get('k') == 'v'`. Chưa thử Hive 4 / `hive_ce` / isar.
