import 'package:flutter/material.dart';

/// Centralised semantic colour tokens for XperienceFx.
///
/// Screens and feature widgets must always consume these tokens via
/// `context.colors` or `Theme.of(context).colorScheme` and never hardcode
/// `Color(...)`, `Colors.*`, or hex literals.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.primary,
    required this.primaryDark,
    required this.onPrimary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.disabled,
    required this.onDisabled,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.error,
    required this.errorSurface,
    required this.infoSurface,
    required this.chartLine,
    required this.chartGrid,
    required this.transparent,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color primary;
  final Color primaryDark;
  final Color onPrimary;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color disabled;
  final Color onDisabled;
  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color error;
  final Color errorSurface;
  final Color infoSurface;
  final Color chartLine;
  final Color chartGrid;
  final Color transparent;

  static const AppSemanticColors light = AppSemanticColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF7F6F7),
    surfaceElevated: Color(0xFFFFFFFF),
    primary: Color(0xFF7B263F),
    primaryDark: Color(0xFF53172B),
    onPrimary: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF191619),
    textSecondary: Color(0xFF777078),
    textMuted: Color(0xFF9C959D),
    border: Color(0xFFEAE6E9),
    disabled: Color(0xFFE5E1E5),
    onDisabled: Color(0xFF9C959D),
    success: Color(0xFF1E6B47),
    successSurface: Color(0xFFECF7F1),
    warning: Color(0xFF9A6700),
    warningSurface: Color(0xFFFDF6E7),
    error: Color(0xFFB42318),
    errorSurface: Color(0xFFFEF2F2),
    infoSurface: Color(0xFFF8EFF2),
    chartLine: Color(0xFF7B263F),
    chartGrid: Color(0xFFEAE6E9),
    transparent: Color(0x00000000),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    background: Color(0xFF121212),
    surface: Color(0xFF1C1A1D),
    surfaceElevated: Color(0xFF242126),
    primary: Color(0xFFC45B78),
    primaryDark: Color(0xFF9E3D59),
    onPrimary: Color(0xFFFFFFFF),
    textPrimary: Color(0xFFF7F6F7),
    textSecondary: Color(0xFFA9A2AA),
    textMuted: Color(0xFF7C757D),
    border: Color(0xFF2E2A30),
    disabled: Color(0xFF2A272C),
    onDisabled: Color(0xFF6E6870),
    success: Color(0xFF4ADE80),
    successSurface: Color(0xFF132A1E),
    warning: Color(0xFFFBBF24),
    warningSurface: Color(0xFF2C220F),
    error: Color(0xFFF87171),
    errorSurface: Color(0xFF2F1517),
    infoSurface: Color(0xFF2A1820),
    chartLine: Color(0xFFC45B78),
    chartGrid: Color(0xFF2E2A30),
    transparent: Color(0x00000000),
  );

  @override
  AppSemanticColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? primary,
    Color? primaryDark,
    Color? onPrimary,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? disabled,
    Color? onDisabled,
    Color? success,
    Color? successSurface,
    Color? warning,
    Color? warningSurface,
    Color? error,
    Color? errorSurface,
    Color? infoSurface,
    Color? chartLine,
    Color? chartGrid,
    Color? transparent,
  }) {
    return AppSemanticColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      onPrimary: onPrimary ?? this.onPrimary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      disabled: disabled ?? this.disabled,
      onDisabled: onDisabled ?? this.onDisabled,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      error: error ?? this.error,
      errorSurface: errorSurface ?? this.errorSurface,
      infoSurface: infoSurface ?? this.infoSurface,
      chartLine: chartLine ?? this.chartLine,
      chartGrid: chartGrid ?? this.chartGrid,
      transparent: transparent ?? this.transparent,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      onDisabled: Color.lerp(onDisabled, other.onDisabled, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSurface: Color.lerp(errorSurface, other.errorSurface, t)!,
      infoSurface: Color.lerp(infoSurface, other.infoSurface, t)!,
      chartLine: Color.lerp(chartLine, other.chartLine, t)!,
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
      transparent: Color.lerp(transparent, other.transparent, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppSemanticColors get colors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
