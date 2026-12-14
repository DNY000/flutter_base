# Flutter accessibility – mẫu code, test, kiểm tay

Ví dụ ✔ = đã chạy `flutter analyze` + `flutter test` trên Flutter 3.47.8 (2026-11-11). ◻ = chưa chạy.

## 1. Mẫu widget ✔
```dart
// (l10n = AppLocalizations.of(context)! hoặc cơ chế dịch của dự án)
// Vùng bấm tự vẽ: có vai trò button, tên, vùng chạm đủ lớn
Semantics(
  button: true,
  label: l10n.addToCart,
  child: InkWell(
    onTap: onAdd,
    child: const SizedBox(width: 48, height: 48, child: Icon(Icons.add, size: 20)),
  ),
);

// Card thống kê đọc thành 1 câu: "Tổng thời gian giao, 45 phút"
MergeSemantics(
  child: Row(children: [
    const ExcludeSemantics(child: Icon(Icons.timer)),   // icon trang trí
    Text(l10n.deliveryTime),
    Text(l10n.minutesCount(minutes)),
  ]),
);
```
Mẫu còn lại ◻ (cùng API, chưa có test riêng):
```dart
// Giá trị đổi liên tục (đồng hồ bấm giờ): không đọc mỗi giây, cung cấp nhãn khi focus
Semantics(label: l10n.elapsedTime, value: formatDuration(elapsed), child: ExcludeSemantics(child: clockText));

// Chart/CustomPaint: screen reader không đọc được nét vẽ → mô tả tóm tắt
Semantics(label: l10n.revenueChartSummary(from: 70, to: 68), child: chart);
```

## 2. Test tự động (thêm vào widget test của màn hình đã sửa) ✔
```dart
testWidgets('màn hình X đạt guideline a11y', (tester) async {
  // testWidgets đã bật Semantics sẵn (semanticsEnabled: true) – không cần ensureSemantics()
  await pumpApp(tester, const XScreen());   // helper chuẩn ở test/helpers/ (skill flutter-testing)
  await tester.pumpAndSettle();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
});
```
Cỡ chữ lớn – bắt `RenderFlex overflowed`. Lưu ý: `Row` rộng cả màn hình thường KHÔNG tràn ở 2.0, nên test phải đặt
trong bề rộng hẹp (hoặc kích thước máy nhỏ) mới có tác dụng; bản dưới đã chạy ✔ (bản `Text` cứng tràn, bản `Flexible` không):
```dart
testWidgets('không vỡ layout ở text scale 2.0', (tester) async {
  tester.platformDispatcher.textScaleFactorTestValue = 2.0;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(width: 200, child: Row(children: [
    Flexible(child: Text('Thời gian giao hàng dự kiến')), Text('45 phút')])))));
  expect(tester.takeException(), isNull);   // đổi Flexible thành Text thường → có RenderFlex overflow
});
```
Tìm theo nhãn: `find.bySemanticsLabel('...')` ✔. Xác nhận cờ ✔ (matcher so khớp TOÀN BỘ cờ, nên phải khai đủ):
```dart
expect(tester.getSemantics(find.bySemanticsLabel('Add to cart')),
    matchesSemantics(isButton: true, label: 'Add to cart', hasTapAction: true,
        hasFocusAction: true, isFocusable: true, hasEnabledState: false));
```
Thông báo tự vẽ: `SemanticsService.sendAnnouncement(View.of(context), msg, Directionality.of(context))` ✔ (gọi được trên 3.47.8).

## 3. Giảm chuyển động ✔
```dart
// Widget: bỏ hiệu ứng trang trí khi người dùng bật "giảm chuyển động"
MediaQuery.disableAnimationsOf(context) ? const Icon(Icons.hourglass_empty) : const CircularProgressIndicator()
// Test: bọc MediaQuery(data: MediaQueryData(disableAnimations: true), child: app) → pumpAndSettle không treo
```

## 4. Kiểm tra thủ công (ghi vào báo cáo nếu đã làm) ◻
- Bật `showSemanticsDebugger: true` trong `MaterialApp` (debug) để nhìn cây semantics.
- Android: TalkBack + app Accessibility Scanner. iOS: VoiceOver + Xcode Accessibility Inspector.
- Vuốt qua toàn màn hình: mọi phần tử bấm được có tên, thứ tự hợp lý, không đọc rác ("button, button", tên file ảnh).
- Cỡ chữ lớn nhất của hệ thống + chế độ chữ đậm (`MediaQuery.boldTextOf`) + giảm chuyển động.

## 5. Review checklist (cho `code-reviewer`, và `/verify-task` nếu dự án có)
- [ ] `GestureDetector`/`InkWell` mới có Semantics button + label? Icon bấm được ≥ 48dp?
- [ ] `Image`/`SvgPicture` mới có `semanticLabel` hoặc được loại khỏi semantics?
- [ ] Màu chữ/nền mới đạt tương phản? Trạng thái không chỉ bằng màu?
- [ ] Text trong container chiều cao cố định? Thử text scale 2.0.
- [ ] Label/tooltip qua l10n?
- [ ] Widget test có `meetsGuideline` cho màn hình mới?
