---
name: flutter-accessibility
description: Accessibility (a11y) cho Flutter theo WCAG 2.1 AA – Semantics cho TalkBack/VoiceOver, vùng chạm, tương phản, cỡ chữ lớn, thứ tự focus, giảm chuyển động, kèm test bằng accessibility guideline của flutter_test. Dùng khi tạo/sửa/review UI, widget tuỳ biến (GestureDetector, InkWell, CustomPaint), form/dialog, chữ tràn hoặc RenderFlex overflowed khi tăng cỡ chữ. (Cách viết widget test → flutter-testing)
---

# Flutter accessibility

Nguồn: docs.flutter.dev/ui/accessibility-and-internationalization/accessibility, WCAG 2.1 AA, Material/HIG guidelines.
Phạm vi: áp dụng cho **widget mới/sửa trong task**; không tự sửa a11y toàn app – ghi đề xuất riêng.

## 1. Quy tắc bắt buộc
| # | Quy tắc | Cách làm |
|---|---|---|
| 1 | Mọi phần tử **bấm được** có tên đọc được + vai trò | Dùng widget chuẩn (`IconButton(tooltip:)`, `ElevatedButton`, `ListTile`…). `GestureDetector`/`InkWell` tuỳ biến → bọc `Semantics(button: true, label: 'actionLabel'.tr(), onTap: ...)` |
| 2 | Vùng chạm ≥ **48×48 dp** (Android) / 44×44 pt (iOS) | `IconButton` mặc định đủ; icon nhỏ tự vẽ → `SizedBox`/`ConstrainedBox(minWidth: 48, minHeight: 48)` hoặc `padding` |
| 3 | Ảnh có ý nghĩa → mô tả; ảnh trang trí → ẩn | `Image(semanticLabel: ...)`; trang trí: `excludeFromSemantics: true` / `ExcludeSemantics` |
| 4 | Tương phản: chữ thường ≥ **4.5:1**, chữ lớn (WCAG: ≥18pt ≈ 24dp, hoặc ≥14pt ≈ 18.7dp bold; `textContrastGuideline` dùng ngưỡng 18/14 logical px – lỏng hơn WCAG) và icon/viền thành phần ≥ **3:1** | Dùng màu theme; kiểm tra màu mới trước khi thêm token |
| 5 | **Không chỉ dùng màu** để báo trạng thái (đỏ = lỗi, xanh = xong) | Thêm icon/chữ; `Semantics(value:)` cho trạng thái |
| 6 | Chịu được **cỡ chữ lớn** (text scale tới 2.0) | Không cố định chiều cao chứa Text; `Flexible`/xuống dòng; không ép `textScaler: TextScaler.noScaling` toàn app. Nếu buộc giới hạn: `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.5–2.0)` ở phạm vi nhỏ |
| 7 | Nhóm thông tin liên quan đọc **một lần** | `MergeSemantics` cho card/hàng gồm icon + tiêu đề + giá trị; `ListTile` tự gộp |
| 8 | Trạng thái điều khiển được đọc đúng | `Semantics(selected:, checked:, toggled:, enabled:, expanded:)` cho widget tự vẽ (tab, chip, switch tuỳ biến) |
| 9 | Lỗi form, toast, kết quả thao tác được **thông báo** | `TextFormField` lỗi qua `errorText` (tự đọc); thông báo tự vẽ → `Semantics(liveRegion: true)` hoặc `SemanticsService` (API: ghi chú dưới bảng) |
| 10 | Thứ tự focus/đọc hợp lý | Theo thứ tự hiển thị; khi bố cục `Stack` làm sai thứ tự → `FocusTraversalGroup` + `OrderedTraversalPolicy`/`Semantics(sortKey: OrdinalSortKey(n))` |
| 11 | Tôn trọng **giảm chuyển động** | `MediaQuery.disableAnimationsOf(context)` → bỏ/rút ngắn animation trang trí, không tự chạy carousel |
| 12 | Label a11y cũng phải **dịch** | Label/tooltip/semanticLabel qua l10n của dự án (skill `flutter-i18n` nếu có) – không hardcode tiếng Anh |
| 13 | **identifier ≠ label**: `Semantics(identifier:)` là mã cho auto test (Maestro/`find.bySemanticsIdentifier`), người dùng không nghe thấy | identifier cố định, không dịch, chỉ cho phần tử flow cần chạm/assert; label vẫn đủ và dịch (quy ước: `flutter-testing` → `references/tool-maestro-selectors.md`) |

Ghi chú hàng 9 – API thông báo bằng `SemanticsService`: `announce(msg, TextDirection.ltr)` (≤ 3.35) / `sendAnnouncement(View.of(context), msg, Directionality.of(context))` (Flutter mới – `announce` đã deprecated).

## 2. Việc → đọc file nào
| Việc | Đọc |
|---|---|
| Viết Semantics cho widget tự vẽ, MergeSemantics, chart, giá trị đổi liên tục | [references/patterns.md](references/patterns.md) §1 |
| Viết test a11y (`meetsGuideline`, text scale 2.0, `matchesSemantics`, thông báo) | [references/patterns.md](references/patterns.md) §2 |
| Giảm chuyển động (`disableAnimations`) trong widget và test | [references/patterns.md](references/patterns.md) §3 |
| Kiểm tay bằng TalkBack/VoiceOver, checklist review | [references/patterns.md](references/patterns.md) §4–5 |

Kiểm nhanh: `flutter analyze` rồi `flutter test` cho file test màn hình đã thêm `meetsGuideline`.

## Xong khi
- [ ] Mọi phần tử bấm được trong diff có tên đọc được + vai trò, vùng chạm ≥ 48dp.
- [ ] Trạng thái không chỉ bằng màu; label/tooltip qua l10n; chữ không tràn ở text scale 2.0.
- [ ] Widget test của màn hình mới có `meetsGuideline` (tap target, label, contrast) và `flutter test` xanh.
- [ ] Phần kiểm tay (TalkBack/VoiceOver) đã làm thì ghi vào báo cáo, chưa làm thì ghi rõ "chưa kiểm tay".
