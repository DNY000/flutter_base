# Phân tầng test – ví dụ, ranh giới và dấu hiệu đặt nhầm tầng

Bảng quy định gốc (mỗi tầng kiểm gì / không kiểm gì, cây quyết định) nằm ở `../SKILL.md` mục "Phân tầng". File này chỉ thêm ví dụ, bảng chọn tầng theo AC và các ca khó phân biệt. Cách phối hợp tầng cho một tính năng: `rule-combine.md`.
Nguồn: [Flutter – Testing overview](https://docs.flutter.dev/testing/overview) (unit/widget/integration, nhiều unit+widget, vừa đủ integration; `integration_test` không chạm UI native → Patrol), kinh nghiệm kit; Patrol/Maestro đã chạy thật (xem `tool-patrol.md`).

## Ví dụ thứ nhất: "Đăng nhập"
| Tầng | Kiểm gì (và chỉ cái đó) |
|---|---|
| Unit | `LoginCubit`: email sai định dạng → state invalid; API 401 → failure; thành công → lưu token (storage tạm thật); bấm hai lần chỉ gọi API một lần |
| Widget | `LoginScreen`: nút disabled khi ô rỗng; lỗi hiện dưới ô; loading chặn bấm lại; không overflow ở 320×640; chữ lớn |
| Golden | `LoginScreen` sáng/tối, trạng thái lỗi |
| Integration | Đăng nhập đúng → Home → đổi tab → quay lại vẫn giữ state; chưa đăng nhập mở màn cần đăng nhập → bị đưa về Login, sau đăng nhập tới đúng màn |
| Patrol | Sau đăng nhập lần đầu hiện hộp thoại xin quyền thông báo → bấm cho phép; app xuống nền rồi mở lại vẫn đăng nhập; mở link xác thực trong trình duyệt rồi quay lại app |
| Maestro | Smoke: mở app → đăng nhập tài khoản test trên backend dev → thấy Home (tag `smoke`) |

## Ví dụ thứ hai: "Đặt hàng và thanh toán"
| Tầng | Kiểm gì (và chỉ cái đó) |
|---|---|
| Unit | `CartCubit`: thêm/xoá/đổi số lượng → tổng tiền đúng (số lẻ, làm tròn), mã giảm giá hết hạn bị từ chối, giỏ rỗng không cho thanh toán; `OrderRepository`: map JSON đơn hàng, xử lý 409/500/timeout, retry chỉ với request idempotent |
| Widget | `CartScreen`: danh sách rỗng hiện trạng thái rỗng, nút "Thanh toán" disabled khi rỗng, tổng tiền hiển thị theo locale, 100 dòng không overflow; `PaymentSheet`: lỗi thẻ hiện dưới ô, nút loading chặn bấm hai lần |
| Golden | `CartScreen` có dữ liệu / rỗng, sáng / tối; `OrderSummaryCard` chữ dài |
| Integration | Thêm hàng ở màn danh sách → mở giỏ → thay đổi số lượng → sang thanh toán (máy chủ thử) → màn xác nhận → quay lại vẫn thấy giỏ trống; giỏ hàng còn nguyên sau khi tắt-mở app (storage) |
| Patrol | Thanh toán mở trang xác thực ngân hàng trong trình duyệt/WebView rồi quay lại app đúng màn kết quả; bấm một thông báo cục bộ/giả lập "đơn hàng đã giao" mở đúng màn chi tiết; từ chối quyền thông báo thì app vẫn hoạt động |
| Maestro | Smoke: đăng nhập → thêm một sản phẩm → thanh toán bằng tài khoản/thẻ thử trên backend stage → thấy mã đơn (tag `smoke`/`regression`) |

## Ranh giới dễ lẫn
| Cặp | Cách phân |
|---|---|
| **Unit vs Widget** | Chỉ cần gọi hàm và so giá trị/state → unit. Cần vẽ widget để thấy kết quả (chữ, nút disabled, thông báo) → widget. Logic tính toán nằm trong `build()` → tách ra hàm/state để test ở unit, widget chỉ kiểm hiển thị |
| **Widget vs Integration** | Một màn (state THẬT, dữ liệu thử) → widget. Hai màn trở lên phải cùng chạy (điều hướng, kết quả trả về, state dùng chung) → integration |
| **Integration vs Patrol** | Cả hai chạy trong process của app với nguồn dữ liệu thử. Có **bất kỳ** bước nào cần OS (quyền, thông báo, Home, WebView) → Patrol; không thì integration (nhanh, ít cấu hình hơn) |
| **Patrol vs Maestro** | Patrol: cần điều khiển OS **và** cần biết trạng thái bên trong app (đọc `Key`, widget, `Text`), nguồn dữ liệu thử, bản build kiểm thử. Maestro: cần kiểm đúng **app đã cài như người dùng**, backend thật hoặc bản build thật, kịch bản ngắn viết bằng YAML, không muốn sửa native. Đã có flow Maestro ổn → giữ, đừng viết lại bằng Patrol |
| **Maestro vs Integration** | Luồng Flutter thuần với nguồn dữ liệu thử → integration (ổn định hơn). Backend dev/stage thật hoặc kiểm bản cài → Maestro. Không viết cùng kịch bản ở cả hai |

## Chọn tầng cho từng AC / case (ghi vào Test plan của ANALYSIS.md)
| Case | Tầng |
|---|---|
| Quy tắc nghiệp vụ, tính toán, validate, map JSON, xử lý lỗi API, các trạng thái state | Unit |
| Trạng thái màn hình (loading/empty/error/data), nút disable, thông báo lỗi, double tap | Widget |
| Component dùng chung / màn chính đổi giao diện, chữ dài, chữ lớn, dark mode | Golden |
| Luồng nhiều màn phụ thuộc nhau (đăng ký → xác thực → onboarding), điều hướng + truyền kết quả, route guard theo đăng nhập, state sống qua nhiều màn, lưu storage rồi mở lại app | Integration (nguồn dữ liệu thử) |
| Hộp thoại quyền/thông báo hệ thống cần **cả cho phép lẫn từ chối**, bấm thông báo cục bộ/giả lập, app về nền → mở lại, WebView/trình duyệt ngoài, bật-tắt mạng/dark mode, chọn ảnh/camera – **khi dự án đã có Patrol** | Patrol |
| Cùng nhóm trên nhưng dự án **chưa có Patrol** và chỉ cần bấm "Cho phép" đơn giản | Maestro |
| Luồng chính trên app đã cài, backend dev/stage thật, bản build thật, push THẬT (FCM/APNs) mở app (không làm được trên máy ảo thì ghi thủ công) | Maestro |
| Hiệu năng (jank, RAM) | integration + `dev perf` (skill `flutter-performance`) |
Bộ test cố định hằng đêm: `dev e2e nightly` (unit + widget + golden + flow Maestro chạy lại flow lỗi để báo flaky + `integration_test/` + Patrol cuối cùng) – danh sách case ở `.maestro/TEST_CASES.md`.

## Dấu hiệu đặt nhầm tầng
| Dấu hiệu | Nên làm |
|---|---|
| Test widget phải dựng cả Cubit thật + repository thật + gọi mạng | Chuyển phần logic xuống unit (repository + Cubit thật, nguồn dữ liệu thử); widget test vẫn dùng code thật nhưng dữ liệu từ máy chủ thử, không thay lớp bằng fake |
| Test unit phải `import 'package:flutter/material.dart'` / `pumpWidget` | Đó là widget test – đổi tầng (hoặc tách logic ra khỏi UI) |
| Flow Maestro có 30 bước, nhiều nhánh, kiểm chữ chi tiết | Chuyển phần kiểm chi tiết xuống widget/integration; Maestro chỉ giữ đường đi chính (smoke) |
| Test Patrol chỉ tap, nhập chữ, kiểm màn hình – không có bước native nào | Chuyển sang integration_test |
| Cùng một case có ở cả Maestro, Patrol và integration | Giữ ở tầng thấp nhất kiểm được, xoá hai bản còn lại |
| Test E2E chập chờn do dữ liệu backend đổi | Dùng máy chủ thử (integration/Patrol) hoặc tài khoản/dữ liệu test riêng; đừng thêm retry |
| Chạy Maestro ngay sau Patrol mà không cài lại app | Patrol gỡ app và bản build của nó là bản kiểm thử (màn trắng) → cài lại app thường (`dev e2e build`) |

## Mỗi MR cần gì (tóm tắt thực hành)
- **Code logic đổi** → unit. **Màn hình/component đổi** → widget (+ golden nếu là giao diện dùng chung). **Sửa lỗi** → test tái hiện ở tầng thấp nhất.
- **Luồng nhiều màn / điều hướng đổi** → thêm hoặc cập nhật integration.
- **Chạm tới quyền, thông báo, deep link từ ngoài, WebView** → hộp thoại quyền cần cho phép/từ chối, thông báo cục bộ, WebView, về Home rồi mở lại: **Patrol** nếu dự án đã có; chỉ cần bấm "Cho phép" đơn giản (hoặc dự án chưa có Patrol), deep link/push THẬT từ ngoài: **Maestro**; chưa có công cụ nào → ghi vào báo cáo "cần kiểm tra tay" như skill `verify-task` (nếu dự án có) quy định.
- **Đổi luồng chính của người dùng** → cập nhật flow Maestro `smoke`/`regression` tương ứng.

## Kiểm tra xong
- [ ] Mỗi AC trong test plan có ghi tầng; không AC nào nằm ở tầng cao hơn mức cần.
- [ ] Không có kịch bản trùng giữa các tầng cao (integration / Patrol / Maestro).
- [ ] Test Patrol nào cũng có ít nhất một bước native; test Maestro nào cũng chạy trên app thường đã cài.
- [ ] Bug fix có test đỏ-trước-xanh-sau ở tầng thấp nhất.
