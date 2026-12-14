---
name: flutter-widget-packages
description: Chọn package có sẵn thay vì tự viết widget đặc thù – built-in Flutter trước, rồi package đã kiểm tra trên pub.dev (còn bảo trì, publisher, license, hợp Flutter của dự án), tự viết là cuối cùng. Dùng khi cần biểu đồ, lịch, date picker, phân trang, skeleton, carousel, QR, OTP, PDF, bản đồ…, hỏi "có package nào cho…", review PR thêm dependency UI, package bị discontinued. Có danh mục tra 2026-11-06 và script pubdev_check.py.
---

# Dùng package có sẵn thay vì tự viết widget

Nguồn: pub.dev (API + trang từng package), api.flutter.dev (widget built-in), tra ngày 2026-11-06 bởi nhiều lượt nghiên cứu độc lập; số liệu từng package ở `references/` (cũ dần – kiểm tra lại bằng `scripts/pubdev_check.py`).
Việc thêm dependency = quyết định của người dùng (kit: hỏi trước khi thêm package). Phiên bản Flutter của dự án: đọc `.fvmrc` (nếu dự án có skill `flutter-fvm` thì theo skill đó).

## Nhận diện trước
Dự án đã có package cho nhu cầu này chưa? Tìm trong `pubspec.yaml` và `lib/`; có rồi thì dùng cái đó, không thêm cái thứ hai cùng chức năng.

## Quy trình (theo thứ tự – dừng ở bước đầu tiên giải quyết được)
1. **Built-in của Flutter đủ không?** Mỗi mục trong `references/` có dòng "Built-in" (vd. `showDatePicker`, `RefreshIndicator`, `ReorderableListView`, `Autocomplete`, `DropdownMenu`, `InteractiveViewer`, `Badge`, `SegmentedButton`, `HapticFeedback`). Đủ → dùng, không thêm dependency.
2. **Tự viết** chỉ khi thuộc nhóm "đơn giản / không có package đạt tiêu chí"; **không tự viết** lịch, rich text editor, PDF, QR, bản đồ, video/audio, WebView, nén/cắt ảnh, thuật toán mã hoá (danh sách đầy đủ: `references/decision-guide.md` §3).
3. **Chọn package từ danh mục** (bảng tra nhanh: `references/quick-table.md`), rồi chạy `python3 .claude/skills/flutter-widget-packages/scripts/pubdev_check.py <tên> [<phương án thay thế>]` (đọc `.fvmrc` để so phiên bản Flutter; thêm `--strict` để thoát 1 khi có cờ nặng).
   Cần mạng – không có mạng thì nói rõ là chưa kiểm tra lại, đừng dùng số liệu cũ như mới.
4. **Đọc cờ** (bảng đầy đủ: `references/decision-guide.md` §1): 
   - `DISCONTINUED`/`REPLACED_BY`/`NOT_DART3`/`NO_ANDROID`/`NO_IOS` → loại; `STALE` → loại trừ Dart thuần ổn định (ghi rủi ro).
   - `FLUTTER_TOO_OLD` → ghim bản cũ tương thích hoặc đổi package, không tự nâng Flutter vì một widget.
   - `LICENSE_UNKNOWN` hoặc license thương mại/copyleft → dừng, **hỏi người dùng/pháp lý**.
   - `UNVERIFIED_PUBLISHER`/`LOW_POINTS` → xem repo, cân nhắc phương án có publisher verified.
5. **Hỏi người dùng** trước khi thêm: tên package + vì sao không dùng built-in, số liệu (phiên bản, ngày publish, publisher, license), phụ thuộc nặng/native (kích thước app), quyền hệ thống cần xin (skill `flutter-permissions`).
   Chỉ khi đồng ý mới thêm bằng `fvm flutter pub add <tên>` (người dùng chạy).
