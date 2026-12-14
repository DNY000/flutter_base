# Package cho widget đặc thù – Ảnh, video/audio, QR, OTP/phone, dropdown, mask, editor, Markdown/HTML, PDF, WebView, bản đồ

Tra bằng pub.dev API + trang package, ngày **2026-11-06** (phiên bản/ngày/likes/points **cũ dần** – chạy `python3 .claude/skills/flutter-widget-packages/scripts/pubdev_check.py <tên> [<tên>…]` để cập nhật và so với `.fvmrc` của dự án trước khi chốt).
Cách dùng danh mục: quy trình ở `../SKILL.md`; mục nào ghi "không xác minh" là chưa kiểm chứng được – đừng coi là sự thật.

Cách đọc số liệu: `v`=phiên bản mới nhất, `pub`=ngày publish, `L`=likes, `P`=pub points, nền tảng: A=Android I=iOS W=web M=macOS Win=Windows Lin=Linux (lấy từ tag nền tảng trên pub.dev), "publisher" = publisher đã xác minh trên pub.dev. Nguồn số liệu mọi package: `https://pub.dev/api/packages/<tên>` và `.../<tên>/score` (JSON do pub.dev trả, đã gọi bằng curl; cờ `isDiscontinued` chỉ xuất hiện khi true). Package nào có thêm "(+trang)" thì đã đọc cả `https://pub.dev/packages/<tên>`. Mốc "cũ" = publish trước 2025-11-06. Nhiều package mới yêu cầu Flutter >=3.44/3.47 (ghi trong pubspec) – đối chiếu với bản FVM của dự án trước khi thêm.
### 1a. Ảnh mạng có cache + placeholder
Built-in: `Image.network` có loadingBuilder/errorBuilder/frameBuilder/cacheWidth; doc chỉ nói cache ảnh trong ImageCache (bộ nhớ), không nói cache đĩa -> đủ cho ảnh ít, KHÔNG đủ cho list ảnh lặp lại/offline.
Khuyên dùng: cached_network_image.
Thay thế: extended_image (thêm zoom/crop/editor, nặng hơn); tự dùng `Image.network` + `cacheWidth` nếu ít ảnh.
Số liệu (tra 2026-11-06): cached_network_image: v4.0.6 | pub 2026-10-29 | baseflow.com | L 6988 | P 150/160 | A,I,W,M,Win,Lin | MIT | không discontinued ;; extended_image: v10.1.0 | pub 2026-07-12 | fluttercandies.com | L 2034 | P 160/160 | A,I,W,M,Win,Lin | MIT | không discontinued
Lưu ý: cache lưu ở thư mục cache qua flutter_cache_manager; trên web "minimal, không có caching". Luôn đặt memCacheWidth/Height theo kích thước hiển thị (ảnh lớn trong list gây tốn RAM, xem (skill `flutter-performance`).
Nguồn: https://pub.dev/packages/cached_network_image (+trang) ; https://pub.dev/packages/extended_image ; https://api.flutter.dev/flutter/widgets/Image/Image.network.html
### 1b. Phóng to/thu nhỏ ảnh (photo view)
Built-in: `InteractiveViewer` (pan, pinch zoom, minScale 0.8/maxScale 2.5, TransformationController). Doc không nói có double-tap zoom, Hero hay gallery -> đủ cho xem 1 ảnh; thiếu cho gallery vuốt nhiều ảnh + double-tap + Hero.
Khuyên dùng: InteractiveViewer (built-in); cần gallery thì photo_view.
Thay thế: extended_image (gesture zoom có sẵn); easy_image_viewer (dialog xem ảnh nhanh).
Số liệu (tra 2026-11-06): photo_view: v0.15.0 | pub 2024-04-17 (CŨ, ~18 tháng) | blue-fire.xyz | L 3205 | P 150/160 | A,I,W,M,Win,Lin | MIT | không discontinued ;; easy_image_viewer: v1.5.1 | pub 2024-06-24 (CŨ) | thesmythgroup.com | L 347 | P 150/160 | all | MIT
Lưu ý: photo_view còn dùng rộng (1,43 triệu tải/30 ngày) nhưng không publish >12 tháng -> chỉ dùng nếu thật sự cần gallery, cân nhắc extended_image.
Nguồn: https://api.flutter.dev/flutter/widgets/InteractiveViewer-class.html ; https://pub.dev/packages/photo_view ; https://pub.dev/packages/easy_image_viewer
### 1c. BlurHash
Built-in: không có.
Khuyên dùng: flutter_blurhash (CHỈ decode; hash do backend sinh).
Thay thế: blurhash_dart (encode phía client, cũ); không có phương án thứ hai đáng tin (thumbhash 0.1.0+1 publish 2023, 4 likes -> bỏ).
Số liệu (tra 2026-11-06): flutter_blurhash: v0.9.1 | pub 2025-04-22 (hơi cũ, ~18 tháng) | fluttercommunity.dev | L 1715 | P 160/160 | A,I,W,M,Win,Lin | MIT | không discontinued ;; blurhash_dart: v1.2.1 | pub 2023-02-04 (CŨ) | einval.de | L 135 | P 160/160 | all | MIT | pubspec sdk '<3.0.0' (không khai báo Dart 3)
Lưu ý: widget BlurHash cần kích thước xác định (bọc AspectRatio/SizedBox); có optimizationMode (none/standard/approximation, approximation tối hơn một chút). Package decode thuần Dart nên ổn định dù ít publish.
Nguồn: https://pub.dev/packages/flutter_blurhash (+trang) ; https://pub.dev/packages/blurhash_dart
### 2a. Chọn ảnh/video
Built-in: không có (cần plugin native).
Khuyên dùng: image_picker (flutter.dev).
Thay thế: file_picker (chọn file bất kỳ/PDF/nhiều loại); wechat_assets_picker (UI thư viện ảnh nhiều ảnh kiểu WeChat).
Số liệu (tra 2026-11-06): image_picker: v1.2.4 | pub 2026-10-06 | flutter.dev | L 7775 | P 160/160 | A,I,W,M,Win,Lin | BSD-3/Apache-2.0 | không discontinued ;; file_picker: v13.3.2 | pub 2026-11-02 | victorcarreras.dev | L 4955 | P 150/160 | all | MIT | không discontinued ;; wechat_assets_picker: v10.1.3 | pub 2026-07-19 | fluttercandies.com | L 872 | P 155/160 | A,I,M | Apache-2.0
Lưu ý: iOS Info.plist: NSPhotoLibraryUsageDescription (App Store yêu cầu có dù tắt requestFullMetadata), NSCameraUsageDescription, NSMicrophoneUsageDescription (chỉ khi quay video). Android: không cần cấu hình; Android 13+ dùng Photo Picker, không xin quyền bộ nhớ; min Android SDK 24, iOS 13. Ảnh chụp lưu cache -> phải copy ra nơi cố định; gọi retrieveLostData() khi Activity bị kill; launchMode singleInstance luôn trả CANCELED.
Nguồn: https://pub.dev/packages/image_picker (+trang) ; https://pub.dev/packages/file_picker ; https://pub.dev/packages/wechat_assets_picker
### 2b. Cắt ảnh (crop)
Built-in: không có.
Khuyên dùng: image_cropper (đã kiểm tra: KHÔNG discontinued/replaced, 13.0.0 publish 2026-10-12).
Thay thế: crop_your_image (widget thuần Dart, mọi nền tảng, tự dựng UI); extended_image (crop trong editor).
Số liệu (tra 2026-11-06): image_cropper: v13.0.0 | pub 2026-10-12 | hunghd.dev | L 2449 | P 150/160 | A,I,W | BSD-3 | không discontinued (+trang xác nhận không có banner) ;; crop_your_image: v2.0.1 | pub 2026-09-28 | tsuyoshichujo.com | L 584 | P 160/160 | A,I,W,M,Win,Lin | Apache-2.0
Lưu ý: image_cropper Android phải khai báo UCropActivity trong AndroidManifest (screenOrientation portrait, theme Theme.AppCompat.Light.NoActionBar); iOS "không cần cấu hình"; web cần cropperjs 1.6.2 trong index.html + WebUiSettings; yêu cầu Flutter >=3.47. Kết quả nằm ở thư mục tạm. Không hỗ trợ desktop.
Nguồn: https://pub.dev/packages/image_cropper (+trang) ; https://pub.dev/packages/crop_your_image
### 2c. Nén ảnh
Built-in: không có (chỉ cacheWidth/maxWidth của image_picker để giảm kích thước khi chọn).
Khuyên dùng: flutter_image_compress.
Thay thế: package `image` (thuần Dart, chạy được mọi nền tảng nhưng chậm -> phải chạy trong isolate); dùng imageQuality/maxWidth của image_picker nếu đủ.
Số liệu (tra 2026-11-06): flutter_image_compress: v2.5.1 | pub 2026-07-25 | fluttercandies.com | L 1829 | P 150/160 | A,I,M,W | MIT | không discontinued ;; image: v4.12.0 | pub 2026-10-11 | taosengine.com | L 1762 | P 160/160 | all | MIT
Lưu ý: HEIC cần iOS 11+/Android API 28+ có encoder phần cứng, không thì UnsupportedError -> try/catch rồi fallback JPEG; keepExif mặc định false (Orientation luôn reset); web không có compressWithFile; gọi trong background isolate phải BackgroundIsolateBinaryMessenger.ensureInitialized.
Nguồn: https://pub.dev/packages/flutter_image_compress (+trang) ; https://pub.dev/packages/image
### 3a. Video player + UI điều khiển
Built-in: không có (Flutter không phát video).
Khuyên dùng: video_player (flutter.dev) + chewie (UI điều khiển).
Thay thế: media_kit (libmpv, hỗ trợ cả desktop, nhiều định dạng); không đánh giá kỹ better_player/better_player_plus (số liệu: xem dưới, không xác minh chất lượng).
Số liệu (tra 2026-11-06): video_player: v2.14.1 | pub 2026-10-02 | flutter.dev | L 3726 | P 150/160 | A,I,M,W | BSD-3 | không discontinued ;; chewie: v1.17.4 | pub 2026-10-22 | fluttercommunity.dev | L 2358 | P 140/160 | A,I,M,W | MIT ;; media_kit: v1.2.6 | pub 2025-12-13 | media-kit.dev | L 918 | P 140/160 | A,I,W,M,Win,Lin | MIT ;; better_player: v1.33.0 | pub 2026-11-04 | hasoft.pl | L 1310 | P 160/160 | Apache-2.0 | (không xác minh tình trạng kế thừa package gốc)
Lưu ý: video_player Android SDK 24+, iOS 13+; Android cần INTERNET; iOS URL http cần NSAppTransportSecurity; macOS cần entitlement network.client; VideoPlayerController.file không chạy trên web. media_kit cần thêm media_kit_libs_video (libmpv, làm APK nặng hơn – doc không nêu số liệu, nên dùng --split-per-abi), gọi MediaKit.ensureInitialized(), dispose Player. Desktop Windows/Linux chỉ media_kit.
Nguồn: https://pub.dev/packages/video_player (+trang) ; https://pub.dev/packages/chewie ; https://pub.dev/packages/media_kit (+trang) ; https://pub.dev/packages/better_player
### 3b. Audio player
Built-in: không có.
Khuyên dùng: just_audio (+ audio_service nếu cần phát nền/lock screen).
Thay thế: audioplayers (đơn giản, hợp hiệu ứng âm thanh ngắn, hỗ trợ cả Win/Lin); media_kit (audio qua libmpv).
Số liệu (tra 2026-11-06): just_audio: v0.10.6 | pub 2026-06-29 | ryanheise.com | L 4151 | P 150/160 | A,I,M,W | Apache-2.0/MIT | không discontinued ;; audio_service: v0.18.19 | pub 2026-06-29 | ryanheise.com | L 1335 | P 140/160 | A,I,M,W | MIT ;; audioplayers: v6.8.1 | pub 2026-06-27 | blue-fire.xyz | L 3449 | P 150/160 | all | MIT
Lưu ý: phát nền cần audio_service + khai báo foreground service (Android) và UIBackgroundModes audio (iOS) – chi tiết cấu hình KHÔNG xác minh từ trang đã đọc. Chỉ đọc API/tag, chưa đọc README.
Nguồn: https://pub.dev/packages/just_audio ; https://pub.dev/packages/audio_service ; https://pub.dev/packages/audioplayers
### 4a. Quét QR/barcode (camera)
Built-in: không có.
Khuyên dùng: mobile_scanner.
Thay thế: google_mlkit_barcode_scanning (chỉ ML Kit, tự lo camera; A,I); ai_barcode_scanner (không xác minh quan hệ với mobile_scanner).
DISCONTINUED/lỗi thời: qr_code_scanner (trang có banner "maintenance mode only", khuyên chuyển sang mobile_scanner; publish 2022-08-15; 60/160 P; cờ isDiscontinued API = không có); flutter_barcode_scanner (publish 2021-04-19) -> không dùng.
Số liệu (tra 2026-11-06): mobile_scanner: v7.5.0 | pub 2026-11-01 | steenbakker.dev | L 2309 | P 160/160 | A,I,M,W | BSD-3 | không discontinued ;; google_mlkit_barcode_scanning: v1.0.0 | pub 2026-11-05 | flutter-ml.dev | L 157 | P 160/160 | A,I | MIT ;; ai_barcode_scanner: v8.2.0 | pub 2026-09-14 | mohesu.com | L 248 | P 160/160 | A,I,M,W | Apache-2.0 ;; qr_code_scanner: v1.0.1 | pub 2022-08-15 | không publisher | L 2146 | P 60/160 | không có tag nền tảng | BSD-2
Lưu ý: iOS Info.plist NSCameraUsageDescription (bắt buộc); NSPhotoLibraryUsageDescription chỉ khi quét từ ảnh gallery; trang không liệt kê mục AndroidManifest (không xác minh; plugin thường tự merge quyền CAMERA nhưng phải xin runtime). ML Kit Android bundled làm app +~3–10 MB, bản unbundled (dev.steenbakker.mobile_scanner.useUnbundled=true) +~600KB nhưng tải qua Play Services lần đầu. Không hỗ trợ Windows/Linux.
Nguồn: https://pub.dev/packages/mobile_scanner (+trang) ; https://pub.dev/packages/qr_code_scanner (+trang) ; https://pub.dev/packages/google_mlkit_barcode_scanning ; https://pub.dev/packages/ai_barcode_scanner
### 4b. Sinh mã QR / barcode
Built-in: không có (CustomPaint tự vẽ được nhưng phải tự cài thuật toán QR -> không nên).
Khuyên dùng: qr_flutter (QrImageView, nhúng logo, xuất ảnh).
Thay thế: pretty_qr_code (kiểu chấm/bo tròn đẹp hơn, còn mới hơn); barcode_widget (barcode 1D như Code128/EAN, không phải QR).
Số liệu (tra 2026-11-06): qr_flutter: v4.1.0 | pub 2023-05-14 (CŨ) | theyakka.com | L 2338 | P 150/160 | all | BSD-3 | không discontinued ;; pretty_qr_code: v3.6.0 | pub 2026-01-31 | không publisher | L 587 | P 140/160 | all | MIT ;; barcode_widget: v2.0.4 | pub 2023-05-22 (CŨ) | nfet.net | L 354 | P 160/160 | all | Apache-2.0
Lưu ý: qr_flutter không publish >3 năm nhưng là Dart thuần, 2,55 triệu tải/30 ngày, không đụng native nên rủi ro thấp; pretty_qr_code không có publisher verified.
Nguồn: https://pub.dev/packages/qr_flutter (+trang) ; https://pub.dev/packages/pretty_qr_code ; https://pub.dev/packages/barcode_widget
### 5a. Ô nhập OTP/PIN
Built-in: không có ô OTP; dựng bằng nhiều TextField/FocusNode dễ lỗi (xóa lùi, dán cả mã).
Khuyên dùng: pinput.
Thay thế: pin_code_fields; otp_text_field.
Số liệu (tra 2026-11-06): pinput: v7.0.0 | pub 2026-10-01 | tornike.dev | L 3510 | P 160/160 | all | MIT | không discontinued ;; pin_code_fields: v10.1.1 | pub 2026-09-30 | theadar.xyz | L 2390 | P 160/160 | all | MIT ;; otp_text_field: v1.1.5 | pub 2026-08-16 | vivekkaushik.com | L 278 | P 160/160 | all | MIT
Lưu ý: pinput 7.0.0 cần Flutter >=3.44. Tự động điền SMS OTP (SMS Retriever/iOS oneTimeCode) KHÔNG xác minh từ trang đã đọc.
Nguồn: https://pub.dev/packages/pinput ; https://pub.dev/packages/pin_code_fields ; https://pub.dev/packages/otp_text_field
### 5b. Ô nhập số điện thoại có mã quốc gia
Built-in: không có (TextField + inputFormatter chỉ lọc số, không có cờ/mã quốc gia/validate theo vùng).
Khuyên dùng: phone_form_field (tích hợp Form, validate theo quốc gia) – lưu ý không có publisher.
Thay thế: intl_phone_number_input; country_code_picker (chỉ chọn mã quốc gia, kết hợp TextFormField, publisher verified).
Tránh: intl_phone_field (publish 2023-06-24, pubspec sdk '<3.0.0').
Số liệu (tra 2026-11-06): phone_form_field: v12.0.1 | pub 2026-10-04 | không publisher | L 228 | P 160/160 | all | MIT | cần Flutter >=3.47 ;; intl_phone_number_input: v0.7.5 | pub 2025-09-19 | không publisher | L 926 | P 150/160 | all | MIT ;; country_code_picker: v3.4.1 | pub 2025-10-08 | solusibejo.com | L 931 | P 160/160 | all | MIT ;; intl_phone_field: v3.2.0 | pub 2023-06-24 (CŨ) | vanshgoel.me | L 782 | P 145/160 | all | MIT
Lưu ý: không có lựa chọn nào có publisher verified cho cả ô nhập + validate -> cân nhắc tự ghép country_code_picker + validate ở backend. Package parse số (kiểu libphonenumber) không được tra trong lần này (không xác minh).
Nguồn: https://pub.dev/packages/phone_form_field ; https://pub.dev/packages/intl_phone_number_input ; https://pub.dev/packages/country_code_picker ; https://pub.dev/packages/intl_phone_field
### 6a. Autocomplete / typeahead
Built-in: `Autocomplete`/`RawAutocomplete` (doc có ví dụ async qua mạng, debounce, xử lý lỗi) và `SearchAnchor`/`SearchBar` (view tìm kiếm toàn màn hình trên mobile, suggestionsBuilder gọi API được) – ĐỦ cho đa số trường hợp, kể cả async.
Khuyên dùng: built-in Autocomplete/SearchAnchor.
Thay thế: flutter_typeahead (khi cần suggestion box tuỳ biến sâu/Cupertino).
Số liệu (tra 2026-11-06): flutter_typeahead: v6.0.0 | pub 2026-04-04 | không publisher | L 2133 | P 150/160 | all | BSD-2 | không discontinued
Lưu ý: tự viết debounce + huỷ request cũ (Timer/CancelableOperation); built-in không có chip chọn nhiều.
Nguồn: https://api.flutter.dev/flutter/material/Autocomplete-class.html ; https://api.flutter.dev/flutter/material/SearchAnchor-class.html ; https://pub.dev/packages/flutter_typeahead
### 6b. Dropdown có tìm kiếm
Built-in: `DropdownMenu` (enableFilter lọc danh sách khi gõ; enableSearch tô sáng mục khớp; requestFocusOnTap để gõ trên cảm ứng) – đủ cho danh sách vừa, chọn 1 mục, async/phân trang thì không.
Khuyên dùng: DropdownMenu (built-in, enableFilter: true).
Thay thế: dropdown_search (dialog/bottom sheet tìm kiếm, async, multi-select); dropdown_button2 (chỉ tuỳ biến giao diện DropdownButton).
Số liệu (tra 2026-11-06): dropdown_search: v8.1.0 | pub 2026-09-28 | salimdev.ovh | L 1972 | P 150/160 | all | MIT | không discontinued ;; dropdown_button2: v3.1.0 | pub 2026-04-29 | không publisher | L 1907 | P 160/160 | all | MIT
Nguồn: https://api.flutter.dev/flutter/material/DropdownMenu-class.html ; https://pub.dev/packages/dropdown_search ; https://pub.dev/packages/dropdown_button2
### 6c. Multi-select
Built-in: không có dropdown multi-select (DropdownMenu chỉ 1 giá trị); ít mục thì dùng `Wrap` + `FilterChip` hoặc `CheckboxListTile` trong bottom sheet.
Khuyên dùng: tự ghép FilterChip/CheckboxListTile (built-in); nhiều mục + tìm kiếm thì multi_dropdown.
Thay thế: dropdown_search (chế độ multi-selection).
Tránh: multi_select_flutter (publish 2022-11-27, pubspec sdk '<3.0.0').
Số liệu (tra 2026-11-06): multi_dropdown: v4.0.0 | pub 2026-11-04 | nbhatt.com.np | L 385 | P 160/160 | all | MIT | cần Flutter >=3.47 ;; multi_select_flutter: v4.1.3 | pub 2022-11-27 (CŨ) | không publisher | L 808 | P 150/160 | all | BSD-2
Nguồn: https://pub.dev/packages/multi_dropdown ; https://pub.dev/packages/multi_select_flutter ; https://pub.dev/packages/dropdown_search
### 7a. Input mask (tiền/ngày/số thẻ khi gõ)
Built-in: `TextInputFormatter` (FilteringTextInputFormatter + formatter tự viết) + `intl` NumberFormat – đủ cho mask đơn giản (số, tiền có dấu phân cách); mask nhiều mẫu thì nên dùng package.
Khuyên dùng: mask_text_input_formatter (ngày, số thẻ, SĐT theo mẫu `###-####`).
Thay thế: currency_text_input_formatter (tiền tệ theo locale); flutter_multi_formatter (thẻ, SĐT, tiền; publisher verified).
Số liệu (tra 2026-11-06): mask_text_input_formatter: v2.9.0 | pub 2024-02-15 (CŨ, ~21 tháng) | không publisher | L 1329 | P 160/160 | all | MIT | không discontinued ;; currency_text_input_formatter: v2.3.3 | pub 2026-11-01 | không publisher | L 293 | P 160/160 | all | MIT ;; flutter_multi_formatter: v2.13.11 | pub 2026-05-17 | softmaestri.com | L 614 | P 150/160 | all | MIT
Lưu ý: nếu muốn ưu tiên package còn publish trong 12 tháng thì chọn flutter_multi_formatter. Con trỏ nhảy khi sửa giữa chuỗi là lỗi hay gặp – test thủ công. Xem skill flutter-forms.
Nguồn: https://pub.dev/packages/mask_text_input_formatter ; https://pub.dev/packages/currency_text_input_formatter ; https://pub.dev/packages/flutter_multi_formatter
### 7b. Signature pad
Built-in: không có widget, nhưng tự viết khá đơn giản (GestureDetector + CustomPainter, xuất ảnh bằng PictureRecorder).
Khuyên dùng: signature.
Thay thế: hand_signature (nét mượt theo tốc độ, xuất SVG); tự viết.
Tránh nếu app thương mại lớn: syncfusion_flutter_signaturepad (license thương mại).
Số liệu (tra 2026-11-06): signature: v6.4.0 | pub 2026-07-28 | 4q.eu | L 663 | P 160/160 | all | MIT ;; hand_signature: v3.1.0+2 | pub 2025-07-06 | basecontrol.dev | L 306 | P 150/160 | all | MIT ;; syncfusion_flutter_signaturepad: v35.1.43 | pub 2026-11-03 | syncfusion.com | L 312 | P 150/160 | license trên pub.dev "unknown" (thương mại)
Lưu ý: Syncfusion Community License (trang syncfusion.com/products/communitylicense) chỉ cho: doanh thu <1 triệu USD/năm, <=5 developer, <=10 nhân viên, chưa nhận >3 triệu USD vốn ngoài; vượt thì phải mua license.
Nguồn: https://pub.dev/packages/signature ; https://pub.dev/packages/hand_signature ; https://pub.dev/packages/syncfusion_flutter_signaturepad ; https://www.syncfusion.com/products/communitylicense
### 7c. Rating bar
Built-in: không có; tự viết rất nhanh (Row các Icon + GestureDetector, thêm Semantics cho a11y).
Khuyên dùng: tự viết (30–40 dòng) hoặc flutter_rating_bar nếu cần nửa sao/kéo.
Thay thế: không tra thêm package khác (không xác minh).
Số liệu (tra 2026-11-06): flutter_rating_bar: v4.0.1 | pub 2022-05-18 (CŨ, ~4,5 năm) | sarbagyastha.com.np | L 2530 | P 150/160 | all | MIT | không discontinued
Lưu ý: nếu dùng flutter_rating_bar thì dùng chế độ chỉ-đọc cho hiển thị; không còn được publish nên tự viết an toàn hơn về lâu dài.
Nguồn: https://pub.dev/packages/flutter_rating_bar
### 7d. Color picker
Built-in: không có (chỉ có Colors/ColorScheme, không có hộp chọn màu).
Khuyên dùng: flex_color_picker.
Thay thế: flutter_colorpicker.
Số liệu (tra 2026-11-06): flex_color_picker: v4.0.0 | pub 2026-08-30 | rydmike.com | L 614 | P 160/160 | all | BSD-3 | cần Flutter >=3.47 ;; flutter_colorpicker: v1.1.0 | pub 2024-05-19 (CŨ) | không publisher | L 1026 | P 150/160 | all | MIT
Nguồn: https://pub.dev/packages/flex_color_picker ; https://pub.dev/packages/flutter_colorpicker
### 8a. Rich text editor
Built-in: không có (TextField chỉ văn bản thuần; `SelectableText.rich`/`Text.rich` chỉ để hiển thị).
Khuyên dùng: flutter_quill.
Thay thế: fleather (kiểu Quill khác, ít người dùng); super_editor/appflowy_editor KHÔNG khuyên (xem lưu ý).
Số liệu (tra 2026-11-06): flutter_quill: v11.6.0 | pub 2026-09-16 | bulletjournal.us | L 2158 | P 150/160 | A,I,Win,M,Lin (tag không có W dù README nói nhắm tới web) | MIT | không discontinued ;; fleather: v1.28.0 | pub 2026-08-24 | không publisher | L 195 | P 160/160 | all | MIT/BSD-3 ;; appflowy_editor: v6.2.0 | pub 2025-12-08 | appflowy.io | L 517 | P 60/160 | tag license mpl-2.0 + agpl-3.0 | không tag nền tảng ;; super_editor: v0.2.7 | pub 2024-06-11 (CŨ) | flutterbountyhunters.com | L 782 | P 60/160 | MIT | không tag nền tảng
Lưu ý: flutter_quill cần thêm 4 localizations delegate (kể cả FlutterQuillLocalizations) và flutter_quill_extensions để chèn ảnh/video; lưu dưới dạng Delta JSON (README khuyên không lưu HTML, chuyển đổi HTML/Markdown phải qua package thứ ba); dán rich text không hỗ trợ trên web. appflowy_editor: license kép MPL/AGPL cần legal đọc trước khi dùng (không xác minh điều khoản).
Nguồn: https://pub.dev/packages/flutter_quill (+trang) ; https://pub.dev/packages/fleather ; https://pub.dev/packages/appflowy_editor ; https://pub.dev/packages/super_editor
### 8b. Hiển thị Markdown
Built-in: không có (Text.rich phải tự parse).
Khuyên dùng: flutter_markdown_plus.
DISCONTINUED: flutter_markdown (flutter.dev) – trang ghi "This project has been discontinued", replacedBy = flutter_markdown_plus, bản cuối 0.7.7+1 publish 2025-05-06. Không dùng cho dự án mới.
Thay thế: gpt_markdown (chưa đọc README, không xác minh thiết kế cho nội dung stream/LaTeX); markdown_widget (TOC, code highlight, publish 2025-04-26 hơi cũ).
Số liệu (tra 2026-11-06): flutter_markdown_plus: v1.0.12 | pub 2026-07-10 | foresightmobile.com | L 152 | P 160/160 | all | BSD-3 | không discontinued ;; flutter_markdown: v0.7.7+1 | pub 2025-05-06 | flutter.dev | L 1473 | P 150/160 | DISCONTINUED (replacedBy flutter_markdown_plus) ;; gpt_markdown: v1.4.1 | pub 2026-11-04 | useval.io | L 341 | P 160/160 | all | BSD-3 ;; markdown_widget: v2.3.2+8 | pub 2025-04-26 (CŨ) | morn.fun | L 411 | P 160/160 | all | MIT
Lưu ý: flutter_markdown_plus là bản tiếp nối (maintainer Foresight Mobile) của package gốc, trang không nói có drop-in hay không -> đọc CHANGELOG khi migrate. Không hỗ trợ HTML inline; link phải tự xử lý qua onTapLink (url_launcher, kiểm tra scheme); chọn text cần selectable:true hoặc SelectionArea; LaTeX cần flutter_markdown_plus_latex.
Nguồn: https://pub.dev/packages/flutter_markdown (+trang) ; https://pub.dev/packages/flutter_markdown_plus (+trang) ; https://pub.dev/packages/gpt_markdown ; https://pub.dev/packages/markdown_widget
### 8c. Hiển thị HTML
Built-in: không có (WebView hoặc Text.rich tự parse; không nên tự parse HTML).
Khuyên dùng: flutter_widget_from_html (có _core nhẹ hơn nếu không cần video/iframe...).
Thay thế: flutter_widget_from_html_core; flutter_html (3.0.0, 90/160 P, tag nền tảng trống, publish 2025-03-11).
Số liệu (tra 2026-11-06): flutter_widget_from_html: v0.17.4 | pub 2026-09-08 | daohoangson.com | L 1140 | P 150/160 | all | MIT | cần Flutter >=3.32 ;; flutter_widget_from_html_core: v0.17.4 | pub 2026-09-08 | daohoangson.com | L 526 | P 160/160 | all | MIT ;; flutter_html: v3.0.0 | pub 2025-03-11 | sub6resources.com | L 2162 | P 90/160 | không có tag nền tảng | MIT
Lưu ý: HTML do người dùng/server đưa vào phải coi là không tin cậy (XSS khi dùng WebView; link/ảnh tải từ mạng) – xem skill flutter-security. Phần phụ thuộc cho video/iframe/svg trong từng gói: không xác minh.
Nguồn: https://pub.dev/packages/flutter_widget_from_html ; https://pub.dev/packages/flutter_widget_from_html_core ; https://pub.dev/packages/flutter_html
### 9a. Xem PDF
Built-in: không có.
Khuyên dùng: pdfrx.
Thay thế: pdfx; syncfusion_flutter_pdfviewer (tính năng nhiều nhưng license thương mại).
Số liệu (tra 2026-11-06): pdfrx: v2.12.0 | pub 2026-11-05 | espresso3389.jp | L 356 | P 160/160 | A,I,W,M,Win,Lin | MIT | không discontinued ;; pdfx: v2.11.0 | pub 2026-08-20 | serge.software | L 530 | P 160/160 | A,I,W,M,Win (không Linux) | MIT ;; syncfusion_flutter_pdfviewer: v35.1.43 | pub 2026-11-03 | syncfusion.com | L 1148 | P 140/160 | A,I,W,M,Win,Lin | license "unknown" (thương mại) ;; flutter_pdfview: v1.4.5 | pub 2026-08-03 | không publisher | L 751 | P 160/160 | A,I | MIT
Lưu ý: pdfrx cần Flutter >=3.47, iOS 15+, macOS 12+; bundle PDFium (Android/Linux/Windows qua native assets, iOS/macOS qua XCFramework) -> app nặng thêm (doc không nêu số liệu); build Windows cần Developer Mode. Syncfusion: "commercial license hoặc Community License" (điều kiện: xem 7b); web cần thêm script PdfJs vào index.html. native_pdf_view (cùng tác giả pdfx) publish 2022-02-10 -> bỏ.
Nguồn: https://pub.dev/packages/pdfrx (+trang) ; https://pub.dev/packages/pdfx ; https://pub.dev/packages/syncfusion_flutter_pdfviewer (+trang) ; https://pub.dev/packages/flutter_pdfview
### 9b. Tạo / in PDF
Built-in: không có.
Khuyên dùng: pdf (tạo) + printing (in/preview/chia sẻ), cùng publisher nfet.net.
Thay thế: syncfusion_flutter_pdf (thương mại, không tra riêng); gửi PDF sinh từ backend.
Số liệu (tra 2026-11-06): pdf: v3.13.1 | pub 2026-09-19 | nfet.net | L 3051 | P 160/160 | A,I,W,M,Win,Lin | Apache-2.0 | không discontinued ;; printing: v5.15.1 | pub 2026-09-19 | nfet.net | L 1810 | P 160/160 | A,I,W,M,Win,Lin | Apache-2.0
Lưu ý: font tiếng Việt phải nhúng font Unicode (font mặc định PDF không có dấu) – điều này là kiến thức chung, KHÔNG xác minh từ trang đã đọc. Tạo PDF dài nên chạy trong isolate.
Nguồn: https://pub.dev/packages/pdf ; https://pub.dev/packages/printing
### 10. WebView
Built-in: không có.
Khuyên dùng: webview_flutter (flutter.dev).
Thay thế: flutter_inappwebview (nhiều tính năng hơn, có Windows/web; nhưng publish 2024-10-08 > 12 tháng, 130/160 P).
Số liệu (tra 2026-11-06): webview_flutter: v4.14.1 | pub 2026-07-07 | flutter.dev | L 4534 | P 160/160 | A,I,M | BSD-3 | không discontinued ;; flutter_inappwebview: v6.1.5 | pub 2024-10-08 (CŨ, ~13 tháng) | inappwebview.dev | L 2854 | P 130/160 | A,I,W,M,Win | Apache-2.0
Lưu ý: webview_flutter: Android SDK 24+, iOS 13+, macOS 10.15+; Android mặc định Texture Layer Hybrid Composition; POST có header tuỳ chỉnh không hỗ trợ trên Android (dùng loadHtmlString); trang không nêu INTERNET/cleartext/web (không xác minh; web và Windows/Linux không xác minh). Bảo mật: giới hạn NavigationDelegate theo allowlist, bật JS khi cần – xem skill flutter-security.
Nguồn: https://pub.dev/packages/webview_flutter (+trang) ; https://pub.dev/packages/flutter_inappwebview
### 11a. Bản đồ (Google Maps vs OpenStreetMap)
Built-in: không có.
Khuyên dùng: google_maps_flutter nếu cần chất lượng/Street View/POI Google và chấp nhận key + billing; flutter_map (OSM) nếu muốn không khoá nhà cung cấp, đa nền tảng.
Thay thế: maplibre_gl (bản đồ vector, publisher maplibre.org); mapbox_maps_flutter (cần token Mapbox).
Số liệu (tra 2026-11-06): google_maps_flutter: v2.19.0 | pub 2026-10-14 | flutter.dev | L 4630 | P 150/160 | A,I,W | BSD-3 | không discontinued ;; flutter_map: v8.3.2 | pub 2026-08-27 | fleaflet.dev | L 2183 | P 160/160 | A,I,W,M,Win,Lin | BSD-3 | không discontinued ;; maplibre_gl: v0.28.0 | pub 2026-11-03 | maplibre.org | L 137 | P 160/160 | A,I,W | BSD-3 ;; mapbox_maps_flutter: v3.34.2 | pub 2026-11-03 | mapbox.com | L 386 | P 160/160 | A,I,W | BSD-3/MIT ;; flutter_map_marker_cluster: v8.2.2 | pub 2025-09-23 | không publisher | L 224 | P 150/160 | all | BSD-3 ; latlong2 v0.10.1 | 2026-04-27 | femtopedia.de
Lưu ý: Google: Android SDK 24+, iOS 15+; cần API key (Android: meta-data `com.google.android.geo.API_KEY` trong <application>; iOS qua README google_maps_flutter_ios; web: Maps JavaScript API); bản iOS mặc định là "legacy", chưa hỗ trợ Swift Package Manager; billing/giá KHÔNG xác minh. OSM tile server miễn phí có chính sách: User-Agent định danh riêng, cấm tải trước/lưu offline hàng loạt, tôn trọng cache header (>=7 ngày), không ẩn attribution, có thể bị chặn -> production nên dùng nhà cung cấp tile trả phí/tự host (giá, nhà cung cấp cụ thể: không xác minh). flutter_map không cần key ở thư viện; cache tile qua flutter_map_cache (v2.1.1, publish 2026-10-31, joscha-eckert.de). Ghi chú: các tag nền tảng chỉ lấy từ pub.dev.
Nguồn: https://pub.dev/packages/google_maps_flutter (+trang) ; https://pub.dev/packages/google_maps_flutter_android (+trang) ; https://pub.dev/packages/flutter_map (+trang) ; https://operations.osmfoundation.org/policies/tiles/ ; https://pub.dev/packages/maplibre_gl ; https://pub.dev/packages/mapbox_maps_flutter
### 11b. Lấy vị trí (geolocator)
Built-in: không có.
Khuyên dùng: geolocator (Baseflow).
Thay thế: location (bernos.dev).
Số liệu (tra 2026-11-06): geolocator: v14.1.2 | pub 2026-10-19 | baseflow.com | L 6135 | P 160/160 | A,I,W,M,Win,Lin | MIT | không discontinued ;; location: v10.0.2 | pub 2026-07-23 | bernos.dev | L 3213 | P 150/160 | A,I,W,M,Win,Lin | MIT
Lưu ý: Android: ACCESS_COARSE_LOCATION (+ACCESS_FINE_LOCATION nếu cần chính xác), xin cả hai trong một lần trên Android 12+; nền cần ACCESS_BACKGROUND_LOCATION (Android 10+), FOREGROUND_SERVICE_LOCATION (Android 14+, plugin tự merge); compileSdk 35. iOS: NSLocationWhenInUseUsageDescription; nền: NSLocationAlwaysAndWhenInUseUsageDescription + Background Modes location (có thể bỏ "Always" bằng macro BYPASS_PERMISSION_LOCATION_ALWAYS=1). Web chỉ chạy HTTPS. Vị trí nền bị Play Console/App Store soi kỹ – xem skill flutter-permissions.
Nguồn: https://pub.dev/packages/geolocator (+trang) ; https://pub.dev/packages/location
### 11c. Geocoding
Built-in: không có.
Khuyên dùng: geocoding (Baseflow; dùng geocoder có sẵn của hệ điều hành, miễn phí).
Thay thế: gọi HTTP trực tiếp tới dịch vụ geocoding (Google Geocoding API / Nominatim...) từ backend hoặc client tự viết – dùng khi cần web, autocomplete địa chỉ, hoặc kết quả ổn định (không xác minh điều khoản/giá từng dịch vụ).
Số liệu (tra 2026-11-06): geocoding: v5.0.1 | pub 2026-10-28 | baseflow.com | L 1392 | P 160/160 | A,I,M (không web) | MIT | không discontinued
Lưu ý: bị giới hạn bởi geocoder nền tảng; PlatformException(IO_ERROR) thường là chạm rate limit; Android cần Google Play Services (có thể không dùng được ở một số quốc gia). Không có package tốt cho autocomplete địa chỉ/Places đã được xác minh -> tự viết lớp gọi API.
Nguồn: https://pub.dev/packages/geocoding (+trang)
