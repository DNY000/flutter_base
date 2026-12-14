# Maestro flows

- Chạy: `dev-e2e boot ios && dev-e2e build ios && dev-e2e run` (Android: thay `ios` bằng `android`).
- Bộ test cố định hằng đêm: `dev-e2e nightly` (danh sách case: `TEST_CASES.md`, tag `smoke` / `regression` / `quarantine`).
- Chỉ smoke: `dev-e2e run --tags smoke` · một flow: `dev-e2e run .maestro/flows/x.yaml`.
- **`.maestro/` là mã test – commit cùng MR** (qua review, chạy được trên CI, nightly trên bản checkout riêng cũng có flow). Đừng đưa vào `.gitignore`/`.git/info/exclude`.
- Bằng chứng (ảnh, video, log, JUnit): `.devtools/e2e/<thời điểm>/` (không commit).
- Cấu trúc: `flows/` (mỗi file = 1 test case) · `subflows/` (login, chuyển tab… dùng lại bằng `runFlow`) · `scripts/` (JS, vd. `unique.js`).
  Các file `*.disabled` là MẪU – đổi đuôi thành `.yaml` khi dùng và sửa id theo dự án.
- Chọn phần tử: ưu tiên `id:` = `Semantics(identifier: '...')` (Flutter ≥ 3.19, hiện ra là `resource-id` trên cả iOS lẫn Android);
  Maestro **không thấy `Key`**. Text là regex khớp NGUYÊN chuỗi (tab đọc ra `"Tên\nTab n of m"`).
- Xem màn hình đang mở: `dev-e2e ids --live` (gọn) · id có trong code: `dev-e2e ids` · kiểm flow: `dev-e2e lint`.
- Đóng bàn phím: `pressKey: Enter` (`hideKeyboard` lỗi trên iOS với Flutter TextField).
- Biến: `${APP_ID}` tự truyền; biến khác đặt `E2E_VAR_<TÊN>=…` trong `.devtools.env` → dùng `${TÊN}` trong flow.
- Tài liệu: skill `flutter-testing` → `references/tool-maestro-selectors.md` (nhận diện widget), `references/tool-maestro-yaml.md` (viết flow);
  https://docs.maestro.dev/get-started/supported-platform/flutter
