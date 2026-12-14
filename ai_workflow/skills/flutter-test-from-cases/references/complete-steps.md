# Bổ sung bước thiếu có căn cứ – AI tự hoàn thiện trước khi hỏi người

Gọi từ `SKILL.md` mục 2: AI tự điền phần còn thiếu **bằng nguồn kiểm chứng được**, ghi vào file nháp, chỉ hỏi người phần không có nguồn. Quy trình này ◻ chưa chạy trên dự án thật.

## 1. Bất biến (không ngoại lệ)
1. AI chỉ bổ sung **hành động, dữ liệu, tiền điều kiện, selector/phần tử, thứ tự thao tác**, và mọi thứ bổ sung đều có nhãn nguồn (mục 6) – không nhãn thì không ghi.
2. **Kết quả mong đợi (Expected) CHỈ lấy từ case/spec/AC/design – KHÔNG BAO GIỜ suy ra từ việc app đang hiển thị hay làm gì.** Assert theo hành vi hiện tại là vòng lặp: test luôn xanh, không bắt được bug.
3. Nguồn duy nhất của một kỳ vọng là hành vi hiện tại của app → ghi `[giả định]`, **không assert tự động**, chờ người xác nhận.
4. App thật lệch case = **báo**, không sửa kỳ vọng cho khớp app, không nới assert (`SKILL.md` mục 4.6).

## 2. Khi nào kích hoạt
Case `Cần làm rõ` vì bước/dữ liệu/tiền điều kiện thiếu hoặc mơ hồ ("nhập dữ liệu hợp lệ"), `Step` trống, hoặc chưa có step Maestro/Patrol làm được việc đó. Thiếu **kỳ vọng** thì không bổ sung được – tìm trong spec/AC hoặc hỏi người.

## 3. Thang nguồn – từ trên xuống, đủ thì dừng
1. **Dòng case + case cùng tính năng** (cùng tiền tố ID: tài khoản, màn xuất phát, cách đăng nhập).
2. **Spec/SRS/AC:** `dev docs search "<màn/tính năng>"` → `dev docs show <ref> --group`; `dev jira show <KEY>` nếu có; AC trong `ANALYSIS.md`.
3. **Memory:** `dev memory search "<màn/lỗi>"`.
4. **Code:** route → màn → widget → validator → API contract → chuỗi l10n. Chuỗi l10n chỉ để chỉ đúng thông báo case/spec **đã nêu**, không quyết định có thông báo hay không.
5. **Khám phá app thật** (nếu dự án có skill `e2e-test-plan` rồi `e2e-test`; tài khoản TEST, backend dev): chỉ để biết **cách thao tác/selector** (`dev e2e ids --live`, dialog chắn, màn kế tiếp), ghi `[live: …]`; không dùng để biết app "nên" hiện gì.
6. **Hỏi người** phần còn lại: câu cụ thể kèm trích dẫn case và giá trị đề xuất ("ok/sửa"), ≤ 10 câu/lượt.

## 4. Cái gì được bổ sung từ đâu
| Loại | Được bổ sung từ | Không được |
|---|---|---|
| Hành động, thứ tự, tiền điều kiện | case lân cận, spec, luồng màn/route guard trong code, memory, live | |
| Dữ liệu | spec/AC, validator/API contract, dữ liệu test dự án đã có (`E2E_VAR_*`, builder) | bịa tài khoản, số tiền, hạn mức, công thức |
| Selector/phần tử | `Semantics(identifier)` trong code, `dev e2e ids --live` | toạ độ, text mong manh |
| **Kết quả mong đợi** | **chỉ case/spec/AC/design, hoặc người xác nhận** | **hành vi app đang chạy, ảnh live, code** |