6. **Bọc trong widget của dự án** (vd. `lib/.../widgets/app_<tên>.dart`): màu/chữ/khoảng cách lấy từ theme/token, không rải API của package khắp màn hình.
   Nhờ vậy đổi package chỉ sửa một chỗ, test một chỗ.
7. **Test + đo**: widget test cho lớp bọc (không gọi mạng/plugin thật – skill `flutter-testing`); package có hoạt ảnh vô hạn thì `pump(duration)`.
   Package vẽ nhiều lớp (Lottie, SVG, chart, blur, shimmer) → đo profile mode trên máy thật (skill `flutter-performance`); đừng bọc `Opacity`/`ShaderMask`/`BackdropFilter` quanh vùng lớn.
8. **Ghi lại quyết định** (dev memory) khi chọn ngoài danh mục hoặc chấp nhận ngoại lệ (STALE, license).

## Việc → đọc file nào (thư mục `references/`)
| Việc | Đọc |
|---|---|
| Biết nhu cầu, cần biết built-in/package nào (bảng 1 dòng/nhu cầu) | [quick-table.md](references/quick-table.md) |
| Biểu đồ, gauge, lịch, chọn ngày giờ, timeline, stepper | [data-calendar.md](references/data-calendar.md) |
| Phân trang, pull-to-refresh, masonry, sticky header, swipe, kéo-thả, carousel, skeleton, bottom sheet | [lists-scroll-layout.md](references/lists-scroll-layout.md) |
| Ảnh, video/audio, QR, OTP/input, rich text, PDF, WebView, bản đồ | [media-input-docs-maps.md](references/media-input-docs-maps.md) |
| Toast, tooltip, onboarding, Lottie/Rive, SVG/icon, badge, responsive, mạng/nhắc cập nhật, haptic | [feedback-animation-responsive.md](references/feedback-animation-responsive.md) |
| Package đòi Flutter mới hơn `.fvmrc` (cờ `FLUTTER_TOO_OLD`) – bảng package ↔ Flutter tối thiểu | [flutter-compat.md](references/flutter-compat.md) |
| Ý nghĩa từng cờ, cách chạy lại số liệu, khi nào tự viết, phát hiện chung (Flutter 3.47 tách `material_ui`, kích thước app, license) | [decision-guide.md](references/decision-guide.md) |

## Lưu ý chung (ảnh hưởng mọi lựa chọn – chi tiết ở decision-guide §4)
- Flutter 3.47 tách Material/Cupertino thành `material_ui`/`cupertino_ui`: import cũ vẫn chạy; nhiều bản mới của package UI đòi Flutter ≥ 3.44/3.47 → dự án ghim Flutter cũ dùng bản tương thích (`flutter-compat.md`).
- Package **Dart thuần ít cập nhật** rủi ro thấp; **plugin native** lâu không cập nhật rủi ro cao hơn nhiều. Phụ thuộc nặng (rive_native, pdfrx, media_kit, ML Kit) kéo theo kích thước app.
- Quyền/cấu hình native của plugin (camera, ảnh, vị trí, micro) → `flutter-permissions`; form/OTP/mask → `flutter-forms`; icon/SVG có mask → quy tắc biên dịch SVG trong `references/feedback-animation-responsive.md`.

## Kiểm tra xong
- [ ] Đã xét built-in và package sẵn có trong `pubspec.yaml` trước khi đề xuất package mới.
- [ ] Đã chạy `pubdev_check.py` (hoặc nói rõ không có mạng); không còn cờ nặng chưa giải thích.
- [ ] Người dùng đã đồng ý thêm package; license/quyền/kích thước app đã nêu.
- [ ] Bọc trong widget của dự án, dùng token/theme; có widget test cho lớp bọc; đã đo hiệu năng nếu package vẽ nhiều lớp.
- [ ] `pubspec.yaml` + `pubspec.lock` cập nhật cùng nhau, `fvm flutter analyze` sạch; quyết định ngoại lệ đã ghi lại.
