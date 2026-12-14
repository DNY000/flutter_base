# Package cho widget đặc thù – Toast, tooltip, onboarding, Lottie/Rive, SVG, badge, loading, responsive, mạng, cập nhật app, haptic

Tra bằng pub.dev API + trang package, ngày **2026-11-06** (phiên bản/ngày/likes/points **cũ dần** – chạy `python3 .claude/skills/flutter-widget-packages/scripts/pubdev_check.py <tên> [<tên>…]` để cập nhật và so với `.fvmrc` của dự án trước khi chốt).
Cách dùng danh mục: quy trình ở `../SKILL.md`; mục nào ghi "không xác minh" là chưa kiểm chứng được – đừng coi là sự thật.

Quy ước: pub.dev chỉ hiện ngày tương đối ("N tháng trước"), ghi nguyên văn; riêng toastification có ngày tuyệt đối từ pub.dev/api. "V" = publisher verified, "UV" = unverified uploader. Pts = pub points. Nền tảng "6 nền" = Android, iOS, Linux, macOS, Web, Windows. Nguồn mặc định = https://pub.dev/packages/<tên> (đã fetch). Built-in = https://api.flutter.dev/flutter/... (đã fetch).

### 1. Toast / snackbar / thông báo trong app
Built-in: SnackBar + ScaffoldMessenger (action, showCloseIcon, duration, floating) và MaterialBanner (nằm trên cùng, giữ tới khi người dùng thao tác). Đủ cho 1 thông báo/lần có nút Hoàn tác. Thiếu: xếp chồng nhiều toast, toast ở vị trí tuỳ ý, progress bar thời gian, swipe-to-dismiss.
Khuyên dùng: SnackBar built-in; cần toast tuỳ biến thì toastification.
Thay thế: another_flushbar; fluttertoast (chỉ khi cần toast native không cần context).
Số liệu (tra 2026-11-06): toastification 3.2.2 | publish 11 ngày trước (API: 2026-10-25) | V payamzahedi.com | 1.3k likes | 160 pts | 6 nền | BSD-3-Clause | không discontinued | deps: collection, equatable, pausable_timer, uuid.
Số liệu: another_flushbar 2.2.4 | 5 tháng trước | V flushkit.dev | 1.04k | 160 | 6 nền | MIT | không discontinued.
Số liệu: fluttertoast 10.0.2 | 34 ngày trước | V karthikponnam.dev | 4.14k | 140 | Android, iOS, Web | MIT | không discontinued.
Lưu ý: toastification dùng Overlay; không có context thì bọc ToastificationWrapper hoặc truyền navigatorKey.currentState?.overlay; có 5 style, showCustom, dragToClose, hàng đợi. fluttertoast: readme ghi "Custom Toast will not work on android 11 and above" (chỉ msg/toastLength có tác dụng; gravity, backgroundColor bị bỏ qua) - muốn tuỳ biến phải dùng bản có BuildContext; web chỉ hỗ trợ TOP/BOTTOM. SnackBar có action sẽ không tự tắt khi bật TalkBack/VoiceOver.
Nguồn: pub.dev/packages/toastification, /another_flushbar, /fluttertoast; pub.dev/api/packages/toastification; api.flutter.dev/flutter/material/SnackBar-class.html, /MaterialBanner-class.html

