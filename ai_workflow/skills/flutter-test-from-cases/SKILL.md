---
name: flutter-test-from-cases
description: Biến test case của tester (Google Sheet, Excel, Markdown) thành auto test Flutter theo lô nhỏ có cổng – hỏi key (≤ 10/lượt), kiểm header, đánh giá Đạt / Cần làm rõ / Không tự động hóa được; bước thiếu hoặc mơ hồ thì AI tự bổ sung có nguồn (spec, code, memory, app thật) rồi mới hỏi người, kỳ vọng chỉ từ case/spec; tag wip, 3 lần sửa rồi ngắt mạch. Dùng khi tester đưa case sheet ("viết test cho LGN_01..LGN_10").
---

# Từ test case của tester → auto test (làm theo lô, có cổng)

Nguyên tắc: **AI là phụ lái, không lái tự động** – AI đọc code, tìm cái đã có, sinh khung test, chạy và báo; **người quyết nghiệp vụ**, duyệt case và chịu trách nhiệm trước khi commit.
Nền tảng: `flutter-test-case-design` (mục 3 – nguyên tắc môi trường/tài khoản/phiên), `flutter-testing` (chọn tầng: `references/rule-layers.md`, `rule-combine.md`), tổng quan `docs/ai/auto-test-overview.md`. Sau khi viết: `flutter-test-review`.

## 0. Nạp ngữ cảnh (không đọc rộng)
- `CLAUDE.md` của dự án, sổ case `.maestro/TEST_CASES.md` (và sổ Patrol nếu có), tool test dự án ĐANG có (`pubspec.yaml`, `.maestro/`, `patrol_test/`, `integration_test/`).
- **Một tính năng mỗi lượt.** Tìm theo tên màn/route bằng Grep → component thật → test/flow đã có của tính năng đó; không mở cả cây `lib/` hay `test/`. Nhiều tính năng → chia lượt.
- **Tái sử dụng trước khi tạo:** builder dữ liệu, `TestApiServer`/helper, robot, subflow, id, flow đã có. Code app chạy thật, chỉ giả DỮ LIỆU (`flutter-testing` → `references/rule-real-stack.md`); case cần trạng thái lỗi/rỗng → ghi "dữ liệu test" cần và dựng bằng nguồn dữ liệu, không Fake/Mock lớp `lib/`. Không tạo bản sao song song.

## 1. Nhận key – người dùng chọn, AI không tự chọn
1. Hỏi: "Bạn muốn viết case nào? Cho key (cột `ID`, vd. `LGN_02`) hoặc danh sách/khoảng key, tối đa **10 key/lượt**." Người dùng chỉ nêu tên tính năng → liệt kê key của tính năng từ sheet để họ chọn. Chưa có key = chưa làm gì tiếp.
2. Nguồn: người dùng dán (TSV/Markdown), hoặc link Google (đọc qua `dev docs`/connector Google Docs nếu có – chỉ đọc). Dán TSV/Sheet → **xác nhận schema cột trước khi parse và khoá schema cho cả phiên.**
3. **In dòng header rồi mới map cột – không đoán chỉ số cột.** Cột `Priority` chỉ nhận High/Medium/Low; giá trị lạ (`Usability`, `Function`) = lệch cột → DỪNG kiểm tra lại. Không gán priority mặc định khi sheet không có. Bỏ qua dòng nhóm/tiêu đề/dòng trống.
4. Lọc dòng theo key (khớp chính xác, không phân biệt hoa thường). **Không thấy hoặc trùng nhiều dòng → DỪNG và báo**, không đoán.
5. Trích đủ: `ID`, `Title`, `Pre-Condition`, `Step`, `Expected Output`, `Priority`, và cột ghi chú liên quan (`Comment`, `Can Auto`…).

