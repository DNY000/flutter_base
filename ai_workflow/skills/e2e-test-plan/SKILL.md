---
name: e2e-test-plan
description: Lập kế hoạch auto test trên máy ảo TỪ CODE trước khi thao tác – đọc luồng (màn hình, điều kiện hiển thị, state, validate, API, điều hướng, quyền/dialog hệ thống), liệt kê điều kiện tiên quyết và dữ liệu test, MÔ PHỎNG từng bước rồi mới chạy; ra E2E_PLAN.md có checkpoint cho /e2e-test. Dùng trước /e2e-test, cho task đổi UI trong /implement-task hoặc dev auto, tái hiện bug UI, hoặc khi flow Maestro hay fail không rõ lý do.
argument-hint: <JIRA-KEY | luồng cần test, vd. "add order">
allowed-tools: Read, Grep, Glob, Write, Bash(dev e2e ids *), Bash(dev memory *), Bash(dev jira show *), Bash(dev task brief *), Bash(git diff *), Bash(git log *), Bash(dev e2e devices *), mcp__maestro__inspect_screen, mcp__maestro__take_screenshot, mcp__maestro__cheat_sheet
---

# Plan auto test: $ARGUMENTS

**Nguyên tắc: hiểu luồng từ code → mô phỏng trên giấy → mới chạm vào máy ảo.** Thử-và-sai trên simulator (tap thử,
fail, mở lại app, tap lại) là cách đắt và dễ flaky nhất. Một lần đọc code đúng chỗ thường tiết kiệm 5–10 lần chạy lại.
Skill này KHÔNG thao tác app (chỉ được `inspect_screen` một lần ở bước 5 để đối chiếu selector).

## 1. Phạm vi – test cái gì bằng e2e
- Nguồn: `.devtools/tasks/<KEY>/ANALYSIS.md` (ưu tiên) / `BRIEF.md` / mô tả bug (bước tái hiện).
- Chỉ đưa vào e2e (Maestro) những gì **cần app thường đã cài / backend thật**: smoke luồng chính, tích hợp API thật, bàn phím,
  render trên thiết bị. Luồng nhiều màn với máy chủ thử → `integration_test`; thao tác native cần điều khiển OS (quyền
  cho phép/từ chối, thông báo, về Home) → Patrol nếu dự án có `patrol_test/`, không thì ghi thủ công. Logic thuần/biên dữ liệu →
  unit/widget test (rẻ hơn, ổn định hơn) – ghi rõ "đã cover bằng test X". Phân tầng: skill flutter-testing.
- Recall: `dev memory search "<luồng/màn hình> e2e maestro"` – flow cũ, selector đã biết, bẫy (G-015…).

## 2. Đọc code theo luồng (ghi `file:line` cho mọi kết luận)
Đi từ điểm vào tới kết quả cuối, ví dụ **"thêm đơn hàng"**:
| Cần tìm | Ở đâu | Câu hỏi phải trả lời |
|---|---|---|
| Điểm vào | route/tab/nút mở màn hình | Vào bằng tab nào, nút nào? Có deep link tới thẳng màn này không? |
| Điều kiện hiển thị | `if (...)` trong `build`, `Visibility`, feature flag/remote config | Nút "Add order" chỉ hiện khi nào (đã đăng nhập? giỏ không rỗng? còn hạn mức trong ngày?) |
| Thành phần form | widget field, loại trường | Bao nhiêu trường, loại gì (text/số/chọn/ảnh/slider), field nào bắt buộc |
| Validate & bật nút | state/provider | Nút Submit disabled khi nào? Lỗi validate hiện ở đâu, text gì (key l10n) |
| Gửi đi | service/repository → API | Endpoint, payload, xử lý lỗi (có `catch` im lặng không → "không phản hồi"), loading |
| Sau khi thành công | navigation/snackbar/refresh | Quay về đâu, hiện gì, danh sách cập nhật thế nào – đây là assert chính |
| Hệ thống & native | quyền camera/ảnh/thông báo, image picker, keyboard | Bước nào là UI native (picker ảnh iOS) → Maestro không tự động ổn định → Patrol nếu dự án có `patrol_test/`, không thì thay thế hoặc ghi thủ công |
| Phụ thuộc thời gian/dữ liệu | timezone, ngày trong tuần, dữ liệu backend dev | Tài khoản TEST cần trạng thái gì; tạo dữ liệu mới có bị trùng/giới hạn theo ngày? |
| Selector | `Key`, `Semantics(identifier:)`, text l10n theo từng ngôn ngữ của app | Phần tử nào có id ổn định; text nào đổi theo ngôn ngữ |

