# Package khuyên dùng cần Flutter MỚI hơn – bảng tương thích

Sinh bằng `scripts/pubdev_check.py` (cờ `FLUTTER_TOO_OLD`) cho 66 package của danh mục, ngày **2026-11-06**. Cột "Flutter tối thiểu" là của bản **mới nhất** lúc tra – dự án ghim Flutter thấp hơn thì:
1. chạy lại `python3 .claude/skills/flutter-widget-packages/scripts/pubdev_check.py <tên> --flutter <bản trong .fvmrc>` (số liệu cũ dần);
2. thêm package bằng `pub add` – pub tự chọn **bản cũ hơn tương thích** với Flutter đang dùng; mở `pubspec.lock` xem bản được chọn, đọc CHANGELOG phần chênh, ghim cận trên nếu cần;
3. không có bản cũ phù hợp → đổi package (cột "Thay thế" ở file reference) hoặc tự viết; **không** nâng Flutter chỉ vì một widget.

| Flutter tối thiểu | Package (bản mới nhất tra 2026-11-06) |
|---|---|
| 3.35 | `gauge_indicator` 0.6.0 · `syncfusion_flutter_charts` 35.1.43 (3.35.1) |
| 3.38 | `toastification` 3.2.2 · `webview_flutter` 4.14.1 · `kalender` 0.33.1 (3.38.1) |
| 3.41 | `flutter_svg` 2.3.2 · `image_picker` 1.2.4 · `printing` 5.15.1 |
| 3.44 | `cached_network_image` 4.0.6 · `chewie` 1.17.4 · `flutter_quill` 11.6.0 · `pinput` 7.0.0 · `video_player` 2.14.1 · `wolt_modal_sheet` 0.12.0 |
| 3.47 | `flex_color_picker` 4.0.0 · `flutter_slidable` 5.2.0 · `google_maps_flutter` 2.19.0 · `image_cropper` 13.0.0 · `lottie` 3.8.2 · `multi_dropdown` 4.0.0 · `pdfrx` 2.12.0 · `phone_form_field` 12.0.1 |

Còn lại (không có trong bảng) chạy được với Flutter 3.32.8 ở bản mới nhất lúc tra: ví dụ `fl_chart`, `table_calendar`, `skeletonizer`, `smooth_page_indicator`, `mobile_scanner`, `qr_flutter`, `just_audio`, `geolocator`, `connectivity_plus`, `flutter_map`.
Nhắc lại: Flutter 3.47 (2026-08) tách Material/Cupertino thành `material_ui`/`cupertino_ui` – nhiều yêu cầu "3.44/3.47" ở trên là do việc này.

## Kiểm tra xong
- [ ] Đã so `.fvmrc` của dự án với cột "Flutter tối thiểu" trước khi đề xuất package; package vượt ngưỡng có phương án (bản cũ / thay thế / tự viết) đã nêu với người dùng.