## 5. Chọn công cụ khi Maestro/Patrol chưa làm được
- Cây quyết định: `flutter-testing/references/rule-layers.md`; khả năng Maestro (✔ đã chạy / ◻ theo docs): `flutter-testing/references/tool-maestro-yaml.md`.
- **Native** (quyền cho phép và từ chối, thông báo, WebView/trình duyệt ngoài, về Home rồi mở lại, bật/tắt mạng) → Patrol, `flutter-testing/references/layer-patrol.md` (chưa có Patrol → hỏi người trước khi thêm). **Luồng nhiều màn với máy chủ thử** → `integration_test`; logic/validate/một màn → unit/widget.
- Thiếu `Semantics(identifier)` → `flutter-testing/references/tool-maestro-selectors.md` mục "Quy trình thêm Semantics(identifier)" (có duyệt), không lách bằng text/toạ độ.
- **Không công cụ nào làm được** (email/SMS thật, thanh toán thật, camera vật lý, dữ liệu bên thứ ba, push thật trên máy ảo) → `Trạng thái: không tự động hóa được` + `Lý do:` + việc người phải kiểm tay. **Không** viết test giả xanh (assert luôn đúng, bỏ bước không làm được, `skip` trần).

## 6. File nháp `.maestro/CASE_DRAFTS/<Mã>.md`
Mỗi case có bước AI bổ sung PHẢI có một file. `<Mã>` = mã dòng trong `TEST_CASES.md` (vd. `E2E-012`); case không có dòng sổ (không tự động hóa được, hoặc tầng Dart/Patrol/integration) dùng ID của tester (vd. `LGN_02`).
```text
Trạng thái: <nháp | chờ xác nhận | đã xác nhận | không tự động hóa được>
## Case gốc
<chép NGUYÊN VĂN từ tester, không sửa>
## Bước đã hoàn thiện
<bảng: Bước | Hành động/Dữ liệu | Nguồn | Độ chắc chắn>
## Kỳ vọng
<mỗi dòng ghi nguồn: case/spec/AC>
## Công cụ & lý do
<Maestro/Patrol/integration_test/widget + vì sao>
## Câu hỏi còn mở
<danh sách đánh số, hoặc "Không có">
```
Không tự động hóa được: thêm dòng `Lý do: …` (mục Công cụ & lý do) và `Việc người phải kiểm tay: …`.
Nhãn nguồn: `[case]`, `[spec: <ref>]`, `[ac: <ref>]`, `[code: file:dòng]`, `[memory: <slug>]`, `[live: <ngày>, ảnh <đường dẫn>]` (chỉ cho CÁCH thao tác/selector), `[giả định]` (CHƯA có nguồn → bắt buộc người xác nhận), `[xác nhận: <tên> <YYYY-MM-DD>]`. Design Figma ghi `[spec: figma <ref>]`. Dòng Kỳ vọng chỉ được mang `[case]`, `[spec]`, `[ac]`, `[xác nhận]` hoặc `[giả định]`. Độ chắc chắn: `cao` (case/spec nêu rõ) · `vừa` (suy từ code/live) · `thấp` (giả định).

Ví dụ:
```text
Trạng thái: chờ xác nhận
## Case gốc
LGN_02 | Đăng nhập thất bại | Pre: có tài khoản | Step: 1. Mở app 2. Nhập thông tin đăng nhập 3. Bấm Đăng nhập | Expected: Hiện thông báo lỗi, ở lại màn Đăng nhập
## Bước đã hoàn thiện
| Bước | Hành động/Dữ liệu | Nguồn | Độ chắc chắn |
|---|---|---|---|
| 1 | Cài mới, mở app → màn Đăng nhập | [case] LGN_01; [code: lib/auth/login_page.dart:31] | cao |
| 2 | Email `${EMAIL}` (tài khoản TEST), mật khẩu sai `Sai-mat-khau-1` (≥ 8 ký tự, qua validator) | [memory: e2e-accounts]; [code: lib/auth/validators.dart:18] | vừa |
| 3 | Bấm `id: login_submit` | [live: 2026-11-13, ảnh .devtools/e2e/20261113-1015/login.png] | cao |
## Kỳ vọng
- Hiện thông báo lỗi "Sai email hoặc mật khẩu" – [case]; [ac: ABC-123 AC-3]
- Ở lại màn Đăng nhập – [case]
- Ô mật khẩu được xoá sau lỗi – [giả định] (app đang làm vậy, case/spec không nói) → KHÔNG assert
## Công cụ & lý do
Maestro, tag `wip`: luồng chính trên app cài sẵn, không bước native.
## Câu hỏi còn mở
1. Sau lỗi, ô mật khẩu có phải xoá không?
```
Sổ `TEST_CASES.md` thêm 3 cột TUỲ CHỌN (đọc theo tên header; thiếu cột = bước "gốc"): `Nguồn` (ID case manual), `Bước` (`gốc` | `AI-bổ sung`), `Xác nhận` (`<tên> <YYYY-MM-DD>`; rỗng = chưa ai xác nhận). Vd. `… | LGN_02 | AI-bổ sung | <tên> 2026-11-14 |`.