### 2. Tooltip nâng cao / popover / menu nổi (context menu)
Built-in: Tooltip (richMessage = InlineSpan/WidgetSpan, triggerMode manual qua TooltipState.ensureTooltipVisible; hover trên web/desktop, long-press trên mobile; docs không nói nội dung tương tác được); MenuAnchor/MenuController (menu lồng nhau, mở tại vị trí tuỳ ý; sample context menu mở tại con trỏ); CupertinoContextMenu (long-press, xem trước kiểu iOS). Đủ cho menu chọn việc và tooltip chữ; thiếu: bong bóng popover có mũi tên chứa widget tương tác.
Khuyên dùng: MenuAnchor built-in cho menu; super_tooltip cho popover/bubble có mũi tên.
Thay thế: popover (cần Dart 3.13 / Flutter 3.47 theo trang pub.dev). KHÔNG dùng pull_down_button (đã discontinued).
Số liệu (tra 2026-11-06): super_tooltip 2.1.1 | 8 tháng trước | V bensonarafat.com | 334 likes | 160 pts | 6 nền | MIT | không discontinued.
Số liệu: popover 0.5.1 | 24 ngày trước | V minikin.me | 688 | 160 | 6 nền | MIT | không discontinued.
Số liệu: pull_down_button 0.10.2 | 2 năm trước | UV | 480 | 150 | 6 nền | MIT | DISCONTINUED, "replaced by cupertino_ui".
Số liệu: cupertino_ui 1.1.6 | 2 ngày trước | V flutter.dev | 155 | 160 | 6 nền | BSD-3-Clause | mô tả "official Flutter Cupertino Design Library".
Lưu ý: cupertino_ui được pub.dev ghi là bản thay thế của pull_down_button nhưng trang tổng quan KHÔNG liệt kê CupertinoPullDownButton/CupertinoMenuAnchor (chỉ thấy CupertinoContextMenu, CupertinoActionSheet) - không xác minh có widget pull-down tương đương. MenuAnchor: tham số anchorTapClosesMenu đã deprecated, dùng consumeOutsideTap. Tooltip.height đã deprecated, dùng constraints.
Nguồn: pub.dev/packages/super_tooltip, /popover, /pull_down_button, /cupertino_ui; pub.dev/documentation/cupertino_ui/latest/; api.flutter.dev/flutter/material/Tooltip-class.html, /MenuAnchor-class.html, /cupertino/CupertinoContextMenu-class.html

### 3. Onboarding / spotlight tutorial / showcase / màn giới thiệu nhiều trang
Built-in: PageView + PageController (màn giới thiệu nhiều trang), Overlay/Stack tự dựng. Đủ cho intro 3-4 trang; spotlight tutorial (highlight 1 widget có lỗ sáng, tự cuộn tới widget) tự viết khá tốn công -> dùng package. Cờ "đã xem" tự lưu (shared_preferences) - package không lo.
Khuyên dùng: showcaseview (spotlight tutorial); intro nhiều trang = PageView built-in + smooth_page_indicator.
Thay thế: tutorial_coach_mark (spotlight tutorial); introduction_screen (intro trọn gói).
Số liệu (tra 2026-11-06): showcaseview 5.1.0 | 4 tháng trước | V simform.com | 3.13k | 150 | 6 nền | MIT | không discontinued.
Số liệu: tutorial_coach_mark 1.3.4 | 2 tháng trước | V rafaelbarbosatec.com | 1.6k | 150 | 6 nền | MIT | không discontinued.
Số liệu: introduction_screen 5.0.1 | 50 ngày trước | UV | 2.97k | 160 | 6 nền | MIT | không discontinued.
Số liệu: smooth_page_indicator 3.0.0 | 2 tháng trước | V codeness.ly | 4.13k | 160 | 6 nền | MIT | không discontinued.
Lưu ý: showcaseview 5.0.0+ tự công bố cải thiện hiệu năng (RAM 1.8->0.6 MB, FPS 58->88, đo trên Android tầm trung - số của tác giả, chưa tự kiểm). Trang pub.dev không nêu SDK tối thiểu và breaking change 4.x/5.x - không xác minh, đọc CHANGELOG trước khi nâng. spotlight tutorial + màn dài phải kiểm tra cuộn; làm 1 lớp bọc để tắt khi test (pumpAndSettle).
Nguồn: pub.dev/packages/showcaseview, /tutorial_coach_mark, /introduction_screen, /smooth_page_indicator

