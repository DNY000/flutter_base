# Flutter animation – mẫu code, Lottie/Rive, test

Ví dụ ✔ = đã chạy `flutter analyze` + `flutter test` trên Flutter 3.47.8 (2026-11-11). ◻ = chưa chạy.

## 1. Staggered (nhiều bước trên 1 controller) ✔
```dart
late final _c = AnimationController(vsync: this, duration: Durations.long2);
late final _fadeCurve = CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.4, curve: Curves.easeOut));
late final _slideCurve = CurvedAnimation(parent: _c, curve: const Interval(0.2, 0.8, curve: Easing.emphasizedDecelerate));
late final _slide = Tween(begin: const Offset(0, .1), end: Offset.zero).animate(_slideCurve);

@override
void initState() { super.initState(); _c.forward(); }
@override
void dispose() { _fadeCurve.dispose(); _slideCurve.dispose(); _c.dispose(); super.dispose(); }   // CurvedAnimation cũng phải dispose

@override
Widget build(BuildContext context) =>
    FadeTransition(opacity: _fadeCurve, child: SlideTransition(position: _slide, child: const CardContent()));
```
State cần `with SingleTickerProviderStateMixin` (nhiều controller → `TickerProviderStateMixin`).

## 2. Giảm chuyển động ✔
```dart
MediaQuery.disableAnimationsOf(context)
    ? const Icon(Icons.hourglass_empty)        // bản tĩnh
    : const CircularProgressIndicator()        // bản động
```
Animation trang trí/lặp: cờ true → bỏ hoặc duration 0.

## 3. Lottie / Rive ◻ (chưa chạy – cần package + file asset)
- Chọn package (Lottie, Rive, confetti, hiệu ứng khai báo): tình trạng bảo trì, yêu cầu phiên bản Flutter, kích thước app → skill `flutter-widget-packages` (`references/feedback-animation-responsive.md`); hoạt ảnh đơn giản dùng implicit animation built-in, không thêm package.
- File trong assets (không tải mạng khi không cần), kích thước nhỏ; file chứa chữ → khó dịch, tránh chữ trong animation.
- Điều khiển bằng controller khi cần đồng bộ với state (`Lottie.asset(..., controller: _c, onLoaded: (c) => _c.duration = c.duration)`);
  animation lặp trang trí → `repeat: true` nhưng tắt khi `disableAnimations`.
- Nhiều Lottie trong list → nặng; dùng ảnh tĩnh cho item ngoài màn hình hoặc chỉ chạy khi hiển thị; cân nhắc tuỳ chọn render cache của package nếu version hỗ trợ.

## 4. Test
- `pumpAndSettle()` **timeout** khi có animation lặp vô hạn (loading spinner, Lottie repeat) – ✔ xác nhận: sau `pump(300ms)`
  `tester.binding.hasScheduledFrame` vẫn true. Dùng `pump(const Duration(milliseconds: 300))` từng bước, hoặc tắt animation trong test:
  `MediaQuery(data: MediaQueryData(disableAnimations: true), child: app)` (chỉ có tác dụng nếu code tôn trọng cờ này – ✔ với mẫu mục 2).
- Kiểm tra trạng thái giữa chừng ✔ (đọc đúng `FadeTransition` của widget mình – `MaterialApp` có sẵn nhiều `FadeTransition` khác, nên dùng `find.descendant`):
```dart
await tester.pumpWidget(app(const Staggered()));
await tester.pump(const Duration(milliseconds: 100));
final fade = find.descendant(of: find.byType(Staggered), matching: find.byType(FadeTransition));
expect(tester.widget<FadeTransition>(fade).opacity.value, inInclusiveRange(0.01, 0.99));
await tester.pumpAndSettle();                       // animation hữu hạn → settle được
expect(tester.widget<FadeTransition>(fade).opacity.value, 1.0);
await tester.pumpWidget(const SizedBox());          // gỡ widget: controller phải dispose, không còn ticker rò rỉ
```
- Debug chậm để nhìn: `timeDilation = 5.0` (`package:flutter/scheduler.dart`) – chỉ khi debug, không commit.