## 7. Vòng đời: nháp → wip → xác nhận → nightly
1. Tạo file nháp (`Trạng thái: nháp`), điền bảng bước + nguồn; hỏi người các câu còn mở.
2. Viết test tag `wip`: chỉ assert kỳ vọng `[case]/[spec]/[ac]/[xác nhận]`; dòng `[giả định]` để thành comment `# CHỜ XÁC NHẬN: …`. Test Dart (không có tag, và `dev check` vẫn chạy cả `test/`): dòng đầu thân test là `// AI-BỔ-SUNG: chưa xác nhận – <đường dẫn nháp>`, xoá dòng này CHỈ khi người đã xác nhận (grep `AI-BỔ-SUNG` trước khi bàn giao; `dev e2e cases --gaps` chưa quét test Dart).
3. **2 lần liên tiếp PASS** → `Trạng thái: chờ xác nhận`; đưa người xem bảng bước, dòng `[giả định]`, ảnh chụp. FAIL → `SKILL.md` mục 4.
4. Người xác nhận → `[giả định]` đã duyệt thành `[xác nhận: <tên> <YYYY-MM-DD>]` (tên do người nêu, AI không tự điền), thêm assert tương ứng, chạy lại 2 lần, `Trạng thái: đã xác nhận`. Người bác dòng nào → sửa/bỏ đúng như họ nói; `[giả định]` chưa được duyệt chuyển sang "Câu hỏi còn mở" (đã điền `Xác nhận` thì nháp không còn `[giả định]`).
5. Gỡ `wip`, thay `smoke`/`regression`; thêm/cập nhật dòng sổ (`Nguồn`, `Bước = AI-bổ sung`, `Xác nhận`); chạy `dev e2e lint` và `dev e2e cases --gaps`. Ô `Xác nhận` phải là `<tên người> <YYYY-MM-DD>` do NGƯỜI nêu – `dev e2e lint` WARN khi thiếu ngày/tên hoặc ghi AI/bot (nightly vẫn coi mọi ô không rỗng là đã xác nhận, nên AI tự điền sẽ che mất nhãn cảnh báo).
**Chưa xác nhận → giữ `wip`, KHÔNG vào nightly**, kể cả khi mọi bước đều có nguồn (dữ liệu/thứ tự do AI chọn thay tester). Nightly gắn "[bước AI bổ sung – chưa xác nhận]" cho FAIL/FLAKY loại này (phân biệt "bước AI sai" với "app hỏng").

## 8. Bản case manual đã hoàn thiện (tester tự dán lại sheet)
Kit không ghi được Google Sheet; AI không tự sửa sheet. Cuối lượt xuất MỘT bảng Markdown (hoặc TSV nếu tester dán TSV) với **đúng các cột header của sheet** (`SKILL.md` mục 1.3), mỗi case một dòng: `Pre-Condition`/`Step` đã đủ, phần AI thêm đánh dấu `(AI bổ sung)`; `Expected Output` giữ bản gốc (chỉ đổi khi người xác nhận, kèm `(xác nhận: <tên> <ngày>)`); không thêm cột, ghi chú để ngoài bảng kèm đường dẫn file nháp.

