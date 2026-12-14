# So Flutter với Figma

✔ = đã chạy thật (Flutter 3.47.8, widget test trong app tạm) · 📖 = từ tài liệu · ◻ = chưa kiểm.

## 1. Cách so
1. Ảnh Figma: `get_screenshot` (Figma MCP) hoặc `.devtools/tasks/<KEY>/figma/*.png` 📖.
2. Ảnh Flutter, cùng kích thước design (✔ chạy được):
```dart
tester.view.physicalSize = const Size(375 * 3, 812 * 3); // design 375x812 @3x
tester.view.devicePixelRatio = 3;
addTearDown(tester.view.reset);
await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), home: const MyScreen()));
await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/my_screen.png'));
```
   Lần đầu `flutter test --update-goldens` sinh ảnh (✔ đã sinh ảnh và so lại xanh); xem ảnh bằng Read rồi đặt cạnh ảnh Figma, so từng vùng.
   Golden không so trực tiếp với PNG Figma (khác engine render font) – nó chỉ chặn hồi quy SAU khi người dùng đã duyệt ảnh.
3. Ảnh máy ảo thật: skill `e2e-test` (nếu có) ◻ không chạy trong lượt viết tài liệu này.
```bash
flutter test --update-goldens test/goldens/
flutter test
```
Golden phụ thuộc nền tảng/font: sinh và so cùng một máy/CI; ghi rõ trong báo cáo.

## 2. Cặp ánh xạ đã kiểm ✔
| Figma | Flutter | Kết quả test |
|---|---|---|
| Line-height 150%, font 16 | `TextStyle(fontSize: 16, height: 1.5)` | 2 dòng cao 48 |
| Line-height 24px, font 16 | `height: 24 / 16` | 1 dòng cao 24 |
| Fill container (ngang) | `Row(children: [Expanded(...)])` | rộng bằng màn hình (800 trong test) |
| Hug contents | `Align` + `IntrinsicWidth` (hoặc `mainAxisSize.min`) | rộng đúng nội dung (50) |
Lưu ý: `height` của Flutter nhân với **font size** nên khớp line-height Figma khi font đúng; font fallback có metrics khác thì cao dòng vẫn lệch.

## 3. Checklist sai lệch hay gặp
- **Font fallback**: font chưa khai báo trong `pubspec.yaml` → rơi về font hệ thống, rộng/cao khác. Kiểm family + weight đã đăng ký đúng.
- **Line-height**: Figma px/% → `height` (bảng trên); quên `height` → cao dòng theo font mặc định.
- **Letter-spacing**: Figma % → `size * %/100` px; px dùng thẳng.
- **Shadow**: blur Figma ≠ `blurRadius` Flutter đúng 1:1 📖 (Flutter dùng sigma ≈ blur/2) ◻ chưa đo; chỉnh bằng mắt, so ảnh; spread/offset giữ nguyên.
- **Gradient**: góc và stop của Figma → `begin/end/stops`; kiểm hướng bằng ảnh, đừng tin số. Gradient + ảnh lớn lặp → xem skill `flutter-performance` (nếu có).
- **Border inside/outside**: Flutter `Border` vẽ BÊN TRONG hộp (kích thước đã gồm viền); Figma "outside" cần cộng thêm vào padding/kích thước ◻ (chưa kiểm số).
- **Constraints**: Hug → kích thước tự nhiên / `IntrinsicWidth`; Fill → `Expanded`/`Flexible` (trong Row/Column) hoặc `double.infinity`/`SizedBox.expand`; Fixed → `SizedBox`. `Expanded` ngoài Row/Column gây lỗi.
- **Overflow**: thử 320x640, text dài gấp 2–3, `textScaler` 1.6 (skill `flutter-testing`, `flutter-accessibility`).
- **Trạng thái**: pressed/disabled/focus/error/loading/empty có trong design thì phải có ảnh/test riêng.
- **Opacity/blur lớn** (`Opacity`, `BackdropFilter`) → saveLayer, giật: skill `flutter-performance` (nếu có).

## 4. Báo cáo
Liệt kê khác biệt còn lại (màu, spacing, font, shadow) và số đo đã so; không viết "khớp pixel" nếu chưa đặt ảnh cạnh nhau.
