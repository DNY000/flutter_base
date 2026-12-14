# Maestro – E2E black-box (tầng 6) – khi nào dùng, quy trình, checklist

Quy định tầng: `../SKILL.md`. Chọn phần tử + bẫy Semantics: `tool-maestro-selectors.md`. Khung flow, bộ lệnh, anti-pattern, quy trình viết flow: `tool-maestro-yaml.md`. App/máy ảo xác định: `rule-determinism.md`.
Nếu dự án có skill `e2e-test-plan` / `e2e-test`: lập kế hoạch từ code → chạy theo plan, khôi phục lỗi, lưu thành test hồi quy.

## Dùng khi nào
App **thường đã cài** như người dùng thật: smoke luồng chính (mở app → đăng nhập → thao tác chính → kết quả), hồi quy luồng quan trọng, **backend dev/stage thật** hoặc bản build thật. **Không** dùng để kiểm logic, case biên, chữ chi tiết (→ unit/widget), luồng nhiều màn với máy chủ thử (→ integration), thao tác native phức tạp lặp lại (→ Patrol). Flow 30 bước nhiều nhánh = sai tầng; Maestro chỉ giữ đường đi chính.

## Hợp đồng định danh (điều quan trọng nhất)
Maestro đọc **cây accessibility**, **không thấy `Key`**: muốn chạm được phải có `Semantics(identifier: '<màn>_<phần_tử>')` (Flutter ≥ 3.19) → `id:`. Quy ước tên, mẫu code, bảng đã kiểm chứng và quy trình thêm id vào `lib/` (có duyệt): `tool-maestro-selectors.md`. Xem id thật: `dev e2e ids --live`; id có trong `lib/` không: `dev e2e lint`.

## Đặt tên, sổ case
`.maestro/flows/<tag>_<luồng>.yaml` (mẫu `smoke_app_launch.yaml`), subflow `.maestro/subflows/<hành_động>.yaml`, script `.maestro/scripts/`. Mỗi flow **tự đứng được**; ghi vào `.maestro/TEST_CASES.md` (mã `E2E-NNN`, đường dẫn flow, tag, AC, dữ liệu cần). Tag: `smoke` (≤ 5 phút tổng), `regression`, `quarantine` (tạm bỏ).

## Quy trình và lệnh
Quy trình viết flow mới (plan → `ids --live` → viết → `lint` → chạy → **PASS ổn định 2 lần liên tiếp** mới thêm vào sổ): `tool-maestro-yaml.md` mục "Quy trình viết một flow mới".
Lệnh: `dev e2e doctor` → `boot [ios|android]` → `build` → `run [flow] [--tags smoke]`; kết quả ở `.devtools/e2e/<thời điểm>/`. Hằng đêm: `dev e2e nightly` (flow lỗi chạy lại 1 lần: qua = FLAKY, vẫn phải sửa; `dev e2e history`).

## Giới hạn đã biết (◻ chưa kiểm chứng)
Android (mọi mục dưới chỉ mới chạy trên iOS Simulator 26.5, Maestro 2.12.0); `addMedia` (lệnh chạy không lỗi nhưng chưa xác nhận ảnh vào thư viện) và `setOrientation` (chạy không lỗi, chưa xác nhận xoay); tắt animation hệ thống iOS; `E2E_HEADLESS_GPU` trên máy không GPU; `--shard-split`/`--shard-all` với nhiều máy ảo thật. Đã chạy thật trên iOS: `clearState` không xoá Keychain (cần `clearKeychain`), deep link scheme riêng (kèm hộp thoại "Open in …?" hiện thất thường → `tapOn: {text: Open, optional: true}`), `setPermissions`/`setLocation`, video khi flow lỗi, `waitForAnimationToEnd`. Gặp mục chưa kiểm chứng thì thử spike nhỏ và ghi kết quả thật, đừng khẳng định.

## Kiểm tra xong
- [ ] Đúng tầng (cần app thường/backend thật); không trùng kịch bản với integration/Patrol. · [ ] Mọi `id:` có `Semantics(identifier)` trong `lib/` (`dev e2e lint` sạch).
- [ ] Không `hideKeyboard`, toạ độ, chờ cố định, không bọc cả flow bằng `retry` (chỉ `retry` một thao tác đã biết lý do chập chờn, `maxRetries` 0–3; docs Maestro gọi bọc cả flow là anti-pattern). · [ ] Assert màn ĐÍCH/hệ quả nghiệp vụ, không chỉ "thao tác xong".
- [ ] PASS 2 lần liên tiếp trên nền tảng cần kiểm; đã thêm vào `TEST_CASES.md` kèm tag.