## 3. Mô phỏng (dry-run trên giấy) – bảng bắt buộc
Mỗi bước một dòng; **mọi ô "Dự đoán UI" phải dẫn được tới code**, không đoán. Hai cột khác nhau về nguồn – đừng trộn:
**"Dự đoán UI (code)"** chỉ để chọn selector và thứ tự thao tác; **"Kỳ vọng (nguồn AC/spec)"** là cái được ASSERT, lấy từ AC/SRS/Figma/test case, ghi rõ nguồn (`AC-2`, `SRS §3.1`…).
(Ví dụ minh hoạ – tên file/dòng là giả định, plan thật phải trỏ đúng code dự án.)
| # | Hành động | Code xử lý | Dự đoán UI (code) | Kỳ vọng (nguồn AC/spec) | Selector | Nhánh/rủi ro | Checkpoint |
|---|---|---|---|---|---|---|---|
| 1 | Mở tab Orders | `home_screen.dart:93` | Thấy thẻ Order | — (điều hướng, không assert) | `'(Orders\|Đơn hàng)[\s\S]*'` | thẻ chỉ hiện nếu có dữ liệu | CP1 |
| 2 | Tap "Add order" | `order_card.dart:41` | Mở form, 5 trường | Form có đủ trường bắt buộc (AC-1) | `id: order_add` | nút cần scroll? | CP2 |
| 3 | Gửi đơn hợp lệ | `order_form.dart:120` | Quay về danh sách | Đơn mới nằm đầu danh sách (AC-2) | `id: order_submit` | gửi 2 lần | CP3 |
| … | | | | | | | |
- Dòng KHÔNG có nguồn AC/spec → ghi `[giả định]` ở cột kỳ vọng và **không assert** giá trị đó (chỉ thao tác tới bước kế); hỏi người xác nhận. Suy kỳ vọng từ code/hành vi app đang chạy = chụp lại hành vi hiện tại (pass oan, kể cả khi app sai).
Tự kiểm tra bảng trước khi chạy:
- Bước nào **không dự đoán được** UI → đọc thêm code, không để "chắc sẽ hiện".
- Phần tử ngoài màn hình → thêm `scrollUntilVisible`; bàn phím che nút → bước đóng bàn phím; loading → chờ theo điều kiện
  (`extendedWaitUntil visible`), không `sleep` cố định; toast biến mất nhanh → assert ngay hoặc assert hệ quả (danh sách mới).
- Nhánh dữ liệu (đã đạt hạn mức hôm nay → nút ẩn) → precondition hoặc nhánh `runFlow when visible`.
- Bước native không tự động được → đánh dấu **THỦ CÔNG** + lý do; vẫn test phần còn lại.
- Checkpoint = trạng thái có tên, tới được bằng cách RẺ (tab, back, deep link) – dùng để khôi phục khi một bước lỗi.
- Dữ liệu xấu chỉ e2e bắt được (bàn phím che nút, bản dịch dài hơn `en`, nhập số theo dấu thập phân của locale, mất mạng giữa
  luồng, bấm gửi 2 lần) → chọn dòng áp dụng trong `.claude/skills/flutter-testing/references/rule-hostile-data.md`, thêm bước vào bảng;
  phần widget test đã cover thì không lặp lại.

## 4. Điều kiện tiên quyết & dữ liệu
- Tài khoản: chỉ tài khoản TEST (`E2E_VAR_*`), không dữ liệu thật. Trạng thái cần có (đã login, có dữ liệu mẫu…) và cách
  đạt rẻ nhất: phiên đăng nhập sẵn trên máy ảo > deep link > tạo qua UI. Không gọi API production để seed.
- Dữ liệu tạo mới: giá trị duy nhất (timestamp) để assert đúng bản ghi vừa tạo; ghi cách dọn nếu cần.
- Thiếu điều kiện không tự tạo được (cần quản trị viên cấu hình dữ liệu trước) → ghi rõ, hỏi người dùng / đánh dấu BLOCKED, không đoán.

## 5. Đối chiếu nhanh trước khi chạy (một lần, không thao tác)
- Máy ảo đang mở sẵn đúng màn hình đầu luồng → `inspect_screen` một lần: selector trong plan có thật không, text en hay sv.
  Lệch → **sửa plan**, không thử-sai.
- Nhánh UI khó đoán từ code (điều kiện phức tạp) → viết/chạy widget test nhỏ cho nhánh đó trước (rẻ hơn e2e).
- Selector chỉ có text/toạ độ cho phần tử quan trọng → đề xuất thêm `Semantics(identifier: '<màn_hình>_<phần_tử>')` (sửa `lib/` chỉ khi đang trong task).
  Quy ước tên, mẫu code và bẫy (id + text trên cùng nút, tab `"Tên\nTab n of m"`, list chỉ dựng phần nhìn thấy):
  `.claude/skills/flutter-testing/references/tool-maestro-selectors.md`. Id nào đã có trong code: `dev e2e ids --grep <màn>`.

## 6. Kết quả: `.devtools/tasks/<KEY>/E2E_PLAN.md`
```markdown
# E2E plan <KEY> – <luồng>
## Phạm vi (e2e) / Đã cover bằng unit/widget/integration test / THỦ CÔNG (lý do)
## Điều kiện tiên quyết & dữ liệu (tài khoản, trạng thái, cách đạt, dữ liệu duy nhất)
## Checkpoint (CP1 …: là gì, cách quay lại rẻ nhất)
## Bảng mô phỏng (mục 3)
## Rủi ro flaky & cách xử lý
## Assert cuối (hệ quả nghiệp vụ lấy từ AC/spec, không từ code; không chỉ "không crash")
```
Xong → chạy `/e2e-test <KEY>` (skill đó đọc E2E_PLAN.md). Phát hiện bug ngay khi đọc code (vd. `catch` nuốt lỗi khi submit) →
ghi vào plan + báo người dùng, vẫn test để có bằng chứng.
