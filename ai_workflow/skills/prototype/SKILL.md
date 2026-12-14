---
name: prototype
description: Dựng prototype vứt đi để trả lời MỘT câu hỏi thiết kế – logic/state machine/luật nghiệp vụ có "đúng cảm giác" không (file HTML bấm thử, gửi được cho BA/PO), hoặc UI nên trông thế nào (nhiều biến thể Flutter chuyển qua lại). Dùng khi người dùng muốn thử nhanh trước khi implement thật.
argument-hint: <câu hỏi cần trả lời>
---

# Prototype: $ARGUMENTS

Prototype là **code vứt đi để trả lời một câu hỏi**. Câu hỏi quyết định hình dạng.

## Chọn nhánh
- **"Logic/state/luật nghiệp vụ này có đúng không?"** (trạng thái đơn hàng, quy tắc tính điểm, luồng thanh toán, quyền theo vai trò người dùng) →
  **một file HTML tự chứa**: ô hiển thị state + nút cho từng hành động + các tab kịch bản có hướng dẫn. Gửi cho BA/PO bấm thử được.
- **"Màn hình này nên trông thế nào?"** → **2–4 biến thể UI khác hẳn nhau** trên một màn Flutter, chuyển bằng
  `--dart-define=PROTO_VARIANT=a|b|c` hoặc thanh nút nổi ở đáy màn hình; chạy bằng một lệnh (`fvm flutter run -t lib/prototype/<tên>_main.dart`).
- Mơ hồ và không hỏi được → module backend/logic → nhánh logic; màn hình/widget → nhánh UI; ghi giả định ở đầu prototype.

## Luật chung
1. **Vứt đi từ đầu, đánh dấu rõ**: đặt gần nơi sẽ dùng nhưng tên lộ rõ là prototype (`lib/prototype/…`, `*_prototype.html`);
   theo cấu trúc route/thư mục sẵn có, không bịa cấu trúc mới.
2. **Chạy bằng một lệnh** (UI) hoặc **double-click** (HTML). Không cần suy nghĩ để khởi động.
3. **Không lưu trữ**: state trong bộ nhớ. Câu hỏi chính là về persistence → DB/file tạm tên "PROTOTYPE – xoá được".
4. **Bỏ trau chuốt**: không test, không xử lý lỗi ngoài mức đủ chạy, không abstraction.
5. **Hiện state**: sau mỗi hành động (logic) / mỗi lần đổi biến thể (UI), hiển thị toàn bộ state liên quan.
6. **Không merge prototype vào nhánh chính.** Không dùng API/DB thật, không secret.

## Nhánh logic – file HTML
1. **Nêu câu hỏi** (1 đoạn) hiển thị ở đầu trang.
2. **Tách logic thành module thuần** trong một `<script>`: reducer `(state, action) => state`, state machine (khi "hành động nào hợp lệ lúc này"
   là một phần câu hỏi), hoặc vài hàm thuần. Không chạm DOM – trang gọi vào module, không chiều ngược lại. Module này về sau dịch sang Dart/Java.
3. **Trang**: HTML/CSS/JS thuần, không framework, không server. Nhãn bằng **ngôn ngữ nghiệp vụ** (tiếng Việt, từ trong memory `domain`):
   tiêu đề + câu hỏi → **state hiện tại** (bảng có nhãn, không dump JSON; làm nổi phần vừa đổi) → **nút tự do** (mỗi hành động một nút) →
   **kịch bản có hướng dẫn** (mỗi tab một kịch bản: mô tả, rồi các nút theo thứ tự; bắt đầu kịch bản = reset state). Chọn kịch bản khó:
   đường chính, một ca biên, một thao tác lẽ ra phải bị cấm.
4. Gọn, đẹp vừa đủ: chữ rõ, khoảng trắng rộng, một màu nhấn, không animation.

## Nhánh UI – biến thể Flutter
- Mỗi biến thể khác hẳn về bố cục/tương tác (không chỉ đổi màu). Dùng theme/widget sẵn có của dự án, dữ liệu giả cứng trong file.
- Entry riêng `lib/prototype/<tên>_main.dart`, không đụng router/DI thật. Chụp ảnh từng biến thể (máy ảo: skill `e2e-test` nếu dự án có) để so với Figma.

## Chốt
Đưa file/lệnh cho người dùng. Khoảnh khắc giá trị là "khoan, cái này lẽ ra không được" – đó là lỗi trong *ý tưởng*. Thêm hành động/kịch bản khi được yêu cầu.
Khi đã có câu trả lời:
- Ghi **câu hỏi + kết luận** vào ANALYSIS.md của task (hoặc `/remember` loại `decision` nếu đáng nhớ lâu).
- Logic đã kiểm chứng → chuyển vào code thật (khi implement). Snippet mang quyết định (state machine, schema) có thể dán vào ANALYSIS/SPLIT, ghi "từ prototype".
- Prototype: xoá khỏi working tree, hoặc commit vào nhánh riêng `prototype/<KEY>-<tên>` (không push nếu người dùng chưa muốn) và ghi tên nhánh vào ANALYSIS.md.
