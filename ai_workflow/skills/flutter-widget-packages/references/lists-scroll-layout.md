# Package cho widget đặc thù – Danh sách, cuộn, lưới, swipe, kéo-thả, carousel, skeleton, bottom sheet

Tra bằng pub.dev API + trang package, ngày **2026-11-06** (phiên bản/ngày/likes/points **cũ dần** – chạy `python3 .claude/skills/flutter-widget-packages/scripts/pubdev_check.py <tên> [<tên>…]` để cập nhật và so với `.fvmrc` của dự án trước khi chốt).
Cách dùng danh mục: quy trình ở `../SKILL.md`; mục nào ghi "không xác minh" là chưa kiểm chứng được – đừng coi là sự thật.

Quy ước: số liệu lấy từ pub.dev API (`https://pub.dev/api/packages/<pkg>`, `/score`, `/publisher`) cho MỌI package; đối chiếu thêm trang HTML pub.dev cho các package chính (ghi ở "Nguồn"). dl30 = downloads 30 ngày. "verified" = có publisher (domain) trên pub.dev; "không publisher" = uploader chưa verify. Tất cả package dưới đây: MIT/BSD/Apache (trừ ghi chú), Android+iOS+web+desktop, null-safe, tag dart3-compatible, KHÔNG discontinued (trừ khi ghi). Ngày publish tính tuổi đến 2026-11-06.
**Cảnh báo chung (quan trọng):** từ Flutter 3.44/3.47 Material/Cupertino tách thành package `material_ui`/`cupertino_ui` (docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui). Nhiều package vừa ra bản MỚI NHẤT bắt buộc Flutter >=3.44/3.47 + `material_ui` (shimmer 4.0, flutter_slidable 5.x, easy_refresh 4.0, wolt_modal_sheet 0.12, flutter_carousel_widget 4.0...). Dự án chưa lên 3.44/3.47 phải PIN bản cũ (ghi ở từng mục: "pin <3.44"). Dự án đã lên 3.47 mà app còn import `package:flutter/material.dart` thì kiểu public API (ColorScheme, TextTheme…) có thể lệch kiểu – cần migrate hoặc dùng `MaterialUiCompatibilityBridge` (bridge không xử lý được type mismatch).

### 1. Phân trang / infinite scroll
Built-in: `ListView.builder`/`GridView.builder` + `ScrollController`/`NotificationListener` tự bắt gần cuối – đủ cho 1 list đơn giản; KHÔNG có quản lý trạng thái trang/lỗi/retry/chống gọi trùng (kiến thức chung, không fetch docs).
Khuyên dùng: `infinite_scroll_pagination` 5.1.1.
Thay thế: `very_good_infinite_list` 0.9.0 (chỉ 1 widget InfiniteList, nhẹ hơn nhưng cũ hơn).
Số liệu (tra 2026-11-06): infinite_scroll_pagination – v5.1.1, publish 2025-08-28 (~14 tháng, VƯỢT ngưỡng 12 tháng; GitHub commit cuối 2025-10-09, 21 issue mở), verified edsonbueno.com, 4051 likes, 150/160, dl30 511197, MIT, Flutter Favorite (HTML), deps: flutter_staggered_grid_view, sliver_tools, collection, meta; Dart >=3.4.
Số liệu: very_good_infinite_list – v0.9.0, publish 2024-10-22 (~24 tháng), verified verygood.ventures, 309 likes, 150/160, dl30 2133, MIT, Flutter >=3.24, chỉ phụ thuộc flutter.
Lưu ý: API 5.x khác hẳn 4.x (PagingController + PagingListener, có migration guide) – ví dụ cũ trên mạng dùng addPageRequestListener là của 4.x. Wrapper Riverpod bên thứ ba (riverpod_infinite_scroll) bị pin ^4.0.0 theo một nguồn tìm kiếm – KHÔNG xác minh trên pub.dev; nên tự nối PagingController với Riverpod. Tự viết nếu chỉ cần cursor đơn giản 1 list.
Nguồn: https://pub.dev/packages/infinite_scroll_pagination (HTML+API), https://pub.dev/packages/very_good_infinite_list (API), https://github.com/EdsonBueno/infinite_scroll_pagination (GitHub API)

