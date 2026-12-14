/*
 * ==============================================================================
 * [AppTokens] - ThemeExtension Cho Design Tokens (Spacing, Radius, Semantic Colors)
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Bổ sung các token ngoài ColorScheme/TextTheme chuẩn Material 3.
 * - Truy cập ngắn gọn trong widget qua `context.tokens`.
 *
 * 🇬🇧 ENGLISH:
 * - Material 3 ThemeExtension holding semantic colors, spacing, and radius tokens.
 * ==============================================================================
 */

import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  final Color success;
  final Color warning;
  final Color info;
  final Color surfaceElevated;
  final Color borderSubtle;
  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  final double spaceXl;
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;

  const AppTokens({
    required this.success,
    required this.warning,
    required this.info,
    required this.surfaceElevated,
    required this.borderSubtle,
    required this.spaceXs,
    required this.spaceSm,
    required this.spaceMd,
    required this.spaceLg,
    required this.spaceXl,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
  });

  static const AppTokens light = AppTokens(
    success: AppColors.success,
    warning: AppColors.warning,
    info: AppColors.info,
    surfaceElevated: AppColors.surfaceLight,
    borderSubtle: AppColors.borderLight,
    spaceXs: AppDimensions.space4,
    spaceSm: AppDimensions.space8,
    spaceMd: AppDimensions.space16,
    spaceLg: AppDimensions.space24,
    spaceXl: AppDimensions.space32,
    radiusSm: AppDimensions.radius8,
    radiusMd: AppDimensions.radius12,
    radiusLg: AppDimensions.radius16,
  );

  static const AppTokens dark = AppTokens(
    success: AppColors.success,
    warning: AppColors.warning,
    info: AppColors.info,
    surfaceElevated: AppColors.surfaceDark,
    borderSubtle: AppColors.borderDark,
    spaceXs: AppDimensions.space4,
    spaceSm: AppDimensions.space8,
    spaceMd: AppDimensions.space16,
    spaceLg: AppDimensions.space24,
    spaceXl: AppDimensions.space32,
    radiusSm: AppDimensions.radius8,
    radiusMd: AppDimensions.radius12,
    radiusLg: AppDimensions.radius16,
  );

  @override
  AppTokens copyWith({
    Color? success,
    Color? warning,
    Color? info,
    Color? surfaceElevated,
    Color? borderSubtle,
    double? spaceXs,
    double? spaceSm,
    double? spaceMd,
    double? spaceLg,
    double? spaceXl,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
  }) {
    return AppTokens(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      spaceXs: spaceXs ?? this.spaceXs,
      spaceSm: spaceSm ?? this.spaceSm,
      spaceMd: spaceMd ?? this.spaceMd,
      spaceLg: spaceLg ?? this.spaceLg,
      spaceXl: spaceXl ?? this.spaceXl,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      info: Color.lerp(info, other.info, t) ?? info,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
          surfaceElevated,
      borderSubtle:
          Color.lerp(borderSubtle, other.borderSubtle, t) ?? borderSubtle,
      spaceXs: lerpDouble(spaceXs, other.spaceXs, t) ?? spaceXs,
      spaceSm: lerpDouble(spaceSm, other.spaceSm, t) ?? spaceSm,
      spaceMd: lerpDouble(spaceMd, other.spaceMd, t) ?? spaceMd,
      spaceLg: lerpDouble(spaceLg, other.spaceLg, t) ?? spaceLg,
      spaceXl: lerpDouble(spaceXl, other.spaceXl, t) ?? spaceXl,
      radiusSm: lerpDouble(radiusSm, other.radiusSm, t) ?? radiusSm,
      radiusMd: lerpDouble(radiusMd, other.radiusMd, t) ?? radiusMd,
      radiusLg: lerpDouble(radiusLg, other.radiusLg, t) ?? radiusLg,
    );
  }
}

extension AppTokensContext on BuildContext {
  AppTokens get tokens {
    final theme = Theme.of(this);
    return theme.extension<AppTokens>() ??
        (theme.brightness == Brightness.dark
            ? AppTokens.dark
            : AppTokens.light);
  }
}
