# Package cho widget đặc thù – Biểu đồ, gauge, lịch, ngày giờ, timeline, stepper

Tra bằng pub.dev API + trang package, ngày **2026-11-06** (phiên bản/ngày/likes/points **cũ dần** – chạy `python3 .claude/skills/flutter-widget-packages/scripts/pubdev_check.py <tên> [<tên>…]` để cập nhật và so với `.fvmrc` của dự án trước khi chốt).
Cách dùng danh mục: quy trình ở `../SKILL.md`; mục nào ghi "không xác minh" là chưa kiểm chứng được – đừng coi là sự thật.

Quy ước nguồn: "API" = https://pub.dev/api/packages/<tên> ; "score" = https://pub.dev/api/packages/<tên>/score ; "trang" = https://pub.dev/packages/<tên>. Mọi số liệu lấy từ các URL này (publish = trường latest.published; pub points = grantedPoints/maxPoints; likes = likeCount). "Publisher" = tag `publisher:` trong score (verified); không có tag = "unverified uploader". Không package nào có tag `is:discontinued`, trừ khi ghi khác. Tất cả package dưới đây có tag: Android, iOS, Windows, Linux, macOS, Web, null-safe, dart3-compatible, wasm-ready (nên cột "nền tảng" bỏ qua, trừ khi ghi khác).

Ghi chú chung 1 – Material tách gói: Flutter 3.47 (ra 2026-08-12) tách Material/Cupertino thành `material_ui` / `cupertino_ui` (publisher flutter.dev, v1.10.0 khi tra). Import cũ `package:flutter/material.dart` vẫn chạy ở 3.47, deprecate chính thức dự kiến bản stable mùa thu (tháng 11); có lệnh dart fix với mã migrate_design_widgets và `MaterialUiCompatibilityBridge` cho package bên thứ ba còn import cũ. "Built-in" bên dưới (showDatePicker, Stepper...) nay nằm ở `material_ui`. Nguồn: https://flutter.dev/blog/whats-new-in-flutter-3-47 , https://pub.dev/packages/material_ui , https://pub.dev/packages/material_ui/changelog .
Ghi chú chung 2 – Syncfusion: pub.dev ghi license "unknown"; README/mục License: dùng được qua Community License khi doanh thu < 1 triệu USD/năm VÀ < 5 developer, ngoài ra phải mua license thương mại ("Under no circumstances can you use this product without ... either a Community License or a commercial license"). Nguồn: https://pub.dev/packages/syncfusion_flutter_charts/license . Điều khoản đầy đủ (PDF syncfusion_license.pdf) KHÔNG đọc – không xác minh.

### 1. Biểu đồ đường/cột/tròn
Built-in: Không có widget chart. Chỉ có CustomPaint (tự vẽ).
Khuyên dùng: fl_chart (line, bar, pie, scatter, radar, candlestick theo GitHub README).
Thay thế: syncfusion_flutter_charts (nhiều loại chart, đầy đủ nhất, nhưng license thương mại); graphic (kiểu Grammar of Graphics, API khác hẳn).
Số liệu (tra 2026-11-06):
- fl_chart 1.3.0 | publish 2026-10-21 | publisher flchart.dev (verified) | 7204 likes | 160/160 | MIT | SDK dart >=3.6.2, flutter >=3.27.4 | deps: equatable, vector_math
- syncfusion_flutter_charts 35.1.43 | 2026-11-03 | syncfusion.com (verified) | 3642 | 150/160 | license unknown (Community/commercial) | dart ^3.7.0, flutter >=3.35.1
- graphic 2.7.0 | 2026-02-25 | unverified uploader | 904 | 160/160 | MIT | dart >=2.13 | deps: collection, vector_math, path_drawing
Lưu ý: fl_chart 1.0.0 đã bỏ `tooltipRoundedRadius` (dùng `tooltipBorderRadius`) và nâng Flutter tối thiểu 3.27.4; 1.1.0 đổi `borderSide` của BarChartRodStackItem thành tham số named (breaking trong bản minor) -> pin version, đọc changelog khi nâng. Repo fl_chart có 367 issue mở (GitHub). README không nêu giới hạn hiệu năng; chưa đo – với hàng nghìn điểm dữ liệu nên tự đo trong profile mode. Chart là CustomPaint nên hạn chế bọc Opacity/ShaderMask lớn quanh chart (skill `flutter-performance`). Syncfusion: xem ghi chú chung 2.
Tự viết khi: chỉ cần sparkline/thanh đơn giản vài phần tử (CustomPaint hoặc Container theo tỉ lệ) – không đáng thêm dependency.
Nguồn: https://pub.dev/packages/fl_chart , https://pub.dev/api/packages/fl_chart , https://pub.dev/api/packages/fl_chart/score , https://pub.dev/packages/fl_chart/changelog , https://github.com/imaNNeo/fl_chart , https://pub.dev/api/packages/syncfusion_flutter_charts(+/score) , https://pub.dev/api/packages/graphic(+/score)