## 2. Cổng đánh giá – chưa đạt thì chưa viết
| Tiêu chí | Đạt khi |
|---|---|
| Tiền điều kiện | nêu rõ vai trò/tài khoản, dữ liệu cần có, màn hình xuất phát |
| Bước | mỗi bước là một hành động cụ thể trên phần tử xác định; không mơ hồ kiểu "nhập dữ liệu hợp lệ" mà không nói giá trị/quy tắc |
| Kết quả mong đợi | kiểm chứng được (thông báo, text, trạng thái, điều hướng, số liệu), đối ứng với bước |
| Nhất quán | số bước khớp kết quả; Title, Step, Expected không mâu thuẫn |
| Phạm vi | một case = một hành vi, không gộp kịch bản không liên quan |
| Khả thi | tự động hóa được (không cần email/SMS thật, thao tác tay, dữ liệu bên thứ ba) **và đã chọn được tầng** (`flutter-testing`: unit/widget/integration/Patrol/Maestro, hoặc thủ công) |
In **bảng** cho từng key: `Đạt` / `Cần làm rõ` / `Không tự động hóa được` + lý do + trích dẫn từ case.
Với case **Cần làm rõ** (bước/dữ liệu/tiền điều kiện thiếu hoặc mơ hồ, `Step` trống, chưa có step Maestro/Patrol phù hợp):
(1) **chạy "Bổ sung bước" TRƯỚC khi hỏi** (`references/complete-steps.md`): tự điền từ case lân cận → spec/AC → memory → code → (khi cần) khám phá app thật, ghi vào `.maestro/CASE_DRAFTS/<Mã>.md`, mỗi thứ có **nhãn nguồn**.
**Bất biến:** AI chỉ bổ sung hành động, dữ liệu, tiền điều kiện, selector, thứ tự thao tác. **Kết quả mong đợi chỉ từ case/spec/AC/design – KHÔNG BAO GIỜ suy ra từ việc app đang hiển thị/làm gì**; nguồn duy nhất là hành vi hiện tại → `[giả định]`, không assert, chờ người xác nhận;
(2) DỪNG ở phần vẫn thiếu nguồn – không đoán, không bịa (không nhãn nguồn thì không ghi); (3) hỏi người **chỉ phần còn lại**, **câu cụ thể**, vd. "LGN_03 bước 3 'nhập các trường khác hợp lệ': gồm trường nào, giá trị mẫu?";
(4) có trả lời mới đánh giá lại; case `Đạt` cùng lượt vẫn viết, không chờ; (5) điều người dùng giải thích thêm ghi vào **comment đầu test** và file nháp, không sửa sheet nếu họ không yêu cầu.
**Step "A / B", "A hoặc B"** (`Save / Save & Close`, `Admin/User`, `Bật hoặc tắt`) = người dùng chọn MỘT. Chọn giá trị đơn giản, ổn định nhất, ghi lựa chọn vào tên step;
**không** viết một test làm cả hai (lưu liên tiếp nhiều lần từng làm test flaky); không đánh `Cần làm rõ` chỉ vì lý do này. Ngoại lệ: luồng chỉ báo lỗi và không đổi dữ liệu.

## 3. Viết (lô ≤ 10 key)
1. **Đối chiếu code trước:** phần tử case cần đã có `Semantics(identifier)`? Chưa (và test dùng id, vd. Maestro) → quy trình có duyệt ở `flutter-testing/references/tool-maestro-selectors.md` mục "Quy trình thêm Semantics(identifier)" – đừng lách bằng text/toạ độ; test Dart thuần dùng `Key` được.
2. **Nối tiếp vào file test hiện có của tính năng** (tìm bằng Grep theo ID/màn); chỉ tạo file mới khi tính năng chưa có hoặc người dùng yêu cầu. Không ghi đè test cũ. Khác arrange/cleanup không phải lý do tách file.
3. **Tên theo vết:** `'<ID>: khi <điều kiện> thì <kết quả>'` (Dart) / `name: '<ID>: …'` (Maestro flow) / `patrolTest('<ID>: …')` – để grep ngược từ sheet. **Không dùng dấu `/`** trong tên (Patrol iOS lỗi, G-025).
4. **Mọi step bổ sung có nhãn nguồn; kỳ vọng chỉ từ case/spec/AC**; mỗi test tự liệt kê bước của nó (lặp bước giữa test chấp nhận được; phần dùng chung → helper/subflow/robot, không rải trong thân test).
5. Gắn tag tạm **`wip`** cho flow Maestro (`tags: [wip]`) và test Patrol (`tags: ['wip']`) mới viết; test Dart chạy theo đường dẫn file nên không cần tag.
   Case có bước AI bổ sung **giữ `wip` (không vào nightly) tới khi người xác nhận**; kỳ vọng `[giả định]` chưa thành assert.
6. Dữ liệu: tên duy nhất theo thời gian, tạo/dọn bằng API hoặc `tearDown` (không dọn ở cuối thân test); tài khoản TEST; chốt chặn URL backend (`flutter-test-case-design` mục 3).
Lô > 10 key: sinh 10 đầu, dừng, báo "Đã xong lô 1 – xem lại hoặc gõ 'tiếp tục'" (tránh cạn ngữ cảnh dẫn tới code lười `// TODO`).

