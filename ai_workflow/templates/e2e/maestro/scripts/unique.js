// Giá trị duy nhất cho dữ liệu test (tên bản ghi, email…) để assert đúng bản ghi vừa tạo.
// Dùng:  - runScript: ../scripts/unique.js   rồi   - inputText: "Ghi chú ${output.suffix}"
output.suffix = String(new Date().getTime());