### 4. Hoạt ảnh: Lottie, Rive, hiệu ứng khai báo, confetti
Built-in: AnimatedContainer/AnimatedOpacity/AnimatedSwitcher, TweenAnimationBuilder, AnimationController+AnimatedBuilder; gói flutter.dev `animations` cho container transform/shared axis. Đủ cho fade/slide/scale/đổi giá trị; không phát được file Lottie/Rive, không có confetti.
Khuyên dùng: lottie (file After Effects/JSON); hiệu ứng khai báo ưu tiên implicit built-in.
Thay thế: rive (tương tác/state machine); flutter_animate (cú pháp .animate().fade()) - XEM CẢNH BÁO; confetti (pháo giấy).
Số liệu (tra 2026-11-06): lottie 3.8.2 | 3 ngày trước | V xaha.dev | 4.58k | 160 | 6 nền | MIT | không discontinued.
Số liệu: rive 0.14.11 (prerelease 0.15.0-dev.4) | 3 tháng trước | V rive.app | 1.95k | 140 | 6 nền | MIT | không discontinued. Phụ thuộc rive_native 0.1.11 (3 tháng trước, V rive.app, 55 likes, 130 pts, MIT).
Số liệu: flutter_animate 4.5.2 | 23 THÁNG trước | V gskinner.com | 4.26k | 150 | 6 nền | BSD-3-Clause | không discontinued. animate_do 5.1.0 | 6 tháng trước | V fernando-herrera.com | 4.92k | 160 | MIT. animations 3.0.0 | 2 tháng trước | V flutter.dev | 6.89k | 160 | BSD-3-Clause.
Số liệu: confetti 0.8.0 | 2 NĂM trước | V funwith.app | 1.65k | 160 | 6 nền | MIT. flutter_confetti 0.9.2 | 3 tháng trước | UV | 162 | 160 | 6 nền | MIT.
Lưu ý: flutter_animate và confetti KHÔNG đạt tiêu chí "publish ≤ 12 tháng" (GitHub flutter_animate: 34 issue mở, 14 PR, có Flutter Favorite, không đọc được ngày commit - không xác minh còn hoạt động). Đề xuất: animate dùng implicit built-in hoặc animate_do; confetti dùng flutter_confetti (UV) hoặc chấp nhận confetti (thuần Dart) có ghi chú rủi ro. Lottie: readme có renderCache (giảm điện, tốn RAM) và FrameRate; "cùng tập tính năng Lottie Android" (thuần Dart); readme KHÔNG nói về saveLayer - theo kinh nghiệm của kit skill `flutter-performance`, mask/matte/opacity nhiều lớp sinh saveLayer, nên đo profile mode trên máy thật và xuất Lottie đơn giản. Rive 0.14: runtime mới nằm ở rive_native (thư viện native tải sẵn khi flutter run/build -> tăng kích thước app, readme không nêu số - không xác minh); chọn Factory.rive hoặc Factory.flutter khi tạo File; readme cảnh báo Impeller trên iOS có thể lệch hình (cách chữa: --no-enable-impeller). Bản cũ rive-flutter-legacy dừng ở 0.13.20.
Nguồn: pub.dev/packages/lottie, /rive, /rive_native, /flutter_animate, /animate_do, /animations, /confetti, /flutter_confetti; github.com/gskinner/flutter_animate

### 5. SVG và icon pack
Built-in: Icons (Material) + CupertinoIcons, Image.asset (PNG/WebP). Không có SVG built-in.
Khuyên dùng: flutter_svg + vector_graphics_compiler (biên dịch SVG lúc build, tải bằng SvgPicture(AssetBytesLoader(path))); icon font: material_symbols_icons.
Thay thế: icon pack lucide_icons_flutter, font_awesome_flutter. Tránh phosphor_flutter.
Số liệu (tra 2026-11-06): flutter_svg 2.3.2 | 8 ngày trước | V flutter.dev | 5.94k | 160 | 6 nền | MIT | không discontinued.
Số liệu: vector_graphics 1.2.6 | 3 ngày trước | V flutter.dev | 125 | 160 | 6 nền | BSD-3-Clause. vector_graphics_compiler 1.3.4 | 7 ngày trước | V flutter.dev | 124 | 140 | 6 nền | BSD-3-Clause.
Số liệu: material_symbols_icons 4.2960.0 | 3 tháng trước | V hiveright.tech | 303 | 130 | 6 nền | Apache-2.0. lucide_icons_flutter 4.0.2 | 2 ngày trước | V vqhapp.name.vn | 212 | 160 | 6 nền | MIT. font_awesome_flutter 11.0.0 | 8 tháng trước | V fluttercommunity.dev | 4.98k | 160 | 6 nền | MIT.
Số liệu: phosphor_flutter 2.1.0 | 2 năm trước | V phosphoricons.com | 168 | 55 | nền tảng không hiện ("incomplete package analysis") -> không khuyên dùng.
Lưu ý: readme flutter_svg: biên dịch SVG ra nhị phân giúp parse nhanh và tối ưu clip/mask/overdraw; tải runtime bằng SvgPicture.asset thì không có tối ưu đó (kinh nghiệm của kit: mỗi mask thành saveLayer mỗi frame - icon nhiều mask lặp trong list gây raster jank). Quy tắc nội bộ: SVG có mask/clip-path hoặc lặp trong list -> biên dịch; không dùng SvgPicture.asset cho file đã biên dịch. Compiler không loại được <g opacity>, mix-blend-mode, filter (xuất Figma) -> nhờ design export phẳng hoặc dùng PNG/WebP. flutter_svg không hiển thị lỗi trên UI, chỉ log console ở debug; CSS hỗ trợ không đầy đủ. Dung lượng font icon của các icon pack: không xác minh.
Nguồn: pub.dev/packages/flutter_svg, /vector_graphics, /vector_graphics_compiler, /material_symbols_icons, /lucide_icons_flutter, /font_awesome_flutter, /phosphor_flutter

