# Bộ test case cố định (chạy hằng đêm: `dev-e2e nightly`)

Mỗi dòng = 1 test case = 1 flow Maestro. Báo cáo nightly ghi kèm **Mã** khi flow lỗi, để biết ngay hỏng case nào.
Cột 1 là mã dạng `ABC-001`, cột 2 là đường dẫn flow (dev-tools đọc 2 cột này; `Nguồn`, `Bước`, `Xác nhận` đọc theo tên cột, có hay không tuỳ ý; cột khác tuỳ ý).
Thêm flow mới: đổi đuôi một file `flows/example_*.yaml.disabled` (hoặc viết mới), thêm 1 dòng vào bảng, rồi `dev-e2e lint`
(báo flow thiếu dòng, dòng trỏ flow không tồn tại, trùng mã, `id:` không có trong `lib/`).

| Mã | Flow | Tag | Kiểm tra gì (AC / yêu cầu) | Dữ liệu cần | Nguồn | Bước | Xác nhận | Ghi chú |
|---|---|---|---|---|---|---|---|---|
| E2E-001 | flows/smoke_app_launch.yaml | smoke, regression | App mở được, không crash | – | – | gốc | – | |

## Bước do AI bổ sung (từ test case manual còn thiếu/mơ hồ)
Ba cột tuỳ chọn (thiếu cột = mọi dòng là bước `gốc`):
- `Nguồn`: ID test case manual (vd. `LGN_02`). `Bước`: `gốc` (đúng như case manual) hoặc `AI-bổ sung` (AI thêm bước còn thiếu).
- `Xác nhận`: `<tên người> <YYYY-MM-DD>` khi người đã đọc và đồng ý các bước AI thêm; rỗng hoặc `–` = chưa xác nhận.
- `AI-bổ sung` → BẮT BUỘC có file nháp `CASE_DRAFTS/<Mã>.md` (lint báo lỗi nếu thiếu). Mỗi điều AI tự suy ra ghi là `[giả định]`;
  người xác nhận xong đổi thành `[xác nhận: …]`. Còn `[giả định]` mà flow đã có tag `smoke`/`regression` → lint cảnh báo:
  giữ tag `wip` (không chạy nightly) cho tới khi có người xác nhận, rồi mới đổi sang `smoke`/`regression`.
- Báo cáo nightly gắn `[bước AI bổ sung – chưa xác nhận]` vào case FAIL/FLAKY chưa xác nhận (phân biệt "bước AI sai" với "app hỏng").
- Case không tự động hóa được: chỉ có nháp (`Trạng thái: không tự động hóa được` + `Lý do: …`), không có dòng trong bảng.
- Xem chỗ cần chú ý: `dev e2e cases --gaps` (bảng đủ: `dev e2e cases`, dữ liệu máy đọc: `--json`).

## Tag
| Tag | Chạy khi nào | Quy tắc |
|---|---|---|
| `smoke` | Mỗi MR (`E2E_IN_CHECK=true`) + hằng đêm | ≤ 5 phút tổng, chỉ luồng chính |
| `regression` | Hằng đêm | Mọi test case cố định – flow smoke cũng gắn `regression` |
| `quarantine` | Không chạy (`E2E_EXCLUDE_TAGS`) | Flow chập chờn đang chờ sửa – ghi lý do + người sửa ở cột Ghi chú, gỡ tag khi PASS ổn định |

## Quy tắc để bộ test chạy ổn định mỗi đêm
- Mỗi flow tự đứng được: bắt đầu bằng `launchApp: {clearState: true}` (hoặc subflow login), không dựa vào flow chạy trước.
- Tài khoản/dữ liệu TEST riêng trên môi trường dev/staging; flow tạo dữ liệu thì dùng giá trị duy nhất (thêm thời gian) hoặc tự dọn.
- Chờ theo điều kiện (`extendedWaitUntil`), không `sleep` cố định; chọn phần tử bằng `id:` (`Semantics(identifier: …)`).
- Đóng bàn phím bằng `pressKey: Enter` (`hideKeyboard` lỗi trên iOS với Flutter). Chi tiết: skill `flutter-testing` → `references/tool-maestro-yaml.md`.
- Flow lỗi được chạy lại 1 lần: pass ở lần 2 = **FLAKY** (vẫn phải sửa gốc), lỗi cả 2 lần = **FAIL**.
  `dev-e2e history` cho thấy flow nào hay hỏng qua các đêm.