### 2. Gauge / progress tròn / thanh phần trăm
Built-in: CircularProgressIndicator và LinearProgressIndicator (material) – đủ cho progress tròn/thanh thường (value non-null = determinate); chữ % ở giữa tự xếp bằng Stack + Text. KHÔNG có gauge hình đồng hồ/cung.
Khuyên dùng: built-in cho progress; gauge_indicator cho gauge/radial (AnimatedRadialGauge, GaugeAxis: pointer, progress bar, zones, gradient, label).
Thay thế: syncfusion_flutter_gauges (radial + linear, license thương mại); percent_indicator (rất phổ biến nhưng KHÔNG đạt tiêu chí 12 tháng – xem dưới).
Số liệu (tra 2026-11-06):
- gauge_indicator 0.6.0 | 2026-05-27 | klyta.it (verified) | 217 | 160/160 | MIT | dart >=3.9.0, flutter >=3.35.0 | deps: chỉ flutter
- syncfusion_flutter_gauges 35.1.43 | 2026-11-03 | syncfusion.com (verified) | 1155 | 150/160 | license unknown (Community/commercial) | dart ^3.7.0, flutter >=3.35.1
- percent_indicator 4.2.5 | 2025-04-08 (~19 tháng trước) | diegoveloper.com (verified) | 2784 | 140/160 | BSD-2-Clause | dart >=2.12 | 758k tải/30 ngày
Lưu ý: gauge_indicator còn 0.x (API có thể đổi giữa các bản; README không nêu cảnh báo, đây là suy ra từ số phiên bản), ít dùng (21.7k tải/30 ngày). percent_indicator lâu không publish nhưng vẫn phổ biến: chỉ dùng nếu chấp nhận rủi ro bảo trì; sleek_circular_slider (2.1.0, 2025-05-31, 1383 likes, 150/160) cũng quá 12 tháng nên không đề xuất. Gauge nhiều vòng lặp hoặc animation liên tục: bọc RepaintBoundary và đo.
Tự viết khi: progress dạng vòng/thanh đơn giản có style riêng -> CustomPainter ~40 dòng (drawArc) hoặc TweenAnimationBuilder + built-in, rẻ hơn thêm package.
Nguồn: https://api.flutter.dev/flutter/material/ProgressIndicator-class.html , https://pub.dev/packages/gauge_indicator , https://pub.dev/api/packages/gauge_indicator(+/score) , https://pub.dev/api/packages/syncfusion_flutter_gauges(+/score) , https://pub.dev/api/packages/percent_indicator(+/score) , https://pub.dev/api/packages/sleek_circular_slider(+/score)

