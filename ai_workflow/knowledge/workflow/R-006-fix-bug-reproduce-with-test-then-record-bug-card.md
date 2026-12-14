---
id: R-006
type: recipe
area: workflow
title: Sửa bug: dựng lại từ các bước mô tả bằng test (unit/widget/integration tuỳ loại bug) → thấy ĐỎ → sửa → ghi thẻ bug vào đúng nhóm
tags: [bug, fix-bug, reproduce, test, regression, flutter, memory]
triggers: [sửa bug, tái hiện bug, không tái hiện được, test hồi quy, bug report, steps to reproduce]
confidence: high
status: active
---
## Khi nào dùng
Mọi bug có mô tả "làm A → B → thấy C" (ticket, tester, người dùng). Bug chỉ có ở máy thật/native/prod không dựng được bằng test → bước 4.
Skill `fix-bug` (nếu dự án có) là bản đầy đủ có Jira; mục này là bản gọn dùng cho mọi dự án.

## Các bước
1. **Tìm trước**: `dev-memory search "<dòng lỗi chính>"` (kho dự án + kho chung). Khớp → áp dụng, kiểm lại, đừng phân tích từ đầu.
2. **Viết lại các bước mô tả** thành danh sách đánh số + *mong đợi* vs *thực tế* + môi trường (máy, OS, flavor, dữ liệu). Thiếu bước/dữ liệu
   → hỏi người báo, không đoán.
3. **Chọn loại test rẻ nhất mà vẫn đi qua đúng đường lỗi** (bảng dưới), viết test, chạy và **thấy ĐỎ đúng triệu chứng** người báo
   (đúng thông báo/giá trị sai; đỏ vì lỗi khác = sửa sai). Đặt mã bug trong tên test.
4. **Không dựng được test đỏ** → dừng đọc code đoán mò; dùng skill `debug-root-cause` (máy ảo, replay dữ liệu thật, bisect, vòng có người bấm).
5. **Sửa tối thiểu tại nguyên nhân gốc** (không nuốt lỗi, không `?? default` che null sai) → test XANH → chạy cả bộ test liên quan.
6. **Phân loại và ghi thẻ bug** (mục dưới) – bắt buộc nếu nguyên nhân không hiển nhiên hoặc lỗi có thể lặp ở dự án khác.
7. `dev-memory index` (+ `--global`), `dev-memory lint`. Kho chung: gỡ tên dự án/máy thật trước khi commit.

## Chọn loại test theo bug (cột cuối = nhóm để ghi thẻ)
| Bug | Tái hiện bằng | Nhóm (`--area`) |
|---|---|---|
| Parse/tính toán/dữ liệu sai (`int is not a subtype of double`) | Unit test với JSON thật (đã che PII) | `flutter/bug` |
| `setState` sau dispose, `context` sau `await` | Widget test: pump → thao tác → rời màn → hoàn tất future | `flutter/bug` |
| Overflow, chữ tràn, vỡ layout | Widget test 320×640 + chữ dài + `textScaler` 1.6; `tester.takeException()` phải null | `flutter/layout` |
| Loading mãi, lỗi API không hiện, nút không khoá | Widget test + fake repository trả đúng chuỗi kết quả gây lỗi | `flutter/ui-ux` |
| Sai điều hướng một màn | Widget test với router thật của app | `flutter/ui-ux` |
| Luồng nhiều màn, deep link nội bộ | `integration_test` | `flutter/ui-ux` hoặc `features` |
| Deep link từ ngoài, quyền OS, native view | Patrol/Maestro trên máy ảo | `flutter/testing` |
| Giật/chậm/RAM tăng | Không dùng test chức năng: đo profile mode, `integration_test` timeline summary, so trước/sau | `flutter/performance` |
| Backend sai dữ liệu/transaction/query | `@SpringBootTest`/MockMvc + Testcontainers | `platform` |
| Build/CI/cài đặt lỗi | Lệnh tái hiện + output (script), chạy lại sau sửa | `environment` |

## Thẻ bug (ngắn, ≤ 25 dòng)
```bash
dev-memory new bug "<triệu chứng bằng từ khoá sẽ được search>" --global --area flutter/bug \
  --tags a,b --triggers "<nguyên văn dòng lỗi>" --verified test
```
Điền 5 mục, mỗi mục 1–4 dòng: **Triệu chứng** (nguyên văn lỗi) · **Nguyên nhân gốc** (cơ chế, 1–2 câu) · **Cách sửa** (không chép code dài) ·
**Cách nhận biết lần sau** (test tái hiện: loại + tên file mẫu) · **Đã thử nhưng sai**. `verified: test` vì đã có đỏ→xanh.
Bug riêng dự án (tên màn hình, API riêng) → bỏ `--global --area`, ghi vào `docs/ai/memory/bugs/`. Bẫy môi trường/cấu hình (không phải lỗi code) → `gotcha`.
Có mục cùng chủ đề (`dev-memory search --area flutter/bug "…"`) → thêm biến thể vào mục đó thay vì tạo mới.

## Kiểm tra
- [ ] Test đỏ trước sửa, xanh sau sửa; tên test chứa mã bug.
- [ ] Đã tìm trước khi phân tích và đã ghi thẻ (hoặc ghi lý do không ghi: lỗi vặt, đọc code là biết).
- [ ] Thẻ nằm đúng nhóm, có `triggers` nguyên văn, không chứa tên dự án thật khi ghi `--global`.

## Lỗi hay gặp
- Test chỉ kiểm "không crash" nên xanh cả trước khi sửa → không chứng minh gì; assert đúng triệu chứng.
- Dùng `Future.delayed`/sleep trong test thay vì điều khiển future → test chập chờn.
- Sửa ba lần vẫn đỏ → vấn đề ở thiết kế/seam, không phải thêm một bản vá nữa (xem `debug-root-cause` §5).
