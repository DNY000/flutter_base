# Phối hợp các tầng test cho MỘT tính năng

Quy định tầng + cây quyết định: `../SKILL.md`. Ví dụ "Đăng nhập"/"Đặt hàng" (mỗi tầng kiểm phần riêng), bảng chọn tầng theo AC, dấu hiệu đặt nhầm tầng, "mỗi MR cần gì": `rule-layers.md`. Lịch chạy (đang code / MR / hằng đêm), flaky, quarantine, gate: `rule-regression.md`. File này chỉ giữ phần chỉ có ở đây: quy trình lên kế hoạch, thứ được dùng chung giữa các tầng, thứ tự chạy với hai bản build.

## 1. Quy trình lên kế hoạch cho một tính năng
1. Liệt kê AC và rủi ro (skill `flutter-test-case-design`). 2. Với mỗi case, chọn **tầng thấp nhất kiểm được** (cây quyết định). 3. Gom thành Test plan (ID · nguồn kỳ vọng · tầng · trạng thái). 4. Xoá trùng: một kịch bản chỉ ở một tầng; phần đã chắc ở tầng thấp không kéo lên.
5. Chọn ai viết: unit/widget/golden → agent `unit-tester` / `widget-tester`; integration/Patrol/Maestro → agent `e2e-tester` (tự chọn tầng) khi dự án có agent này; cả bộ cho một tính năng hoặc test case sheet → `e2e-automation-testing` (nếu có), hoặc làm theo skill `flutter-test-from-cases`.
Cuối cùng kiểm: mỗi AC có ghi tầng, không AC nào ở tầng cao hơn mức cần; mỗi bug fix có test ở tầng thấp nhất.

## 2. Cái gì dùng chung (một nguồn, không nhân bản)
| Dùng chung | Giữa | Quy tắc |
|---|---|---|
| `Semantics(identifier)` | widget · integration · Patrol · Maestro | đặt một lần trong code theo `<màn>_<phần_tử>`; đổi tên = sửa mọi nơi cùng lúc (`dev e2e lint`). Chỉ cần khi dự án có Maestro hoặc muốn một nguồn id; test Dart thuần dùng `Key` được (`tool-maestro-selectors.md`) |
| `test/helpers/` (`TestApiServer`, `pumpApp`), `test/builders/` | unit · widget · integration | một nơi; dữ liệu mẫu + máy chủ thử, không lớp Fake lib/ |
| `buildApp(overrides)` / `main_e2e.dart` | integration · Patrol | tách khởi tạo khỏi `main()` để dựng app THẬT với `baseUrl` của máy chủ thử/API dev |
| `subflows/` | các flow Maestro | đăng nhập, chuyển tab |
| Dữ liệu/tài khoản test | Patrol · Maestro | tài khoản riêng, giá trị duy nhất, tự dọn; chốt chặn URL backend |

## 3. Thứ tự chạy và hai bản build (✔ đã gặp thật)
- **Maestro cần app THƯỜNG** (`dev e2e build`). **Patrol tự build bản kiểm thử** (màn trắng khi không có test) và gỡ app khi xong. **`flutter test integration_test` cũng gỡ app.**
- Thứ tự `dev e2e nightly`: `flutter test` (unit/widget/golden) → mỗi nền tảng: bật máy ảo, build, **Maestro** `smoke,regression` (lỗi chạy lại 1 lần → FLAKY) → build lại → `integration_test/` → **Patrol cuối cùng**. Chạy tay ngược thứ tự → `dev e2e build` lại trước khi chạy Maestro (không thì "Element not found"/"Unknown error").
- Một thiết bị – một lần chạy: hai tiến trình dùng chung máy ảo làm test dừng giữa chừng. Patrol nặng (build đầu ≈ 168 s Android ✔) nên **không** đặt mỗi MR. Chi tiết: `tool-patrol.md` mục 6.

## 4. Khi KHÔNG kéo test lên tầng cao
Flow Maestro 30 bước kiểm chữ chi tiết → hạ xuống widget. Patrol không có bước native nào → chuyển integration. E2E chập chờn do dữ liệu backend đổi → máy chủ thử hoặc tài khoản/dữ liệu test riêng (không thêm `retry`). Không công cụ nào làm được → ghi "cần kiểm tra tay" (skill `verify-task` nếu dự án có).

## Kiểm tra xong
- [ ] Mỗi AC có ghi tầng; không kịch bản trùng giữa integration/Patrol/Maestro. · [ ] Id/helper/builder dùng chung, không nhân bản.
- [ ] Thứ tự chạy đúng (Maestro trước, Patrol cuối) và đã build lại khi cần. · [ ] Điều chưa chạy được ghi rõ.