## 9. Case mô tả mơ hồ → đọc code để chỉ đúng màn và widget
Case của tester viết theo lời người dùng ("nút Save", "giá trị mặc định", "tìm khách hàng"). Trước khi coi là `Cần làm rõ`, ánh xạ lời đó sang phần tử thật bằng code (nguồn bậc 4 ở mục 3), không đoán. Quy trình này ◻ chưa chạy trên dự án thật.
1. **Màn:** chuỗi hiển thị trong case → khoá l10n → nơi dùng khoá; hoặc tên màn/route.
2. **Đường đi:** nơi gọi màn đó và điều kiện hiển thị (vai trò, cờ, dữ liệu rỗng) → màn xuất phát thật và màn trung gian mà case không nêu.
3. **Widget:** trong màn, widget nào ứng với lời của case. Nhiều ứng viên (hai nút "Save", "mặc định" là trường nào) → liệt kê hết kèm `file:dòng`.
4. **Nhận diện:** `Semantics(identifier)`/`Key` có sẵn; thiếu thì theo quy trình thêm có duyệt, không tap theo chữ hay toạ độ.
5. **Ghi ánh xạ** vào file nháp (`[code: file:dòng]`) hoặc comment đầu test: `lời case → màn → widget → id`.
6. **Chốt:** đúng một ứng viên → làm. ≥ 2 ứng viên cho test KHÁC nhau → câu hỏi mở (mục 10) kèm các ứng viên. Chỉ chọn thẳng khi các ứng viên cho cùng một test.
Code chỉ cho biết **thao tác**, không cho biết **kỳ vọng** (mục 1.2).

## 10. Chạy theo phiên: thiếu thông tin thì ghi lại, bỏ qua, chạy tiếp, hỏi gộp, chạy lại
Áp dụng khi viết/chạy một nhóm case trong cùng một phiên app (Patrol: `flutter-testing/references/layer-patrol.md` mục 4). Quy trình này ◻ chưa chạy trên dự án thật.
1. Sau mục 3 vẫn thiếu một trong: tài khoản/dữ liệu chưa có; thao tác hoặc giá trị cụ thể cần tìm mà code vẫn cho ≥ 2 hướng; cách làm của case đặc thù (vd. cần tắt app); kỳ vọng mà case không nêu → **không đoán, không dừng phiên để hỏi, không mượn tài khoản khác**.
2. Ghi vào sổ trạng thái `thiếu thông tin` + câu hỏi cụ thể (bước nào, thiếu gì, đã tìm ở đâu `file:dòng`). Chỉ dùng ở sổ/ghi chú, KHÔNG đặt làm `Trạng thái:` của file nháp (`dev e2e cases` coi mọi giá trị bắt đầu bằng "chờ" là "chờ xác nhận"). Chưa viết test thì không viết dựa trên đoán; đã có test mà thiếu dữ liệu lúc chạy → test báo BLOCKED kèm lý do (không im lặng, không `skip` trần).
3. Chạy case kế tiếp. Cuối phiên **hỏi gộp** MỘT danh sách (≤ 10 câu/lượt; mỗi câu: ID, bước bị chặn, thiếu gì, đã tìm ở đâu, đề xuất mặc định "ok/sửa"). Không in mật khẩu/token.
4. Có trả lời → ghi vào comment đầu test và sổ, rồi **chạy lại CHỈ các case đã bỏ** (một phiên, mở app một lần); luật 2 lần ổn định vẫn áp dụng. Vẫn thiếu → quay lại hàng đợi với câu hỏi đã thu hẹp.
5. Khác "không tự động hóa được" (mục 5): `thiếu thông tin` là thiếu **tạm thời** mà người có thể cung cấp. Báo cáo có mục riêng; còn case chờ thì không báo "xong nhóm".

## 11. Giới hạn
- Không bịa dữ liệu/tài khoản; không đoán số tiền, hạn mức, quy tắc nghiệp vụ – thiếu nguồn thì thành câu hỏi mở. Quy tắc trong code cho biết **dữ liệu vào** hợp lệ, không chứng minh quy tắc đó đúng.
- Lô ≤ 10 key; ngắt mạch sau 3 lần sửa (`SKILL.md` mục 4); không sửa "Case gốc"; chỉ khám phá app thật ở máy ảo/backend dev, tài khoản TEST – live khác case thì báo lệch.
