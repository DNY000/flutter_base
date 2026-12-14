# Figma Code Connect với Flutter

Kiểm tra ngày 2026-11-11. ✔ = đã chạy · 📖 = từ tài liệu/mô tả tool · ◻ = chưa chạy với file Figma thật.

## Hiện trạng hỗ trợ
- 📖 README chính thức `github.com/figma/code-connect` liệt kê: template files (cách trình bày snippet không gắn framework), React/React Native, Storybook, HTML (Web Components/Angular/Vue), SwiftUI, Jetpack Compose. **Không nhắc Flutter/Dart**; parser theo framework được ghi là deprecated, template files là hướng còn bảo trì. Tài liệu không xác nhận template files dùng được cho Dart → **không chắc**.
- 📖 Tool Figma MCP `add_code_connect_map`/`send_code_connect_mappings` có tham số `label` với giá trị `Flutter` trong danh sách cho phép, nên ánh xạ đơn giản (node Figma → đường dẫn nguồn + tên component) có thể ghi với nhãn Flutter. ◻ Chưa gọi (tool ghi vào Figma, nằm ngoài `allowed-tools` của skill này) nên chưa biết kết quả, giới hạn gói Figma, hay `get_design_context` có dùng ánh xạ này khi trả hint cho Flutter.
- Không có CLI/cú pháp file `.figma.dart` trong tài liệu chính thức đã đọc → đừng tạo file kiểu đó.

## Dùng nếu người dùng muốn thử (◻)
1. Đọc: `get_code_connect_map` (nodeId + fileKey) xem đã có ánh xạ nào.
2. `get_context_for_code_connect` cho component/component set để lấy property + variant (📖 dành cho việc viết template).
3. Ghi ánh xạ (`add_code_connect_map` với `label: Flutter`, `source` = đường dẫn widget, `componentName`) CHỈ khi người dùng yêu cầu rõ – đây là ghi vào file Figma. Thêm tool vào `allowed-tools` là quyết định của người dùng.

## Thay thế chắc chắn dùng được
Giữ bảng ánh xạ component Figma → widget trong tài liệu của dự án (file do người dùng đặt tên, cạnh các ghi chú AI khác của dự án):
| Component Figma | Widget | File | Ghi chú variant |
|---|---|---|---|
| Button/Primary | `PrimaryButton` | `lib/ui/widgets/primary_button.dart` | size S/M, disabled |
Đọc bảng này trước khi dựng màn (mapping.md: dùng lại widget sẵn có); thêm dòng mỗi khi tạo widget dùng chung mới; lệch variant ghi vào cột ghi chú.
