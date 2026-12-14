# Sàn chất lượng UI Flutter (không có Figma)

Đọc trước khi viết UI, soát lại sau khi xong. Ý tưởng từ impeccable (Apache-2.0) và hallmark (MIT), viết lại cho app mobile.

## A. Sàn – không được bỏ qua
1. **Token**: mọi màu, font, cỡ chữ đi qua theme/token (`dev workflow ui-lint` sạch FAIL). Không màu literal ngoài `lib/theme/`.
2. **Vùng chạm & nhãn**: ≥ 48dp (Android) / 44pt (iOS); mọi control có Semantics/tooltip đã dịch; trạng thái không chỉ bằng màu.
3. **Contrast** đạt ở **cả** light và dark (chữ ≥ 4.5:1, icon/viền ≥ 3:1). Dark mode dùng `ColorScheme` dark, không đảo màu, không đen tuyệt đối #000 cho nền lớn.
4. **Đủ trạng thái** cho mỗi control: mặc định · nhấn · focus (bàn phím/switch access) · disabled (vẫn đọc được) · loading (giữ nguyên
   kích thước, nhãn vẫn đọc được) · lỗi (chữ + màu, nói cái gì sai và làm gì tiếp) · thành công (hiện kết quả thật).
   Mỗi màn hình dữ liệu: loading · empty (có hướng dẫn hành động) · error (có Thử lại) · data.
5. **Không vỡ**: `SafeArea`; bàn phím không che ô nhập/nút chính; không overflow ở 320dp, `textScaler` 2.0, bản dịch dài nhất.
6. **Không bịa**: không số liệu, đánh giá sao, testimonial, logo đối tác, "10.000+ người dùng" giả. Dữ liệu mẫu ghi rõ là mẫu.
7. **Chuyển động có lý do** (chỉ hướng, phản hồi, liên tục không gian) và tắt/giảm khi `disableAnimations`; không animate layout nặng mỗi frame.
8. **Theo nền tảng**: vuốt-back iOS và predictive back Android hoạt động; app chạy iOS dùng `.adaptive` (Switch, Slider, dialog,
   indicator) ở chỗ người dùng iOS chờ Cupertino; không trộn bộ icon.
9. **Form**: nhãn luôn hiện (placeholder không thay nhãn; placeholder chỉ ví dụ định dạng); kiểm lỗi khi rời ô, sau đó kiểm khi gõ;
   bàn phím đúng loại (`TextInputType.number`, email…); `textInputAction` chuyển ô tiếp theo.
10. **Một hành động chính mỗi màn hình** – một nút filled; còn lại tonal/outlined/text.

## B. Phản xạ của AI – tránh; dùng thì ghi lý do vào DESIGN.md
| Phản xạ | Thay bằng |
|---|---|
| Gradient tím→xanh, glow neon, glassmorphism khắp nơi | màu phẳng theo hướng đã chốt; hiệu ứng tối đa 1 chỗ có chủ ý |
| Card trong card; mọi thứ là card có bóng | nhóm bằng khoảng cách + divider; card chỉ cho thứ bấm/kéo được như một đơn vị |
| Emoji làm icon; trộn Material + Cupertino + SVG lạ | một bộ icon, cùng nét |
| Mọi màn giống nhau: header to + lưới 2 cột thẻ bo tròn | bố cục theo nội dung: danh sách cho thứ quét nhanh, lưới cho ảnh, form cho nhập |
| Căn giữa mọi thứ | căn trái cho nội dung đọc/quét; căn giữa chỉ cho màn trống/màn chào |
| Nhãn nhỏ CHỮ HOA GIÃN CÁCH ("eyebrow") trên mọi tiêu đề | tiêu đề đủ mạnh tự đứng; nhãn phụ chữ thường, nhỏ hơn một bậc |
| 4–5 màu nhấn, badge/chấm màu trang trí | một màu nhấn; màu chỉ mang nghĩa (trạng thái, lỗi, chọn) |
| Chữ xám nhạt trên nền trắng cho "tinh tế" | chữ phụ dùng `onSurfaceVariant` – vẫn đạt contrast |
| Shimmer/skeleton cho mọi lần tải, kể cả < 300ms | hiện ngay nếu nhanh; skeleton chỉ cho tải lâu có bố cục biết trước |
| Toast "Thành công!" sau mỗi thao tác | kết quả tự nói (mục mới xuất hiện, nút đổi trạng thái); toast cho thứ người dùng không thấy |
| Bottom sheet/dialog cho việc làm inline được | sửa tại chỗ; dialog cho xác nhận phá huỷ |
| Onboarding 3–4 slide minh hoạ chung chung | vào thẳng giá trị; giải thích tại chỗ lúc cần (empty state, tooltip lần đầu) |
| Số to + mũi tên ↑ xanh "+12%" không ngữ cảnh | số kèm khoảng thời gian/so với gì |
| Bóng đổ đậm, bo góc lớn khác nhau trên mỗi widget | 1–2 bán kính, độ nổi bằng tầng màu surface |

## C. Câu hỏi soát cuối
- Bỏ màu nhấn đi, thứ bậc thông tin còn rõ không? (Nếu không → thứ bậc đang dựa vào màu, sửa cỡ/độ đậm/khoảng cách.)
- Che tên app đi, màn hình này có thể là của bất kỳ app nào không? (Nếu có → chưa có hướng; quay lại DESIGN.md §Hướng.)
- Người dùng một tay, ngón cái: hành động chính có trong tầm với (nửa dưới màn hình) không?