## 4. Review rồi xác minh
1. `flutter-test-review` (lệnh + grep + scorecard) – xuất bảng đánh giá từng ID.
2. Chạy **đúng lô đang viết**: Dart → `dev test run <file>`; Maestro → `dev e2e run --tags wip`; Patrol → `patrol test --tags wip`;
   integration → `flutter test integration_test/<file> -d <id>`. Báo ngay tóm tắt Pass/Fail. Đúng thứ tự và hai bản build: `flutter-testing/references/rule-combine.md` mục 3.
3. **PASS** → chạy lần hai để chắc ổn định. Bước gốc: xoá tag `wip`, thay bằng tag chính thức (`smoke`/`regression`), thêm dòng vào sổ (`TEST_CASES.md`: mã, flow, tag, AC, dữ liệu). Bước AI bổ sung: giữ `wip` tới khi người xác nhận (`complete-steps.md` mục 7). **FAIL** → giữ `wip`.
4. **Vòng sửa tối đa 3 lần** cho test FAIL: phân tích nguyên nhân (id, chờ, dữ liệu, plan sai), sửa, chạy lại đúng lô.
5. **Ngắt mạch:** sau 3 lần vẫn FAIL → DỪNG, báo nguyên nhân gốc, lịch sử 3 lần sửa, ảnh/log (`.devtools/e2e/…`), đề xuất; chờ người dùng duyệt.
6. **Lệch sản phẩm ≠ lỗi test:** FAIL mà ảnh chụp cho thấy giao diện/hành vi thật khác mô tả case (không phải selector/chờ) = app có bug hoặc case đã cũ → **không** tiêu 3 lần sửa; dừng, báo, để người dùng quyết (sửa kỳ vọng hay ghi nhận bug). Giữ test đỏ, không nới assert.
7. Trước khi bàn giao: không còn tag `wip` (trừ case AI bổ sung đang chờ xác nhận – liệt kê riêng), không file bằng chứng/secret lọt vào git (`git status`).

## 5. Ghi nhận trạng thái
Khi cả lô PASS: **hỏi** người dùng "đánh dấu vào cột nào (tên cột trong header) với giá trị gì (vd. `Pass`)?".
Kit **chưa có công cụ ghi về Google Sheet** → AI không ghi; liệt kê key đã PASS (key, test/flow, kết quả hai lần chạy) để người dùng tự cập nhật.
Không bao giờ tự cập nhật sheet khi người dùng chưa chỉ rõ cột và giá trị. Case không tự động được: liệt kê riêng kèm lý do (chỉ có file nháp, không có dòng sổ).
**Sổ `TEST_CASES.md`** (của kit, không phải sheet) có cột tuỳ chọn `Nguồn` (ID case manual), `Bước` (`gốc`|`AI-bổ sung`), `Xác nhận` (`<tên> <ngày>`, người nêu tên mới điền). Case AI bổ sung: xuất **bản case manual đã hoàn thiện** (đúng cột header sheet, phần AI thêm có đánh dấu) cho tester tự dán lại sheet; `dev e2e cases --gaps` liệt kê case còn cần người xem.

## Việc → đọc file nào
| Việc | Đọc |
|---|---|
| Bước/dữ liệu/tiền điều kiện thiếu; chọn công cụ khi Maestro/Patrol chưa làm được; "không tự động hóa được" | `references/complete-steps.md` mục 1–5 |
| File nháp, vòng đời nháp → wip → xác nhận → nightly, bản case đã hoàn thiện | `references/complete-steps.md` mục 6–8 |
| Lời case mơ hồ → màn/widget; thiếu tài khoản/thao tác → ghi, bỏ qua, hỏi gộp, chạy lại | `references/complete-steps.md` mục 9–10 |

## Kiểm tra xong
- [ ] Key do người dùng chọn, ≤ 10; header đã in; không đoán cột. · [ ] Mỗi key có kết luận Đạt / Cần làm rõ / Không tự động hóa được kèm lý do.
- [ ] Case "A / B" chỉ chọn một; không bịa step; kỳ vọng từ case, không từ app. · [ ] Viết nối tiếp, tái sử dụng, tên có `<ID>:`.
- [ ] Bước AI bổ sung có nhãn nguồn + file nháp; kỳ vọng không suy từ app (chỉ app là nguồn → `[giả định]`, không assert). · [ ] Case AI bổ sung còn `wip` tới khi người xác nhận; sổ đủ `Nguồn`/`Bước`/`Xác nhận`; đã xuất bản case đã hoàn thiện.
- [ ] Đã chạy; PASS (bước gốc) đã gỡ `wip` và vào sổ; FAIL ≤ 3 lần sửa rồi báo; lệch sản phẩm đã báo thay vì sửa kỳ vọng. · [ ] Trạng thái chỉ ghi khi có cột + giá trị từ người dùng (hiện: liệt kê để người dùng tự ghi).
