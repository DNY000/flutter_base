# Mẫu kết luận (§6 của debug-root-cause)

Điền đủ các dòng; dòng nào không áp dụng thì ghi "không có" thay vì bỏ trống.

```
Nguyên nhân gốc: <cơ chế, 1–3 câu>
Giả thuyết đúng: #n – dự đoán nào đã được xác nhận bằng probe nào
Vì sao không thấy lỗi: <chỗ nuốt lỗi, nếu có>
Vì sao chỉ xảy ra ở <điều kiện>: <giải thích, hoặc "chưa chứng minh – suy luận từ code">
Vòng phản hồi: <lệnh> (đỏ trước khi sửa) · Repro tối giản: <mô tả/file>
Seam cho test hồi quy: <seam> | KHÔNG có seam đúng – <vì sao, đây là phát hiện về kiến trúc>
Bằng chứng: <file:line, log, test>
Mức chắc chắn: đã chứng minh | suy luận mạnh | giả thuyết
Hướng sửa: <tại nguyên nhân gốc> + <làm lỗi lộ ra cho người dùng>
Chỗ khác cùng pattern: <grep>
```

Kiểm chứng trước khi giao: [ ] "Mức chắc chắn" khớp bằng chứng (chưa chạy probe thì không ghi "đã chứng minh").