### 3. Lịch tháng có đánh dấu sự kiện
Built-in: CalendarDatePicker (lưới 1 tháng, chọn ngày, selectableDayPredicate) – KHÔNG có đánh dấu sự kiện/marker; chỉ đủ khi chỉ cần chọn ngày.
Khuyên dùng: table_calendar (eventLoader trả list sự kiện theo ngày, range selection, format month/2 tuần/tuần, locale qua intl, CalendarBuilders để tuỳ biến).
Thay thế: kalender (month view, xem mục 4) ; syncfusion_flutter_calendar (month view, license thương mại).
Số liệu (tra 2026-11-06):
- table_calendar 3.3.0 | 2026-10-01 | unverified uploader | 3323 | 160/160 | Apache-2.0 | dart >=3.0.0 | deps: intl, simple_gesture_detector | 766k tải/30 ngày
Lưu ý: không có publisher verified (điểm trừ so với tiêu chí) nhưng publish gần, 160/160. Phải lưu `focusedDay` từ onPageChanged (truyền hằng số sẽ reset lịch khi rebuild); text nút format không tự dịch (truyền availableCalendarFormats hoặc formatButtonVisible: false); eventLoader dùng Map<DateTime> cần so sánh bằng ngày (DateTime có cả giờ). Phụ thuộc intl >=0.20.3 <0.21.0 – có thể xung đột version solving với app ghim intl khác.
Tự viết khi: không nên – lưới lịch + locale + range khó; chỉ tự viết nếu thiết kế ô ngày quá khác biệt (khi đó dùng CalendarBuilders trước).
Nguồn: https://pub.dev/packages/table_calendar , https://pub.dev/api/packages/table_calendar , https://pub.dev/api/packages/table_calendar/score , https://api.flutter.dev/flutter/material/CalendarDatePicker-class.html

### 4. Lịch biểu schedule/timetable (day/week, kéo thả)
Built-in: Không có.
Khuyên dùng: kalender (day, multi-day, month, schedule view; kéo thả và đổi kích thước event bằng chuột/bút/touch; múi giờ IANA cần thêm package timezone; Material 3).
Thay thế: calendar_view (month/day/week; README không nhắc kéo thả -> không xác minh có hỗ trợ); syncfusion_flutter_calendar (day/week/workweek/month/schedule/timeline, drag-drop + resize, recurrence, resources; license thương mại).
Số liệu (tra 2026-11-06):
- kalender 0.33.0 | 2026-09-30 | kdab.com (verified) | 189 | 160/160 | MIT | dart >=3.10.0, flutter >=3.38.1 | deps: collection, intl, linked_pageview, meta, scrollable_positioned_list, timezone, universal_platform | 23.2k tải/30 ngày
- calendar_view 2.0.0 | 2026-03-17 | simform.com (verified) | 1001 | 160/160 | MIT | dart >=2.15 | deps: chỉ flutter | 59.9k tải
- syncfusion_flutter_calendar 35.1.43 | 2026-11-03 | syncfusion.com (verified) | 1573 | 150/160 | license unknown (Community/commercial) | dart ^3.7.0, flutter >=3.35.1 | deps: intl, timezone, syncfusion_core/datepicker/localizations...
Lưu ý: kalender còn 0.x, tác giả nói có thể breaking ở bản minor, mỗi minor có migration guide -> ghim `^0.33.0`; yêu cầu Flutter >=3.38.1. calendar_view README cảnh báo "All 2.x.x releases may include breaking changes", khuyên ghim đúng version. Syncfusion: xem ghi chú chung 2. Chưa đo hiệu năng cuộn nhiều event của cả ba.
Tự viết khi: chỉ cần danh sách agenda theo ngày (ListView nhóm theo ngày) hoặc 1 cột giờ đơn giản; hoặc cần UI timetable rất đặc thù (gantt/phòng họp nhiều cột) mà kalender không đáp ứng.
Nguồn: https://pub.dev/packages/kalender , https://pub.dev/api/packages/kalender(+/score) , https://pub.dev/packages/calendar_view , https://pub.dev/api/packages/calendar_view(+/score) , https://pub.dev/packages/syncfusion_flutter_calendar , https://pub.dev/api/packages/syncfusion_flutter_calendar(+/score)

