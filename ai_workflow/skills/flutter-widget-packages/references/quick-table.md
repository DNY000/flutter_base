# Bảng tra nhanh – nhu cầu → built-in / package khuyên dùng

Tra 2026-11-06 (số liệu cũ dần: kiểm lại bằng `scripts/pubdev_check.py`, xem `decision-guide.md` §2). Cột "File" là file chi tiết cùng thư mục `references/` (số liệu, lưu ý, phương án thay thế): `data-calendar`, `lists-scroll-layout`, `media-input-docs-maps`, `feedback-animation-responsive`. Package cần Flutter mới hơn dự án: `flutter-compat.md`.

| Nhu cầu | Built-in đủ? | Khuyên dùng | File |
|---|---|---|---|
| Biểu đồ đường/cột/tròn | không | `fl_chart` (thay: `syncfusion_flutter_charts` – license thương mại) | data-calendar |
| Gauge / progress | progress: có | `gauge_indicator` cho gauge | data-calendar |
| Lịch tháng có sự kiện | chỉ chọn ngày | `table_calendar` | data-calendar |
| Lịch biểu day/week kéo thả | không | `kalender` (cần Flutter ≥ 3.38) | data-calendar |
| Chọn ngày / khoảng ngày | **có** (`showDatePicker`, `showDateRangePicker`) | built-in; inline range: `calendar_date_picker2` | data-calendar |
| Chọn giờ dạng bánh xe | `CupertinoDatePicker` | built-in | data-calendar |
| Timeline / stepper | `Stepper` | `timelines_plus` cho timeline | data-calendar |
| Phân trang vô hạn | cuộn thủ công | `infinite_scroll_pagination` (> 12 tháng – xem cờ) | lists-scroll-layout |
| Pull-to-refresh | **có** (`RefreshIndicator`) | built-in; tuỳ biến sâu: `custom_refresh_indicator` | lists-scroll-layout |
| Lưới masonry | không | `flutter_staggered_grid_view` | lists-scroll-layout |
| Sticky header / cuộn tới index | pinned header: có | `flutter_sticky_header`, `super_sliver_list` | lists-scroll-layout |
| Vuốt hiện hành động | `Dismissible` (chỉ xoá) | `flutter_slidable` (5.x cần Flutter ≥ 3.47, 4.x cho bản cũ) | lists-scroll-layout |
| Kéo-thả sắp xếp | list: **có** (`ReorderableListView`) | lưới: `flutter_reorderable_grid_view` | lists-scroll-layout |
| Carousel + chỉ báo trang | `PageView`/`CarouselView` | `smooth_page_indicator`; autoplay: `carousel_slider` | lists-scroll-layout |
| Thẻ vuốt kiểu Tinder | không | `flutter_card_swiper` | lists-scroll-layout |
| Skeleton / shimmer | không | `skeletonizer` | lists-scroll-layout |
| Bottom sheet nâng cao | **có** (`showModalBottomSheet`, `DraggableScrollableSheet`) | built-in; nhiều trang: `wolt_modal_sheet` | lists-scroll-layout |
| Ảnh mạng có cache | `Image.network` (RAM) | `cached_network_image` (placeholder mờ theo hash do backend sinh: `flutter_blurhash`) | media-input-docs-maps |
| Zoom ảnh / gallery | `InteractiveViewer` | built-in; gallery: `photo_view` | media-input-docs-maps |
| Chọn / cắt / nén ảnh | không | `image_picker`, `image_cropper`, `flutter_image_compress` | media-input-docs-maps |
| Video / audio | không | `video_player` + `chewie`; `just_audio` (phát nền/màn hình khoá: thêm `audio_service`) | media-input-docs-maps |
| Quét / sinh QR | không | `mobile_scanner`; `qr_flutter` | media-input-docs-maps |
| Ô OTP / số điện thoại quốc tế | không | `pinput`; `phone_form_field` | media-input-docs-maps |
| Autocomplete / dropdown tìm kiếm | **có** (`Autocomplete`, `DropdownMenu`) | built-in; nhiều mục: `dropdown_search`; chọn nhiều: `multi_dropdown` | media-input-docs-maps |
| Input mask / chữ ký / màu | `TextInputFormatter` | `mask_text_input_formatter`, `signature`, `flex_color_picker`; rating bar: tự viết (`flutter_rating_bar` > 12 tháng) | media-input-docs-maps |
| Rich text / Markdown / HTML | không | `flutter_quill`; `flutter_markdown_plus` (`flutter_markdown` đã **discontinued**); `flutter_widget_from_html` | media-input-docs-maps |
| PDF xem / tạo | không | `pdfrx`; `pdf` + `printing` | media-input-docs-maps |
| WebView | không | `webview_flutter` | media-input-docs-maps |
| Bản đồ / vị trí | không | `google_maps_flutter` hoặc `flutter_map`; `geolocator`, `geocoding` | media-input-docs-maps |
| Toast / snackbar | `SnackBar`, `MaterialBanner` | built-in; xếp chồng: `toastification` | feedback-animation-responsive |
| Tooltip / popover / menu nổi | `Tooltip`, `MenuAnchor` | built-in; bong bóng có mũi tên: `super_tooltip` | feedback-animation-responsive |
| Onboarding / spotlight tutorial | `PageView` | `showcaseview`; intro: `PageView` + `smooth_page_indicator` | feedback-animation-responsive |
| Hoạt ảnh Lottie / Rive / confetti | implicit animation | `lottie`; `rive`; (`flutter_animate`, `confetti` > 12 tháng) | feedback-animation-responsive |
| SVG, icon pack | không | `flutter_svg` + `vector_graphics_compiler` (biên dịch lúc build); `material_symbols_icons` | feedback-animation-responsive |
| Badge, loading overlay | **có** (`Badge`, `showDialog`) | built-in (cần package overlay: `loader_overlay`, > 12 tháng) | feedback-animation-responsive |
| Responsive layout | **có** (`MediaQuery.sizeOf`, `LayoutBuilder`) | **không cần package** | feedback-animation-responsive |
| Trạng thái mạng / nhắc cập nhật / review | banner có; phát hiện: không | `connectivity_plus` (cần biết có internet thật: `internet_connection_checker_plus`); `upgrader`; `in_app_review` | feedback-animation-responsive |
| Haptic | **có** (`HapticFeedback`) | built-in | feedback-animation-responsive |

## Kiểm tra xong
- [ ] Nhu cầu đã dò ở bảng trên và ở file chi tiết tương ứng trước khi đề xuất package ngoài danh mục
- [ ] Cột "Built-in đủ?" là **có** thì đã dùng built-in, không thêm dependency
