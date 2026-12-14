# Figma → Flutter: ánh xạ và ví dụ

## Ánh xạ sang dự án
- Auto layout dọc/ngang → `Column`/`Row` với `spacing`/`SizedBox`; padding → `Padding`/`EdgeInsets`; fill container → `Expanded`/`Flexible`; hug → kích thước tự nhiên.
- Màu → token theme gần nhất của dự án (tìm file theme/colors). Không có token khớp → dùng token gần nhất và **ghi chú lệch** trong báo cáo; chỉ thêm token mới khi người dùng đồng ý.
- Text style → text theme/style chung của dự án; font size theo đơn vị dự án (ví dụ `.sp`).
- Icon/ảnh: dùng asset có sẵn (`assets/icons`, `assets/images`); thiếu thì tải bằng `download_assets` (Figma MCP);
  `dev figma download` chỉ xuất PNG render của node (ảnh tham chiếu hoặc PNG @2x). Đặt đúng thư mục, đăng ký trong `pubspec.yaml`.
  SVG có `<mask>`/`clip-path` hoặc lặp trong list → [svg-icons.md](svg-icons.md).
- Text trong design → key l10n mới (skill `flutter-i18n` nếu dự án có), không hardcode.
- Icon/ảnh bấm được: label + vùng chạm ≥ 48dp (skill `flutter-accessibility` nếu dự án có).
- Motion/prototype → skill `flutter-animation` nếu dự án có.
- Component Figma trùng widget có sẵn (button, header, dialog, chip…) → dùng widget có sẵn, không tạo bản sao.
- Widget đặc thù (biểu đồ, lịch, carousel, skeleton, ô OTP, bản đồ, PDF, rich text…) → skill `flutter-widget-packages` TRƯỚC khi tự vẽ bằng `CustomPaint`:
  built-in → package đã kiểm tra → tự viết; bọc package bằng token của dự án, đừng chép style từ Figma vào API của package.
- Trạng thái design không vẽ (loading/empty/error, text dài, màn hình nhỏ) → tự thiết kế theo skill `flutter-architecture`.

## Ví dụ ◻ (minh hoạ nguyên tắc, chưa chạy)
```dart
// ❌ Chép số từ Figma: màu/size cứng, lệch theme, vỡ dark mode
Container(padding: const EdgeInsets.all(14), color: const Color(0xFF1E88E5),
  child: const Text('Đặt hàng', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)))
// ✅ Token + widget sẵn có của dự án; text qua l10n; spacing theo thang của dự án
PrimaryButton(label: context.l10n.orderPlace, onPressed: onPlace)      // widget nút chung đã có
```

## Kiểm tra lại
- Widget test chạy với kích thước màn hình design (thường 375x812) và màn hình nhỏ (320x640) để bắt overflow; text dài
  (gấp 2–3 lần) và `textScaler` 1.6 (skill `flutter-testing`, `flutter-accessibility`).
- Ảnh thật: chụp màn hình trên máy ảo (skill `e2e-test`) hoặc golden cho component dùng chung, đặt cạnh ảnh Figma,
  so từng vùng: bố cục, khoảng cách, màu, font, icon, trạng thái (pressed/disabled/error).
- Liệt kê khác biệt còn lại so với design (màu, spacing, font) để người dùng kiểm tra trên simulator.
