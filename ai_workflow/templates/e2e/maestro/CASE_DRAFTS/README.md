# Nháp bước test case (`CASE_DRAFTS/<Mã>.md`)

Mỗi file = 1 test case có bước do AI bổ sung, hoặc 1 case không tự động hóa được. Tên file = mã trong `TEST_CASES.md` (vd. `ABC-001.md`); case không có dòng trong sổ (không tự động hóa được, hoặc làm ở tầng Dart/Patrol/integration) dùng ID của tester (vd. `LGN_09.md`).
Công cụ chỉ đọc các dòng sau (phần còn lại – bảng bước, ghi chú – viết tự do):
- `Trạng thái: nháp | chờ xác nhận | đã xác nhận | không tự động hóa được` (thiếu dòng = `nháp`).
- `Lý do: …` – bắt buộc khi `không tự động hóa được` (case này chỉ có nháp, không có dòng trong bảng).
- Mỗi điều AI tự suy ra ghi `[giả định]`; người xác nhận xong đổi thành `[xác nhận: tên người YYYY-MM-DD]`.
Còn `[giả định]` thì cột `Xác nhận` của `TEST_CASES.md` phải để trống và flow giữ tag `wip`. Xem tình trạng: `dev e2e cases --gaps`.
