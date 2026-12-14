# Mẫu theme Flutter (đã chạy thật: `flutter analyze` sạch + widget test xanh trên Flutter 3.47)

Chép nguyên các khối dưới đây vào dự án, rồi đổi `_seed` và số đo theo DESIGN.md. Đường dẫn ở tiêu đề mỗi khối là nơi đặt file.
File trong `lib/theme/` được `ui-lint` miễn UI001 (màu literal), nên màu của token đặt thẳng ở đây.

## `lib/theme/app_tokens.dart`

Token ngoài ColorScheme/TextTheme (khoảng cách, bo góc, màu ngữ nghĩa). `copyWith` + `lerp` đủ mọi trường để đổi light/dark có animation.

```dart
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.spaceXs,
    required this.spaceSm,
    required this.spaceMd,
    required this.spaceLg,
    required this.radiusControl,
    required this.radiusSheet,
    required this.success,
    required this.warning,
  });

  // Lưới 4.
  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  // 1-2 bán kính: control (nút, ô nhập, thẻ) và sheet/dialog.
  final double radiusControl;
  final double radiusSheet;
  // Màu ngữ nghĩa (ColorScheme không có success/warning); contrast >= 4.5:1 trên nền.
  final Color success;
  final Color warning;

  static const light = AppTokens(
    spaceXs: 4,
    spaceSm: 8,
    spaceMd: 16,
    spaceLg: 24,
    radiusControl: 8,
    radiusSheet: 16,
    success: Color(0xFF1B7F4B),
    warning: Color(0xFF9A5B00),
  );

  static const dark = AppTokens(
    spaceXs: 4,
    spaceSm: 8,
    spaceMd: 16,
    spaceLg: 24,
    radiusControl: 8,
    radiusSheet: 16,
    success: Color(0xFF6DD7A0),
    warning: Color(0xFFFFB95C),
  );

  @override
  AppTokens copyWith({
    double? spaceXs,
    double? spaceSm,
    double? spaceMd,
    double? spaceLg,
    double? radiusControl,
    double? radiusSheet,
    Color? success,
    Color? warning,
  }) {
    return AppTokens(
      spaceXs: spaceXs ?? this.spaceXs,
      spaceSm: spaceSm ?? this.spaceSm,
      spaceMd: spaceMd ?? this.spaceMd,
      spaceLg: spaceLg ?? this.spaceLg,
      radiusControl: radiusControl ?? this.radiusControl,
      radiusSheet: radiusSheet ?? this.radiusSheet,
      success: success ?? this.success,
      warning: warning ?? this.warning,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      spaceXs: lerpDouble(spaceXs, other.spaceXs, t)!,
      spaceSm: lerpDouble(spaceSm, other.spaceSm, t)!,
      spaceMd: lerpDouble(spaceMd, other.spaceMd, t)!,
      spaceLg: lerpDouble(spaceLg, other.spaceLg, t)!,
      radiusControl: lerpDouble(radiusControl, other.radiusControl, t)!,
      radiusSheet: lerpDouble(radiusSheet, other.radiusSheet, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

extension AppTokensContext on BuildContext {
  /// Màn hình đọc token qua đây; thiếu extension (quên gắn vào ThemeData) → báo lỗi rõ ngay khi dev.
  AppTokens get tokens {
    final tokens = Theme.of(this).extension<AppTokens>();
    assert(tokens != null, 'AppTokens chưa được gắn vào ThemeData.extensions');
    return tokens ?? AppTokens.light;
  }
}
```

## `lib/theme/app_theme.dart`

Light và dark sinh từ CÙNG một seed. Component theme đặt ở đây để màn hình không style từng widget.

```dart
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_tokens.dart';

// Flutter 3.4x: package:flutter/material.dart không export CupertinoPageTransitionsBuilder nữa → import từ cupertino.
// Android mặc định (PredictiveBack → FadeForwards) fade CẢ HAI trang full-screen mỗi lần chuyển màn = saveLayer
// toàn màn hình, giật ở máy tầm trung (knowledge G-019). Chỉ trượt thì nhẹ hơn nhiều. Route tự viết bằng
// PageRouteBuilder không theo theme này – phải sửa riêng.
const _pageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
);

const _seed = Color(0xFF3E5BA9);

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppTokens.light);
  static ThemeData get dark => _build(Brightness.dark, AppTokens.dark);

  static ThemeData _build(Brightness brightness, AppTokens tokens) {
    final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.radiusControl),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [tokens],
      pageTransitionsTheme: _pageTransitions,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48), // vùng chạm >= 48
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radiusControl),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.spaceMd,
          vertical: tokens.spaceSm + tokens.spaceXs,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0, // phân tầng bằng màu mặt phẳng, không đổ bóng
        color: scheme.surfaceContainer,
        margin: EdgeInsets.zero,
        shape: shape,
      ),
    );
  }
}
```

Gắn ở `MaterialApp(theme: AppTheme.light, darkTheme: AppTheme.dark, themeMode: ThemeMode.system, …)`.

## `test/theme/app_theme_test.dart`

Widget test giữ theme không bị phá âm thầm: transition Android vẫn là Cupertino, `context.tokens` đọc được ở cả light và dark.

```dart
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/theme/app_theme.dart';
import 'package:app/theme/app_tokens.dart';

Future<ThemeData> _pumpAndRead(
  WidgetTester tester,
  ThemeMode mode,
  void Function(BuildContext context) onContext,
) async {
  late ThemeData theme;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      home: Builder(
        builder: (context) {
          theme = Theme.of(context);
          onContext(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return theme;
}

void main() {
  testWidgets('Android và iOS dùng chuyển trang chỉ trượt (G-019)', (tester) async {
    final theme = await _pumpAndRead(tester, ThemeMode.light, (_) {});
    final builders = theme.pageTransitionsTheme.builders;
    expect(builders[TargetPlatform.android], isA<CupertinoPageTransitionsBuilder>());
    expect(builders[TargetPlatform.iOS], isA<CupertinoPageTransitionsBuilder>());
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('context.tokens đọc được ở $mode', (tester) async {
      late AppTokens tokens;
      final theme = await _pumpAndRead(tester, mode, (c) => tokens = c.tokens);
      expect(theme.brightness, mode == ThemeMode.dark ? Brightness.dark : Brightness.light);
      expect(tokens.spaceMd, 16);
      expect(tokens.success, isNot(tokens.warning));
    });
  }

  test('AppTokens.lerp nội suy và copyWith giữ nguyên phần còn lại', () {
    final mid = AppTokens.light.lerp(AppTokens.dark, 0.5);
    expect(mid.success, Color.lerp(AppTokens.light.success, AppTokens.dark.success, 0.5));
    final changed = AppTokens.light.copyWith(spaceMd: 20);
    expect(changed.spaceMd, 20);
    expect(changed.radiusSheet, AppTokens.light.radiusSheet);
  });
}
```

Đổi `package:app/` thành tên package thật của dự án. Chạy: `flutter test test/theme/app_theme_test.dart`, rồi `dev workflow ui-lint` (PF010 im lặng khi có `pageTransitionsTheme`).