### 5. Chọn ngày, khoảng ngày, tháng/năm
Built-in: ĐỦ cho đa số. showDatePicker (1 ngày; firstDate/lastDate; selectableDayPredicate; initialEntryMode calendar/nhập tay; initialDatePickerMode day/year để mở ở chọn năm); showDateRangePicker (trả DateTimeRange, calendar hoặc nhập tay, giới hạn ngày, locale); CalendarDatePicker (nhúng inline, 1 ngày – không thấy range inline trong tài liệu); CupertinoDatePicker (mode date/time/dateAndTime/monthYear, dạng bánh xe, iOS). Chọn tháng/năm: dùng CupertinoDatePicker monthYear (bánh xe) hoặc initialDatePickerMode.year.
Khuyên dùng: built-in. Cần range/multi-select INLINE hoặc giao diện tuỳ biến -> calendar_date_picker2.
Thay thế: calendar_date_picker2 (single/multi/range; view day/month/year/scroll; dialog showCalendarDatePicker2Dialog); month_picker_dialog (hộp thoại chọn tháng/năm Material).
Số liệu (tra 2026-11-06):
- calendar_date_picker2 4.0.0 | 2026-10-09 | unverified uploader | 698 | 160/160 | Apache-2.0 | pubspec: dart >=2.16.2, flutter >=1.17.0 | deps: intl, material_ui ^1.0.0 | 271k tải
- month_picker_dialog 6.7.3 | 2026-09-10 | unverified uploader | 162 | 160/160 | MIT | dart >=3.0.0 | deps: provider, intl
Lưu ý: calendar_date_picker2 4.0.0 changelog ghi "bump SDK to v3.47.0+" (3.0.0: 3.35.0+) nhưng pubspec không ràng buộc Flutter -> app dùng Flutter cũ hơn 3.47 nên ghim bản cũ (README: v1.x cho SDK cũ, v2.x cho Flutter > 3.27.0). Bản 4.0.0 phụ thuộc material_ui (xem ghi chú chung 1) – kiểm tra xung đột khi app còn import flutter/material.dart. showDatePicker/showDateRangePicker của Material nhìn "Material" kể cả iOS – nếu cần giao diện iOS thì CupertinoDatePicker. Không xác minh: phạm vi tuỳ biến theme của calendar_date_picker2.
Tự viết khi: lịch chọn ngày kiểu đặc thù (giá vé theo ngày, ngày giá/nhãn trong ô) -> cân nhắc table_calendar + CalendarBuilders thay vì viết mới.
Nguồn: https://api.flutter.dev/flutter/material/showDatePicker.html , https://api.flutter.dev/flutter/material/showDateRangePicker.html , https://api.flutter.dev/flutter/material/CalendarDatePicker-class.html , https://api.flutter.dev/flutter/cupertino/CupertinoDatePicker-class.html , https://pub.dev/packages/calendar_date_picker2(+/changelog) , https://pub.dev/api/packages/calendar_date_picker2(+/score) , https://pub.dev/api/packages/month_picker_dialog(+/score)

### 6. Chọn giờ dạng bánh xe / time picker tuỳ biến
Built-in: showTimePicker (Material: mặt đồng hồ dial hoặc nhập số; 24h bằng MediaQuery alwaysUse24HourFormat: true trong builder; KHÔNG có dạng bánh xe). Bánh xe có sẵn: CupertinoDatePicker(mode: time) và CupertinoTimerPicker (CupertinoTimerPicker: chưa đọc tài liệu, không xác minh chi tiết); thô nhất là ListWheelScrollView.
Khuyên dùng: built-in (showTimePicker, hoặc CupertinoDatePicker mode time trong bottom sheet khi cần bánh xe).
Thay thế: wheel_picker (WheelPicker + WheelPickerController đồng bộ nhiều bánh xe, WheelPickerStyle); scroll_datetime_picker (chọn ngày giờ dạng cuộn).
Số liệu (tra 2026-11-06):
- wheel_picker 0.4.0 | 2026-10-06 | stavgafny.com (verified) | 83 | 160/160 | MIT | dart >=2.12, flutter >=1.17 | deps: chỉ flutter | 1574 tải/30 ngày
- scroll_datetime_picker 0.2.2 | 2025-05-26 (~17 tháng trước, quá 12 tháng) | auliyaa.com (verified) | 25 | 160/160 | MIT | deps: intl, mockito | 4383 tải
Lưu ý: cả hai ít người dùng (likes 83 / 25), bản 0.x -> chỉ nên dùng khi built-in không đáp ứng giao diện; không khuyên scroll_datetime_picker (quá hạn 12 tháng, kéo cả mockito vào dependencies theo pubspec). README wheel_picker không có ví dụ time picker dạng code (chỉ liên kết ví dụ GitHub – chưa đọc).
Tự viết khi: cần bánh xe giờ/phút kiểu riêng -> ListWheelScrollView (built-in) + 2 FixedExtentScrollController là cách ngắn, ít rủi ro hơn package ít dùng.
Nguồn: https://api.flutter.dev/flutter/material/showTimePicker.html , https://api.flutter.dev/flutter/cupertino/CupertinoDatePicker-class.html , https://pub.dev/packages/wheel_picker , https://pub.dev/api/packages/wheel_picker(+/score) , https://pub.dev/api/packages/scroll_datetime_picker(+/score)