### 6. Badge (số trên icon), chip/tag input
Built-in: Badge và Badge.count (maxCount mặc định 999, isLabelVisible, alignment/offset; mặc định vừa Icon 24px), Chip/InputChip/FilterChip, Wrap, RawAutocomplete. Badge: đủ hoàn toàn, KHÔNG cần package. Chip input: dựng được bằng InputChip + Wrap + TextField (+ RawAutocomplete cho gợi ý).
Khuyên dùng: Badge built-in; chip/tag input tự viết bằng built-in.
Thay thế (chỉ tham khảo): textfield_tags.
Số liệu (tra 2026-11-06): textfield_tags 3.0.1 | 2 năm trước | UV | 420 | 160 | 6 nền | MIT | không discontinued.
Số liệu: material_tag_editor 0.1.2 (prerelease 0.2.0-dev.1) | 4 năm trước | UV | 126 | 160 | MIT. flutter_chips_input 2.0.0 | 4 năm trước | V danvickmiller.dev | 106 | 70 | BSD-2-Clause.
Lưu ý: không package chip input nào publish trong 12 tháng ở các gói đã kiểm; tìm thêm chỉ thấy gói rất mới (tag_form_field 0.0.2, simple_textfield_tag 0.0.1, advanced_chips_input 0.1.1 license "unknown", multi_tag_picker 1.0.0) - không xác minh ngày/chất lượng nên không khuyên. Tự viết: nhớ dispose controller/FocusNode, xoá chip bằng backspace khi ô rỗng, Semantics cho nút xoá.
Nguồn: api.flutter.dev/flutter/material/Badge-class.html; pub.dev/packages/textfield_tags, /material_tag_editor, /flutter_chips_input; kết quả WebSearch "flutter chip input tag input"

### 7. Loading overlay, progress dialog
Built-in: showDialog(barrierDismissible: false) + PopScope + CircularProgressIndicator/LinearProgressIndicator; hoặc Stack + ModalBarrier/AbsorbPointer trong màn hình. Đủ cho hầu hết trường hợp (chặn thao tác khi submit, hiện tiến trình).
Khuyên dùng: built-in (viết 1 helper dùng chung); nếu muốn package: loader_overlay.
Thay thế: flutter_easyloading (overlay toàn cục không cần context).
Số liệu (tra 2026-11-06): loader_overlay 5.0.0 | 22 THÁNG trước | V rodrigobastos.dev | 567 | 160 | 6 nền | MIT | không discontinued | phụ thuộc back_button_interceptor ^8.0.0.
Số liệu: flutter_easyloading 4.0.2 | 3 tháng trước | UV | 2.29k | 160 | 6 nền | MIT | không discontinued.
Lưu ý: loader_overlay cần context để show/hide, hỗ trợ progress, GlobalLoaderOverlay bọc MaterialApp cho named routes; quá 12 tháng không publish. easyloading gọi toàn cục nên dễ quên hide khi lỗi/ rời màn hình -> luôn hide trong finally. Overlay mờ/blur: tránh BackdropFilter trên vùng lớn (saveLayer). Chặn nút Back khi loading là quyết định UX, cân nhắc cho phép huỷ request.
Nguồn: pub.dev/packages/loader_overlay, /flutter_easyloading