### 2. Pull-to-refresh tuỳ biến
Built-in: `RefreshIndicator` (color, backgroundColor, displacement, edgeOffset, triggerMode, elevation, `.noSpinner`) + `CupertinoSliverRefreshControl` (builder tự vẽ indicator, refreshTriggerPullDistance, onRefresh) – đủ cho ~90% nhu cầu, kể cả indicator iOS tuỳ biến. Không đủ: animation indicator hoàn toàn riêng cho Material, kéo từ cạnh dưới/ngang.
Khuyên dùng: `custom_refresh_indicator` 4.0.2.
Thay thế: `easy_refresh` (header + footer load-more, nhiều kiểu sẵn).
Số liệu: custom_refresh_indicator – v4.0.2, publish 2026-08-18, verified klyta.it, 1068 likes, 160/160, dl30 216753, MIT, deps chỉ flutter+meta (không dính material_ui; Flutter >=1.16), có prerelease 4.1.0-dev.1.
Số liệu: easy_refresh – v4.0.0 (2026-10-03; Flutter >=3.47, deps cupertino_ui+material_ui); pin <3.47: 3.5.1 (2026-06-14, Flutter >=3.10); không publisher, 573 likes, 150/160, dl30 50525, MIT; GitHub push 2026-10-23.
Lưu ý: tránh `pull_to_refresh` 2.0.0 (publish 2021-05-07, không publisher, dù 2835 likes, dl30 170500; repo push cuối 2023-12-17, 171 issue) và các fork/clone (`pull_to_refresh_flutter3` 2.0.2, 2023-09, không publisher; `liquid_pull_to_refresh` 3.0.1, 2022-01). custom_refresh_indicator: trạng thái `complete` bị bỏ qua nếu không đặt completeDuration.
Nguồn: https://pub.dev/packages/custom_refresh_indicator (HTML+API), https://pub.dev/packages/easy_refresh, https://pub.dev/packages/pull_to_refresh (API), https://api.flutter.dev/flutter/material/RefreshIndicator-class.html, https://api.flutter.dev/flutter/cupertino/CupertinoSliverRefreshControl-class.html

