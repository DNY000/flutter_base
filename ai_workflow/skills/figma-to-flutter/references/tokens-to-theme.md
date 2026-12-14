# Token Figma → theme Flutter

Chú thích: ✔ = đã chạy thật (Flutter 3.47.8: `flutter analyze` sạch + widget test xanh trên app tạm) · 📖 = từ tài liệu/mô tả tool · ◻ = chưa chạy.
Dự án ĐÃ có theme → chỉ thêm/sửa token vào đó (đừng tạo theme thứ hai). Chưa có theme → mẫu đầy đủ ở skill `flutter-design` (nếu dự án có), `references/app-theme.md`.

## 1. Lấy token
- Figma MCP: `get_variable_defs` cho node/frame đang dựng (📖: trả các variable đang được dùng trong node, dạng tên → giá trị; không chắc có mọi mode light/dark – nếu thiếu, hỏi người dùng hoặc đọc node ở mode còn lại).
- Không có MCP: `dev figma inspect "<link>"` (màu, text style, gap, padding, radius của node) ◻ chưa kiểm với file thật ở bước này.
- Ghi lại bảng token thô (tên Figma, giá trị, mode) trước khi viết code; so với theme sẵn có trước, **chỉ thêm cái thiếu**.

## 2. Bảng ánh xạ
| Figma | Flutter | Ghi chú |
|---|---|---|
| Màu có vai trò trùng Material (primary, surface, error, outline…) | `ColorScheme` (`colorScheme.primary`…) | ghi đè vai trò bằng `copyWith`, phần còn lại giữ từ seed |
| Màu ngữ nghĩa ngoài ColorScheme (success, warning, brand phụ) | `ThemeExtension<AppColors>` | có cả `on…` đi kèm; light/dark riêng |
| Text style (family, size, weight, line-height, letter-spacing) | `TextTheme` (`titleLarge`, `bodyMedium`…) | line-height px → `height: px / size`; % → `height: %/100`; letter-spacing px dùng thẳng (Figma % → `size * %/100`) |
| Spacing (4/8/16/24) | `ThemeExtension<AppSpacing>` | đọc qua `context.spacing.md` |
| Radius | `ThemeExtension` hoặc component theme (shape) | 1–2 giá trị là đủ |
| Shadow/elevation | component theme / `elevation` | xem design-review.md |

## 3. Lệch token
- Giá trị Figma không khớp token nào: chọn token **gần nhất** (màu: gần nhất theo mắt + cùng vai trò; spacing/radius: giá trị gần nhất trong thang), KHÔNG chép số lẻ vào widget.
- Ghi 1 dòng báo cáo (hoặc RULINGS.md khi chạy `dev auto`): `Figma 14px → spacing.md (16)`. Token mới chỉ khi người dùng đồng ý.
- Một giá trị lệch xuất hiện ở nhiều chỗ → hỏi designer có phải token mới không, đừng tự thêm.

## 4. Mẫu Dart ✔ (chạy trên app tạm, analyze sạch, 8 test xanh)
`ThemeExtension` có `copyWith` + `lerp` đủ trường, đọc qua extension trên `BuildContext`:
```dart
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({required this.sm, required this.md, required this.lg});
  final double sm, md, lg;
  static const regular = AppSpacing(sm: 8, md: 16, lg: 24);

  @override
  AppSpacing copyWith({double? sm, double? md, double? lg}) =>
      AppSpacing(sm: sm ?? this.sm, md: md ?? this.md, lg: lg ?? this.lg);

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) {
    if (other is! AppSpacing) return this;
    return AppSpacing(sm: lerpDouble(sm, other.sm, t)!, md: lerpDouble(md, other.md, t)!, lg: lerpDouble(lg, other.lg, t)!);
  }
}
// AppColors tương tự (Color.lerp), có AppColors.light / AppColors.dark.
extension AppThemeX on BuildContext {
  AppSpacing get spacing => Theme.of(this).extension<AppSpacing>()!;
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}
```
Gắn vào theme (light/dark cùng hàm, khác `Brightness` và bộ màu):
```dart
ThemeData buildTheme(Brightness b) {
  final base = ColorScheme.fromSeed(seedColor: const Color(0xFF3E5BA9), brightness: b);
  final scheme = base.copyWith(primary: /* token Figma theo mode */, error: const Color(0xFFBA1A1A));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: Typography.material2021().black.copyWith(
      titleLarge: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 28 / 22),
    ),
    extensions: [AppSpacing.regular, b == Brightness.light ? AppColors.light : AppColors.dark],
  );
}
```
(File trong `lib/theme/` được `ui-lint` miễn cảnh báo màu literal.)

## 5. Light/dark
- Mỗi variable Figma có mode → một bộ giá trị mỗi `Brightness`; thiếu mode dark → không tự suy ra màu, hỏi hoặc ghi lệch.
- Test ✔: `pumpWidget` với `themeMode` dark rồi **`pumpAndSettle()`** mới đọc extension – `MaterialApp` animate đổi theme, đọc ngay sau `pumpWidget` vẫn thấy giá trị light (lỗi tôi gặp khi kiểm).
- Test ✔: `theme.extension<AppSpacing>()` đúng giá trị; `lerp` giữa light/dark (kể cả pump giữa chừng 100ms) không crash; `AppSpacing.regular.copyWith(md: 20)` giữ nguyên trường khác.
```bash
flutter analyze
flutter test test/theme/
```
## Chưa kiểm
- Chuyển tự động JSON variables → Dart (không có script trong kit; làm tay hoặc gói pub như figma_vars_to_dart – ◻ chưa dùng, tự kiểm license/bảo trì theo `flutter-widget-packages` nếu dự án có).
- Dạng JSON thật của `get_variable_defs` ◻.
