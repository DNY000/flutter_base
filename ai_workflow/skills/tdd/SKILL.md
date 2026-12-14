---
name: tdd
description: Viết test trước (red → green) theo lát dọc tại các seam đã thống nhất, và chuẩn "test tốt" dùng chung (test hành vi qua interface public, không tautological, mock chỉ ở biên hệ thống). Dùng khi implement logic mới/sửa bug theo kiểu test-first, chọn seam đặt test, test giòn vỡ mỗi lần refactor hoặc luôn pass.
---

# TDD – vòng red → green tại seam

Skill này là chuẩn để vòng red → green sinh ra test **đáng giữ**. Cú pháp/thư viện test theo skill stack của dự án
(`flutter-testing` hoặc `spring-testing`); skill này quyết định **test cái gì, ở đâu, theo thứ tự nào**.

## Seam: test đặt ở đâu
**Seam** = ranh giới public nơi quan sát được hành vi mà không thò vào bên trong (method public của service/notifier,
endpoint REST, repository qua DB test, widget qua `WidgetTester`). Test chỉ sống ở seam, không bao giờ chạm phần ruột.

- **Thống nhất seam trước khi viết test.** Liệt kê seam sẽ test, mỗi seam 1 dòng: bắt được gì / bỏ sót gì.
  Có người dùng → hỏi xác nhận (đưa kèm đề xuất); không có người (dev auto) → ghi vào ANALYSIS.md mục Test plan rồi làm.
- Ưu tiên seam **có sẵn** và **cao nhất** đủ để bắt lỗi; càng ít seam mới càng tốt.
- Seam phải tái hiện đúng **cách lỗi xảy ra ở nơi gọi** (nhiều caller, chuỗi gọi thật). Seam quá nông → test cho cảm giác an toàn giả.
  Không có seam đúng → đó là một phát hiện: ghi vào báo cáo ("kiến trúc chưa cho khoá lỗi này bằng test"), không cố viết test nông.
- Hình dạng interface/vị trí seam đang là vấn đề → đọc `.claude/skills/improve-architecture/references/deep-modules.md`.

## Luật của vòng lặp
- **Red trước green.** Viết test FAIL trước, chạy, thấy nó đỏ **đúng lý do** (không phải lỗi compile/import). Rồi viết vừa đủ code cho xanh.
- **Mỗi vòng một lát dọc**: một seam, một test, một implementation tối thiểu. Test sau phản ứng với điều vòng trước dạy (tracer bullet).
- Không viết hết test rồi mới code (lát ngang): test lúc đó kiểm hình dạng tưởng tượng, không phải hành vi thật.
- Không thêm code cho test tương lai, không tính năng "để sau này".
- Refactor không nằm trong vòng lặp – để cho bước review (`/verify-task` nếu dự án có, hoặc agent `code-reviewer` của repo).
- Ép test đỏ bằng cách sửa code/fixture → `git diff` để chắc thay đổi đã có hiệu lực trước khi tin kết quả.

## Phản mẫu (reviewer và agent tester đều bắt)
- **Dính implementation**: mock collaborator nội bộ, test method private, assert số lần/thứ tự gọi nội bộ, kiểm qua kênh phụ
  (query DB thay vì gọi lại interface). Dấu hiệu: refactor không đổi hành vi mà test vỡ.
- **Tautological**: giá trị mong đợi tính lại y như code tính (`expect(sum(items), items.fold(...))`), snapshot tạo bằng chính code,
  hằng số so với chính nó → luôn pass, không bao giờ bắt được lỗi. Giá trị mong đợi phải từ nguồn độc lập: literal đã biết đúng,
  ví dụ tính tay, AC/spec.
- **Assert yếu**: chỉ `isNotNull`/"không ném lỗi"/`status 200` khi AC nói về nội dung.
- **Mock thứ mình sở hữu**: chỉ mock/fake ở **biên hệ thống** – HTTP/API ngoài, DB (ưu tiên DB test/Testcontainers), thời gian/random,
  file system, platform channel, push/mail/S3. Không mock class của chính dự án, không mock value object.

Ví dụ tốt/xấu (Dart + Java): [references/good-bad-tests.md](references/good-bad-tests.md).

## Hoàn tất
Mỗi AC có ít nhất một test ở seam đã thống nhất, từng test đã được thấy **đỏ rồi xanh**; seam bị bỏ (và lý do) ghi trong báo cáo.
