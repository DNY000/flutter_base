# Quyết định chọn package – cờ pubdev_check, kiểm tra số liệu, khi nào tự viết, phát hiện chung

Chi tiết tách từ SKILL.md (quy trình 8 bước nằm ở SKILL.md). Số liệu tra 2026-11-06.

## 1. Đọc cờ của `pubdev_check.py` (bước 4 của quy trình)
| Cờ | Xử lý |
|---|---|
| `DISCONTINUED`, `REPLACED_BY` | **Loại**; dùng gói thay thế được ghi |
| `STALE` (> 12 tháng) | Loại, trừ khi là Dart thuần ổn định không đụng native (vd. mã hoá QR, giải mã BlurHash) – khi đó ghi rõ rủi ro cho người dùng |
| `FLUTTER_TOO_OLD` | Bản mới nhất đòi Flutter cao hơn `.fvmrc`: ghim bản cũ hơn tương thích (xem bản `pub` chọn trong `pubspec.lock`, đọc CHANGELOG) hoặc đổi package; không tự nâng Flutter vì một widget |
| `NOT_DART3`, `NO_ANDROID`, `NO_IOS` | Loại |
| `LICENSE_UNKNOWN`, license thương mại/copyleft (Syncfusion cần Community/commercial license, AGPL/MPL) | Dừng, **hỏi người dùng/pháp lý** trước khi đề xuất |
| `UNVERIFIED_PUBLISHER`, `LOW_POINTS` | Không loại ngay; xem repo (issue, commit gần đây), cân nhắc phương án có publisher verified |

## 2. Kiểm tra lại số liệu (pub.dev đổi từng tuần)
`python3 .claude/skills/flutter-widget-packages/scripts/pubdev_check.py fl_chart table_calendar --strict` – in phiên bản, ngày publish, publisher, likes, pub points, nền tảng, license, ràng buộc SDK và cờ; `--strict` thoát 1 nếu có cờ nặng (DISCONTINUED, STALE, NOT_DART3, thiếu Android/iOS, FLUTTER_TOO_OLD); `--flutter 3.32.8` ép bản Flutter; `--json` cho công cụ. Cần mạng; không có mạng → nói rõ là chưa kiểm tra lại, đừng dùng số liệu cũ như mới.

## 3. Khi nào tự viết (không thêm dependency)
- Đơn giản (~vài chục dòng): rating bar, progress vòng/thanh có style riêng, loading overlay, timeline/stepper dạng chấm, chip/tag input, bộ chọn giờ dạng bánh xe (`ListWheelScrollView`), sparkline.
- Không có package đạt tiêu chí (đã tra): chip/tag input, autocomplete địa chỉ (Places), gauge/progress hiện đại ít bảo trì…
- Thiết kế quá đặc thù so với package: trước hết thử chỉnh qua builder/theme của package (vd. `CalendarBuilders` của `table_calendar`).
- **KHÔNG tự viết**: lịch (locale, range, múi giờ), editor rich text, PDF, quét/sinh QR, bản đồ, video/audio, WebView, nén/cắt ảnh, thuật toán (QR, mã hoá).

## 4. Phát hiện chung khi tra (ảnh hưởng mọi lựa chọn)
- **Flutter 3.47 (2026-08) tách Material/Cupertino thành `material_ui` / `cupertino_ui`**: import cũ `package:flutter/material.dart` vẫn chạy ở 3.47; nhiều bản mới nhất của package UI đòi Flutter ≥ 3.44/3.47 (vd. `flutter_slidable` 5.x, `pinput` 7, `image_cropper` 13, `pdfrx` 2.12, `phone_form_field` 12, `multi_dropdown` 4, `flex_color_picker` 4, `calendar_date_picker2` 4). Dự án ghim Flutter cũ hơn phải dùng bản tương thích (cờ `FLUTTER_TOO_OLD`) – bảng package nào cần Flutter nào: `references/flutter-compat.md`.
- Package **Dart thuần ít cập nhật** (mã hoá QR, giải mã BlurHash) rủi ro thấp; **plugin native** lâu không cập nhật (camera, WebView, scanner) rủi ro cao hơn nhiều.
- Phụ thuộc nặng kéo theo kích thước app: `rive_native`, PDFium của `pdfrx`, libmpv của `media_kit`, ML Kit của `mobile_scanner` (đo bằng `fvm flutter build apk --analyze-size`, người dùng chạy).
- License thương mại: Syncfusion (Community License chỉ khi doanh thu < 1 triệu USD/năm và ≤ 5 developer) → hỏi trước; `appflowy_editor` (MPL + AGPL) → pháp lý đọc.
- Quyền và cấu hình native của plugin (camera, ảnh, vị trí, micro) → skill `flutter-permissions`; tác động hiệu năng → skill `flutter-performance`; form/OTP/mask → skill `flutter-forms`; icon/SVG có mask → quy tắc biên dịch SVG trong `references/feedback-animation-responsive.md`.

## Kiểm tra xong
- [ ] Mọi cờ nặng của package đề xuất đã được xử lý theo bảng §1 hoặc giải thích với người dùng
- [ ] Đã nêu rủi ro (STALE Dart thuần, license, kích thước app) khi chọn ngoại lệ