### 8. Responsive / adaptive layout
Built-in: MediaQuery.sizeOf(context) (quyết định theo cửa sổ app), LayoutBuilder (theo không gian được cấp cho widget), NavigationBar/NavigationRail, Flexible/Expanded/Wrap. Docs Flutter chính thức không khuyên package nào; điểm gãy tham chiếu Material: <600dp thanh điều hướng dưới, >=600dp NavigationRail; chọn theo kích thước cửa sổ, không theo loại thiết bị; không khoá portrait. Dùng sizeOf thay vì of (rebuild ít hơn).
Khuyên dùng: KHÔNG cần package - MediaQuery.sizeOf + LayoutBuilder + vài breakpoint hằng số.
Thay thế (khi design bắt scale theo tỉ lệ): sizer; flutter_screenutil; responsive_framework.
Số liệu (tra 2026-11-06): sizer 3.1.3 | 14 tháng trước | V technoprashant.me | 1.85k | 150 | 6 nền | MIT.
Số liệu: flutter_screenutil 5.9.3 (prerelease 6.0.0-alpha.1) | 2 NĂM trước | UV | 5.12k | 150 | 6 nền | Apache-2.0. responsive_framework 1.5.1 | 2 NĂM trước | V codelessly.com | 3.37k | 150 | 6 nền | metadata MIT, README ghi BSD Zero Clause (trang không giải thích mâu thuẫn).
Số liệu: flutter_adaptive_scaffold 0.3.3+1 | 18 tháng trước | V flutter.dev | 952 | 150 | 6 nền | BSD-3-Clause | DISCONTINUED, không nêu gói thay thế. responsive_builder 0.7.1 | 2 năm trước | V filledstacks.com | 1.74k | 150 | MIT.
Lưu ý: không gói nào trong nhóm publish trong 12 tháng (sizer 14 tháng gần nhất). screenutil (.w/.h/.sp): design size mặc định 360x690, readme nói chưa rõ cách scale trên tablet - không xác minh; scale tuyến tính dễ làm chữ/nút quá to trên màn lớn, và font vẫn theo cỡ chữ hệ thống trừ khi ép textScale. Fork thay flutter_adaptive_scaffold (adaptive_scaffold_router, adaptive_scaffold_plus, prism_adaptive_scaffold, canonical_adaptive_scaffold) chỉ thấy qua WebSearch, không xác minh bảo trì -> không khuyên; tự dựng Scaffold + NavigationBar/Rail theo docs.
Nguồn: docs.flutter.dev/ui/adaptive-responsive/general; pub.dev/packages/sizer, /flutter_screenutil, /responsive_framework, /flutter_adaptive_scaffold, /responsive_builder; WebSearch "flutter_adaptive_scaffold discontinued replacement"