### 7. Timeline (dòng thời gian) và Stepper/progress nhiều bước
Built-in: Stepper (material): vertical/horizontal, controlsBuilder, stepIconBuilder, connectorColor/Thickness; cha phải tự cập nhật currentStep qua onStepContinue/onStepCancel/onStepTapped; đủ cho wizard form vài bước. Không có widget timeline.
Khuyên dùng: Stepper built-in cho stepper; timelines_plus cho timeline.
Thay thế: easy_stepper (stepper ngang/dọc đẹp sẵn, trạng thái finished/active/unreached; dùng cho thanh tiến trình đơn giản); timeline_tile (gọn, nhưng đã lâu không cập nhật – xem dưới).
Số liệu (tra 2026-11-06):
- timelines_plus 2.0.1 | 2026-08-08 | sawin.com.np (verified) | 282 | 160/160 | MIT | dart >=3.2.3 | deps: chỉ flutter | 9.7k tải/30 ngày
- easy_stepper 1.2.0 | 2026-07-23 | unverified uploader | 474 | 160/160 | MIT | dart >=2.16 | deps: flutter, lottie | 33.6k tải
- timeline_tile 2.0.0 | 2021-03-10 (5+ năm) | juliobitencourt.com (verified) | 1916 | 150/160 | MIT | pubspec dart <3.0.0 | 9k tải
Lưu ý: timelines_plus là bản cập nhật của package `timelines` gốc (timelines 0.1.0 cũ ~5 năm, chỉ 70/160 pts và có tag `has:error` -> KHÔNG dùng); README timelines_plus nói còn giai đoạn đầu, API có thể đổi. easy_stepper kéo theo `lottie` (nặng thêm dependency). timeline_tile không publish từ 2021 và pubspec SDK <3.0.0: không đạt tiêu chí (dù pub.dev vẫn gắn dart3-compatible). Đã loại: another_stepper (is:discontinued, 2023), im_stepper (1.0.1+1, 2022, SDK <3.0.0).
Tự viết khi: timeline đơn giản (dot + đường dọc + Row/Column) hoặc progress nhiều bước chỉ là hàng chấm/thanh -> Row + AnimatedContainer vài chục dòng, tránh thêm dependency.
Nguồn: https://api.flutter.dev/flutter/material/Stepper-class.html , https://pub.dev/packages/timelines_plus , https://pub.dev/api/packages/timelines_plus(+/score) , https://pub.dev/packages/easy_stepper , https://pub.dev/api/packages/easy_stepper(+/score) , https://pub.dev/api/packages/timeline_tile(+/score) , https://pub.dev/packages/timelines , https://pub.dev/api/packages/timelines/score , https://pub.dev/api/packages/another_stepper(+/score) , https://pub.dev/api/packages/im_stepper

## Không xác minh được / hạn chế
- Điều khoản đầy đủ Syncfusion (PDF), hiệu năng thực đo của mọi package (chưa đo), CupertinoTimerPicker chi tiết, kéo thả của calendar_view, tuỳ biến theme calendar_date_picker2.
- "Published 15 days ago" trên trang chỉ tương đối; ngày publish chính xác lấy từ trường latest.published của API pub.dev.
- Cờ discontinued: dựa vào tag `is:discontinued` trong score API (chỉ another_stepper có).
- github.com/syncfusion/flutter-widgets/blob/master/LICENSE trả 404 (không đọc được).