### 3. Lưới so le / masonry
Built-in: KHÔNG có masonry; `GridView`/`SliverGrid` chỉ ô cùng kích thước/tỉ lệ (theo trang flutter_staggered_grid_view, MasonryGridView là widget riêng, không phải SliverGridDelegate; việc SDK có SliverMasonry hay không: không xác minh).
Khuyên dùng: `flutter_staggered_grid_view` 0.7.0 (MasonryGridView, StaggeredGrid, AlignedGridView, Quilted/Woven/Staired delegate).
Thay thế: `waterfall_flow` 3.1.1; theo dõi `masonry_kit` 0.4.1 (quá mới).
Số liệu: flutter_staggered_grid_view – stable v0.7.0, publish 2023-07-30 (~40 tháng), verified romainrastel.com, 4776 likes, 140/160, dl30 1513261, MIT; NHƯNG repo đang sống lại: 5 commit gần nhất đều 2026-11-04, prerelease 0.8.0-dev.3 (2026-11-04), 36 issue mở.
Số liệu: waterfall_flow – v3.1.1, publish 2025-01-24 (~21 tháng), verified fluttercandies.com, 233 likes, 140/160, dl30 2293, MIT, deps collection+extended_list_library.
Số liệu: masonry_kit – v0.4.1, publish 2026-11-04, verified jumyn.com, 2 likes, 160/160, dl30 334, MIT, Flutter >=3.24 (chưa đủ độ tin cậy).
Lưu ý: `StaggeredGrid` (ô chiếm nhiều cột) không cuộn, chỉ cho ít item; list dài dùng MasonryGridView. Trang masonry_kit tự nhận flutter_staggered_grid_view có lỗi nhảy khi cuộn ngược (issue #265) – nguồn của đối thủ, KHÔNG xác minh độc lập. infinite_scroll_pagination cũng phụ thuộc gói này. Ưu tiên bản stable 0.7.0 (đã chạy được rộng rãi), chưa dùng dev.
Nguồn: https://pub.dev/packages/flutter_staggered_grid_view (HTML+API), https://github.com/letsar/flutter_staggered_grid_view/commits/master, https://pub.dev/packages/waterfall_flow, https://pub.dev/packages/masonry_kit (API)

### 4. Sticky header trong danh sách; cuộn tới index
Built-in: sticky header = `SliverPersistentHeader(pinned: true)` trong `SliverMainAxisGroup` (docs xác nhận header pinned nằm trong nhóm và rời đi cùng nhóm) – đủ nhưng phải viết delegate (nhiều boilerplate); `SliverPinnedHeader`: trang docs 404 → không xác minh. Cuộn tới index: KHÔNG có sẵn trong ListView (chỉ ensureVisible với item đã build – kiến thức chung, không fetch).
Khuyên dùng: sticky → built-in, hoặc `flutter_sticky_header` nếu muốn bớt boilerplate; scroll-to-index → `super_sliver_list` 0.4.1.
Thay thế: `scrollable_positioned_list` 0.3.8 (phổ biến nhất nhưng repo đã archive).
Số liệu: flutter_sticky_header – v0.11.0, publish 2026-11-03, verified romainrastel.com, 943 likes, 150/160, dl30 315392, MIT, Flutter >=3.32 (pin Flutter 3.27: 0.7.0, 2024-10-14), dep value_layout_builder.
Số liệu: super_sliver_list – v0.4.1, publish 2024-03-26 (~32 tháng), verified matejknopp.com, 301 likes, 150/160, dl30 132864, MIT; repo push 2026-10-09; ListController.jumpToItem/animateToItem kể cả item chưa build.
Số liệu: scrollable_positioned_list – v0.3.8, publish 2023-05-08 (~42 tháng), verified google.dev, 1995 likes, 140/160, dl30 724006, BSD-3; repo google/flutter.widgets ARCHIVED (push cuối 2024-08-08, 258 issue).
Lưu ý: cả 2 package scroll-to-index đều không publish trong 12 tháng. super_sliver_list: extent item chưa build chỉ ước lượng nên scrollbar có thể lệch (cấp estimateExtent). Tránh sticky_headers 0.3.0+2 (2022-05), sticky_grouped_list 3.1.0 (2022-07). Tự viết nếu item cao cố định: `controller.animateTo(index * itemExtent)`.
Nguồn: https://pub.dev/packages/super_sliver_list (HTML+API), https://pub.dev/packages/flutter_sticky_header, https://pub.dev/packages/scrollable_positioned_list, https://github.com/google/flutter.widgets (GitHub API), https://api.flutter.dev/flutter/widgets/SliverMainAxisGroup-class.html, https://api.flutter.dev/flutter/widgets/SliverPersistentHeader-class.html

### 5. Vuốt để hiện hành động
Built-in: `Dismissible` (direction, background/secondaryBackground, confirmDismiss, onUpdate) – CHỈ xoá/dismiss, không có kiểu "mở lộ nút Sửa/Xoá rồi giữ nguyên".
Khuyên dùng: `flutter_slidable` (5.2.0 nếu Flutter >=3.47; pin <3.47: 4.0.3).
Thay thế: `flutter_swipe_action_cell` 3.1.9.
Số liệu: flutter_slidable – v5.2.0, publish 2026-11-01 (5.0.0 chỉ ra 2026-10-31 → còn rất mới), verified romainrastel.com, 6147 likes, 150/160, dl30 845306, MIT, Flutter >=3.47 + material_ui ^1.0.0; 4.0.3 (2025-09-27) Flutter >=3.27; repo push 2026-11-01, 82 issue.
Số liệu: flutter_swipe_action_cell – v3.1.9, publish 2026-07-18, không publisher, 464 likes, 150/160, dl30 32984, Apache-2.0, chỉ dep flutter (không material_ui).
Lưu ý: 5.x là bản breaking (trang HTML: phải dùng material_ui thì action mới theo theme; có migration guide trên GitHub). Nên chờ vài bản vá nếu cần ổn định. Chỉ cần xoá đơn giản thì dùng Dismissible, key duy nhất cho mỗi item.
Nguồn: https://pub.dev/packages/flutter_slidable (HTML+API), https://pub.dev/packages/flutter_swipe_action_cell (API), https://api.flutter.dev/flutter/widgets/Dismissible-class.html

### 6. Kéo-thả sắp xếp danh sách/lưới
Built-in: `ReorderableListView` (onReorderItem – `onReorder` đã deprecated; proxyDecorator; handle mặc định: desktop có tay nắm, mobile nhấn giữ) và `SliverReorderableList` (ReorderableDragStartListener / DelayedDragStart) – đủ cho LIST; không hỗ trợ GRID, không kéo qua nhiều list.
Khuyên dùng (lưới): `flutter_reorderable_grid_view` 5.10.0.
Thay thế: `reorderable_grid` 1.0.13 (API giống ReorderableListView); `drag_and_drop_lists` 0.4.2 (kanban/nhiều list lồng nhau).
Số liệu: flutter_reorderable_grid_view – v5.10.0, publish 2026-11-02, verified karvulf.com, 255 likes, 160/160, dl30 48283, BSD-3, chỉ dep flutter, Flutter >=3.3; repo 10 issue mở.
Số liệu: reorderable_grid – v1.0.13, publish 2026-01-20, verified casvanluijtelaar.com, 136 likes, 150/160, dl30 14898, MIT.
Số liệu: drag_and_drop_lists – v0.4.2, publish 2024-11-26 (~23 tháng), không publisher, 457 likes, 150/160, dl30 21923, BSD-3.
Lưu ý: tránh `implicitly_animated_reorderable_list` (isDiscontinued=true, 2021), `appflowy_board` 0.1.2 (tag license mpl-2.0 + agpl-3.0, không có web – kiểm tra license trước), `reorderables` 0.6.0 (2023-01, không publisher), `great_list_view` (60/160). Mọi item cần Key ổn định; item nặng thì dùng proxyDecorator nhẹ.
Nguồn: https://pub.dev/packages/flutter_reorderable_grid_view, https://pub.dev/packages/reorderable_grid, https://pub.dev/packages/drag_and_drop_lists (API), https://api.flutter.dev/flutter/material/ReorderableListView-class.html, https://api.flutter.dev/flutter/widgets/SliverReorderableList-class.html

### 7. Carousel + chỉ báo trang
Built-in: `PageView` (+`PageController.viewportFraction`, `.builder`, pageSnapping) và `CarouselView` (`.builder`/`.weighted`/`.weightedBuilder`, infinite, itemSnapping, onIndexChanged). KHÔNG có page indicator; autoplay không thấy trong docs → phải tự viết Timer. Version SDK bắt đầu có CarouselView: không xác minh.
Khuyên dùng: built-in PageView/CarouselView + `smooth_page_indicator` 3.0.0 cho chỉ báo.
Thay thế: `carousel_slider` 5.1.2 (khi cần autoplay/infinite/enlargeCenterPage); `flutter_carousel_widget`.
Số liệu: smooth_page_indicator – v3.0.0, publish 2026-08-21, verified codeness.ly, 4131 likes, 160/160, dl30 616821, MIT, chỉ dep flutter, Dart >=3.0 (không ràng buộc material_ui).
Số liệu: carousel_slider – v5.1.2, publish 2026-02-05, verified serenader.me, 6065 likes, 160/160, dl30 1009470, MIT, chỉ dep flutter.
Số liệu: flutter_carousel_widget – v4.0.1, publish 2026-09-29, verified nixrajput.com, 258 likes, 160/160, dl30 48467, MIT, Flutter >=3.47 (pin <3.47: 3.1.1, 2026-07-02).
Lưu ý: SmoothPageIndicator nhận PageController; AnimatedSmoothIndicator chỉ cần activeIndex (nên dùng được với CarouselView qua onIndexChanged – SUY LUẬN, chưa thử). Màu mặc định cố định (không lấy từ ThemeData) → đặt qua effect/SmoothPageIndicatorTheme. carousel_slider: nếu đặt height thì aspectRatio bị bỏ qua; controller là CarouselSliderController. carousel_slider_plus 7.1.2 (2026-05-02, 97 likes) là fork, không cần.
Nguồn: https://pub.dev/packages/smooth_page_indicator (HTML+API), https://pub.dev/packages/carousel_slider (HTML+API), https://pub.dev/packages/flutter_carousel_widget (API), https://api.flutter.dev/flutter/material/CarouselView-class.html, https://api.flutter.dev/flutter/widgets/PageView-class.html

### 8. Thẻ vuốt kiểu Tinder
Built-in: KHÔNG có (chỉ tự dựng bằng GestureDetector + Transform/AnimationController; Dismissible không cho kiểu xếp chồng thẻ).
Khuyên dùng: `flutter_card_swiper` 7.2.0.
Thay thế: `appinio_swiper` 2.1.1.
Số liệu: flutter_card_swiper – v7.2.0, publish 2025-11-02 (~12 tháng, sát ngưỡng; GitHub push 2026-08-20, 32 issue mở), verified ricardodalarme.com, 711 likes, 160/160, dl30 79021, MIT, chỉ dep flutter. 4 hướng vuốt, undo, CardSwiperController (swipe/undo/moveTo), onSwipe trả false để huỷ.
Số liệu: appinio_swiper – v2.1.1, publish 2024-04-15 (~31 tháng), verified appinio.app, 471 likes, 160/160, dl30 8634, MIT.
Lưu ý: tránh `swipe_cards` 2.0.0+1 (2023-01, dl30 98), `card_swiper` 3.0.1 (2023, thực chất là swiper/carousel), `card_stack_swiper` 1.2.0 (2026-09-09, 34 likes, không publisher, cần Flutter >=3.44 – quá mới). Giữ số thẻ hiển thị nhỏ, precache ảnh; nếu chỉ cần 1 thẻ kéo-bỏ thì tự viết.
Nguồn: https://pub.dev/packages/flutter_card_swiper (HTML+API), https://pub.dev/packages/appinio_swiper (API), https://pub.dev/packages/card_stack_swiper (API)

### 9. Skeleton loading / shimmer
Built-in: KHÔNG có widget shimmer/skeleton (tự dựng bằng gradient + AnimationController được, nhưng ShaderMask/Opacity bọc cả subtree lớn = saveLayer, xem (skill `flutter-performance`).
Khuyên dùng: `skeletonizer` 3.0.0 (biến widget thật thành skeleton, không cần viết bản skeleton riêng; pin Flutter <3.31: 1.4.3).
Thay thế: `shimmer` 4.0.0 (pin <3.44: 3.0.0); `shimmer_animation` 2.2.2+1.
Số liệu: skeletonizer – v3.0.0, publish 2026-09-11, verified codeness.ly, 2371 likes, 160/160, dl30 663866, MIT, Flutter >=3.32 (Dart >=3.7); 2.1.x cho Flutter 3.31/3.32 (2.1.1 yêu cầu >=3.31).
Số liệu: shimmer – v4.0.0, publish 2026-08-21, verified hunghd.dev, 5462 likes, 160/160, dl30 1739782, BSD-3, Flutter >=3.44 + material_ui; bản 3.0.0 publish 2023-05-21.
Số liệu: shimmer_animation – v2.2.2+1, publish 2025-11-29, verified madhavbaveja.in, 517 likes, 160/160, dl30 13108, MIT, Dart >=3.4.3.
Lưu ý: skeletonizer cần dữ liệu giả để dựng layout; NetworkImage cần Skeleton.replace; switch animation không hỗ trợ sliver; CustomPainter phải gắn Skeleton.shade; trang KHÔNG nói gì về hiệu năng → đo trên máy thật (profile). shimmer: 1 `Shimmer` bọc cả list placeholder, không mỗi dòng; `enabled:false` khi tải xong để dừng ticker. Tránh skeleton_loader 2.0.0+4 (2021).
Nguồn: https://pub.dev/packages/skeletonizer (HTML+API), https://pub.dev/packages/shimmer (HTML+API), https://pub.dev/packages/shimmer_animation (API)

### 10. Bottom sheet nâng cao / sliding panel / snapping sheet
Built-in: `showModalBottomSheet` (isScrollControlled, enableDrag, showDragHandle, useSafeArea, constraints, sheetAnimationStyle) + `DraggableScrollableSheet` (snap, snapSizes, min/max/initialChildSize, DraggableScrollableController; builder PHẢI dùng scrollController được cấp, không thì sheet không kéo được) – đủ cho đa số; persistent sheet dùng Scaffold.showBottomSheet (không fetch). Không đủ: sheet nhiều trang, tự chuyển dialog trên tablet, stack modal kiểu Cupertino.
Khuyên dùng: built-in; cần luồng nhiều trang → `wolt_modal_sheet` (0.12.0 nếu Flutter >=3.44; pin <3.44: 0.11.0).
Thay thế: `modal_bottom_sheet` 3.0.0 (kiểu iOS, stack); `sheet` 1.0.1 (chưa nên).
Số liệu: wolt_modal_sheet – v0.12.0, publish 2026-10-27, verified wolt.com, 1483 likes, 160/160, dl30 10968, MIT, Flutter >=3.44 + material_ui + cupertino_ui; 0.11.0 publish 2025-02-02 (Flutter >=3.16). HTML: 0.12.0 là bản breaking, app còn dùng flutter/material.dart nên ở 0.11.x.
Số liệu: modal_bottom_sheet – v3.0.0, publish 2024-03-12 (~20 tháng), verified jaimeblasco.com, 3596 likes, 150/160, dl30 318944, MIT, chỉ dep flutter; GitHub push 2026-09-11 nhưng 160 issue mở.
Số liệu: sheet – v1.0.1, publish 2026-07-21, không publisher, 117 likes, 140/160, dl30 14007, MIT; README còn "TBD", không có snap point.
Lưu ý: package panel cũ đều NÊN TRÁNH: sliding_up_panel 2.0.0+1 (publish 2021-04-27, 2893 likes, tag license "unknown", repo push cuối 2024-02, 187 issue), snapping_sheet 3.1.0 (2021-04-22, repo ARCHIVED), sliding_panel_kit 0.4.0 (2026-03-25, 13 likes, tự cảnh báo API chưa ổn định). → Panel kéo có snap = DraggableScrollableSheet trong Stack; cần hơn nữa thì tự viết.
Nguồn: https://pub.dev/packages/wolt_modal_sheet (HTML+API), https://pub.dev/packages/sheet (HTML+API), https://pub.dev/packages/modal_bottom_sheet, https://pub.dev/packages/sliding_up_panel, https://pub.dev/packages/snapping_sheet (API), https://api.flutter.dev/flutter/widgets/DraggableScrollableSheet-class.html, https://api.flutter.dev/flutter/material/showModalBottomSheet.html

### 11. Expandable / accordion; tab bar tuỳ biến; segmented control
Built-in: `ExpansionTile` (controller `ExpansibleController`, expansionAnimationStyle, onExpansionChanged, cần PageStorageKey trong list cuộn) và `Expansible` (headerBuilder/bodyBuilder, widgets library); `TabBar` (indicator, indicatorSize, isScrollable, tabAlignment, splashFactory, labelPadding, dividerColor); `SegmentedButton` (2–5 lựa chọn, multiSelection, emptySelectionAllowed). `CupertinoSlidingSegmentedControl`: không fetch docs. Accordion 1-mở-1-đóng: docs không thấy tuỳ chọn sẵn → tự viết bằng onExpansionChanged + controller (~15 dòng).
Khuyên dùng: built-in cho cả 3 nhóm.
Thay thế (chỉ khi design cần segmented kiểu "pill" trượt): `animated_toggle_switch` 0.8.7; `custom_sliding_segmented_control` 2.0.0 (pin <3.44: 1.8.5).
Số liệu: animated_toggle_switch – v0.8.7, publish 2026-01-09, verified splashbyte.dev, 1014 likes, 160/160, dl30 68917, BSD-3, chỉ dep flutter.
Số liệu: custom_sliding_segmented_control – v2.0.0, publish 2026-09-03, không publisher, 232 likes, 150/160, dl30 61469, MIT, Flutter >=3.44 + cupertino_ui + material_ui; 1.8.5 publish 2025-01-09 (Flutter >=3.0).
Lưu ý: `expandable` 5.0.1 vẫn rất phổ biến (1829 likes, dl30 331354) nhưng publish 2021-03-16, không publisher, repo push cuối 2023-12-05 → bỏ rơi, dùng built-in thay. `accordion` 2.6.0 (2023-09) kéo theo `get` + scroll_to_index → tránh. `animated_segmented_tab_control` 2.2.0 (2026-10-27, lanars.com, 100 likes, Flutter >=3.44; 2.1.0 cần >=3.32) chỉ khi cần tab dạng segmented có animation. Không có package tab bar nào đáng thêm – TabBar tuỳ biến indicator là đủ.
Nguồn: https://pub.dev/packages/animated_toggle_switch (API), https://pub.dev/packages/custom_sliding_segmented_control (API), https://pub.dev/packages/expandable (API), https://api.flutter.dev/flutter/material/ExpansionTile-class.html, https://api.flutter.dev/flutter/widgets/Expansible-class.html, https://api.flutter.dev/flutter/material/TabBar-class.html, https://api.flutter.dev/flutter/material/SegmentedButton-class.html
