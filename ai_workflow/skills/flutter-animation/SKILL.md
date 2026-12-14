---
name: flutter-animation
description: Animation Flutter mượt và đúng cách – chọn implicit/explicit/Hero/page transition/Lottie-Rive, quản lý AnimationController (vsync, dispose), giảm rebuild, staggered, tôn trọng "giảm chuyển động", dùng duration/curve của design system, test không treo pumpAndSettle. Dùng khi thêm hiệu ứng, chuyển màn hình, skeleton động, animation giật hoặc rò rỉ controller, làm theo motion trong Figma.
---

# Flutter animation

Nguồn: docs.flutter.dev/ui/animations (implicit, tutorial, staggered, hero, physics), Material 3 motion.

## 1. Chọn loại animation
| Nhu cầu | Dùng |
|---|---|
| Đổi 1 thuộc tính khi state đổi (màu, kích thước, padding, opacity) | **Implicit**: `AnimatedContainer`, `AnimatedOpacity`, `AnimatedAlign`, `AnimatedPadding`, `AnimatedDefaultTextStyle` |
| Thay widget A bằng B | `AnimatedSwitcher` (đặt `key` khác nhau cho A/B), `AnimatedCrossFade` |
| Giá trị tuỳ ý (số đếm, góc) không có widget Animated sẵn | `TweenAnimationBuilder<T>` |
| Lặp, điều khiển (play/pause/reverse), nối nhiều bước, theo cử chỉ | **Explicit**: `AnimationController` + `*Transition` (`FadeTransition`, `SlideTransition`, `ScaleTransition`, `RotationTransition`, `SizeTransition`) hoặc `AnimatedBuilder` |
| Phần tử bay từ màn A sang B | `Hero(tag: 'item-$id')` (tag duy nhất trên mỗi màn) |
| Chuyển màn hình | Theo dự án (PageRouteBuilder chung / `pageTransitionsTheme` / go_router `CustomTransitionPage`) – không tự chế mỗi màn một kiểu |
| Kéo thả, vuốt có quán tính, lò xo | `AnimationController.animateWith(SpringSimulation(...))` / physics |
| Minh hoạ phức tạp từ designer | `lottie` / `rive` (theo package dự án có) |
| Danh sách thêm/xoá item | `AnimatedList` / `SliverAnimatedList` |
Ưu tiên cái đơn giản nhất đáp ứng được thiết kế (implicit trước explicit).

## 2. Quy tắc bắt buộc
- `AnimationController` (và `CurvedAnimation` tự tạo) tạo trong `initState`/`late final` với `vsync: this` (`SingleTickerProviderStateMixin`, nhiều controller → `TickerProviderStateMixin`),
  **dispose** trong `dispose()`. Không tạo controller trong `build`.
- Không `setState` mỗi tick để animate – dùng `*Transition`/`AnimatedBuilder(animation:, child:)`; phần không đổi đưa vào `child`.
- Giá trị đổi liên tục cạnh nội dung tĩnh → `RepaintBoundary` quanh phần động (kiểm bằng DevTools – skill `flutter-performance`).
- Tránh `Opacity` widget animate → `FadeTransition`/`AnimatedOpacity`; tránh animate `ClipPath`/`BackdropFilter` lớn.
- Duration/curve theo design system: token dự án, hoặc Material 3 (`Durations.short4`, `Durations.medium2`, `Easing.emphasizedDecelerate`…)
  thay vì số tuỳ ý rải rác. Figma có spec motion → làm đúng spec.
- **Giảm chuyển động**: `MediaQuery.disableAnimationsOf(context)` true → bỏ animation trang trí / dùng duration 0; không tự chạy carousel/hiệu ứng lặp.
- Animation lặp (`repeat()`) phải dừng khi widget không hiển thị (tab khác, pop) – dispose hoặc `stop()`; `TickerMode` tự tắt ticker trong tab ẩn nếu dùng đúng vsync.
- Sau `await controller.forward()` trong widget → kiểm tra `mounted` trước khi dùng context.

## 3. Việc → đọc file nào
| Việc | Đọc |
|---|---|
| Staggered (fade + slide trên 1 controller, dispose `CurvedAnimation`) | [references/patterns.md](references/patterns.md) §1 |
| Tôn trọng "giảm chuyển động" | [references/patterns.md](references/patterns.md) §2 |
| Lottie / Rive, chọn package, nhiều animation trong list | [references/patterns.md](references/patterns.md) §3 |
| Test: `pumpAndSettle` treo, đọc giá trị giữa chừng, `timeDilation` | [references/patterns.md](references/patterns.md) §4 |

## Xong khi
- [ ] Mọi `AnimationController`/`CurvedAnimation` tự tạo đều có `dispose`, `vsync: this`, không tạo trong `build`.
- [ ] Không `setState` mỗi tick; phần tĩnh nằm trong `child`; animation lặp dừng khi widget ẩn.
- [ ] Duration/curve theo token/Material 3/spec Figma; animation trang trí tôn trọng `disableAnimationsOf`.
- [ ] Test không dùng `pumpAndSettle` với animation vô hạn; `flutter analyze` + `flutter test` xanh.