### 9. Kiểm tra mạng, banner "mất kết nối"
Built-in: MaterialBanner qua ScaffoldMessenger (giữ tới khi bỏ) hoặc Stack/AnimatedSwitcher tự dựng banner; dart:io không có stream trạng thái mạng. Phần UI banner built-in đủ; phần phát hiện mạng cần plugin.
Khuyên dùng: connectivity_plus (loại kết nối) + banner built-in; cần biết "có internet thật" thì thêm internet_connection_checker_plus.
Thay thế: internet_connection_checker_plus (thuần Dart v3, không còn phụ thuộc connectivity_plus).
Số liệu (tra 2026-11-06): connectivity_plus 7.3.2 | 35 ngày trước | V fluttercommunity.dev | 4.1k | 160 | 6 nền | BSD-3-Clause | không discontinued.
Số liệu: internet_connection_checker_plus 3.1.2 | 59 ngày trước | V outdatedguy.rocks | 536 | 160 | 6 nền (Dart+Flutter SDK) | BSD-3-Clause | không discontinued.
Lưu ý: readme connectivity_plus: có kết nối không đảm bảo có internet - vẫn phải timeout/bắt lỗi khi gọi API; Android không gửi thay đổi khi chạy nền -> kiểm tra lại khi resume; iOS simulator stream có thể không cập nhật; iOS/macOS có thể báo none rồi wifi khi nối lại, stream không lọc trùng (tự debounce/distinct); web chỉ online/offline cơ bản. Quyền Android: trang không nêu - không xác minh. internet_connection_checker_plus mặc định ping 4 endpoint (one.one.one.one, icanhazip.com, ajax.googleapis.com, captive.apple.com) - cấu hình endpoint của chính backend; không bật strict mode với URL mặc định; không dispose singleton InternetConnection(); stream broadcast có thể trả sự kiện cũ sau pause (issue #105) -> huỷ/đăng ký lại theo lifecycle; web: endpoint tuỳ chỉnh phải không bị CORS/cache. Banner: dùng cho trạng thái, đừng chặn thao tác offline-first.
Nguồn: pub.dev/packages/connectivity_plus, /internet_connection_checker_plus; api.flutter.dev/flutter/material/MaterialBanner-class.html

### 10. Nhắc cập nhật app (in-app update/upgrader), in-app review
Built-in: không có (muốn tự làm phải tự gọi API store/Remote Config rồi dựng dialog). Dialog nhắc bằng showDialog/MaterialBanner built-in là đủ nếu bạn tự có nguồn "phiên bản tối thiểu" (Remote Config/API của backend) - cách ít rủi ro nhất cho force-update.
Khuyên dùng: upgrader (nhắc cập nhật, Android+iOS); in_app_review (đánh giá).
Thay thế: in_app_update (API cập nhật native của Google Play, chỉ Android); new_version_plus.
Số liệu (tra 2026-11-06): upgrader 13.7.0 | 2 tháng trước | V larryaasen.com | 2.49k | 140 | 6 nền tag (tự động theo store chỉ Android+iOS; appcast cho nền khác) | MIT | không discontinued.
Số liệu: in_app_update 5.0.0 | 4 tháng trước | V jonasbark.de | 1.31k | 160 | Android | MIT | không discontinued.
Số liệu: new_version_plus 1.0.1 | 9 tháng trước | V codesfirst.com | 195 | 140 | Android, iOS, Linux, macOS, Windows | BSD-3-Clause | không discontinued (là fork của new_version đã bị bỏ).
Số liệu: in_app_review 2.0.12 | 5 tháng trước | V britannio.dev | 2.46k | 160 | Android, iOS, macOS (Windows chỉ openStoreListing) | MIT | không discontinued.
Lưu ý: upgrader KHÔNG dùng API in-app update của Google mà cào trang Play Store công khai (dễ gãy khi Google đổi trang); track internal/closed testing không thấy; store hiện "Varies with device" thì widget không hiện; chuỗi version phải semver hợp lệ (dạng 1.2.3(4) gây FormatException); iOS dùng iTunes Search API, mặc định store US nếu không đặt countryCode. in_app_update: phải cài từ Google Play mới chạy, không test local được, API level >= 21. in_app_review: requestReview() bị hạn mức nghiêm ngặt, có thể không hiện hộp thoại; không gắn vào nút bấm (nút "Đánh giá" dùng openStoreListing()); TestFlight không hiện gì; Android chỉ tạo review thật ở production track. Hỏi review sau thời điểm tích cực (vừa hoàn thành việc), không hỏi ngay lúc mở app.
Nguồn: pub.dev/packages/upgrader, /in_app_update, /new_version_plus, /in_app_review

### 11. Haptic / feedback
Built-in: HapticFeedback (services): lightImpact, mediumImpact, heavyImpact, selectionClick, vibrate, và errorNotification/successNotification/warningNotification; Feedback.forTap/forLongPress. Đủ cho phản hồi UI thông thường; docs: gọi hành vi mặc định nền tảng, không điều khiển chính xác.
Khuyên dùng: HapticFeedback built-in.
Thay thế (khi cần pattern/độ dài tuỳ ý): haptic_feedback; vibration.
Số liệu (tra 2026-11-06): haptic_feedback 0.8.0 | 40 ngày trước | V achim.io | 136 | 160 | Android, iOS | BSD-3-Clause | không discontinued.
Số liệu: vibration 3.2.1 | 2 tháng trước | UV | 941 | 160 | Android, iOS (mô tả có web, OpenHarmony) | BSD-2-Clause | không discontinued.
Lưu ý: vibration cần khai báo android.permission.VIBRATE trong AndroidManifest (iOS không cần quyền theo trang). Built-in HapticFeedback trên Android không thấy quyền cần khai báo trong docs đã fetch - không xác minh. Haptic cần tôn trọng cài đặt người dùng/ trợ năng, đừng lạm dụng; CupertinoContextMenu có enableHapticFeedback mặc định false. Skeleton cho text: thuộc nhóm khác (Skeletonizer), bỏ qua.
Nguồn: api.flutter.dev/flutter/services/HapticFeedback-class.html; pub.dev/packages/haptic_feedback, /vibration
