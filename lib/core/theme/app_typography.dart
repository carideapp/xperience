import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Centralised typography system for XperienceFx.
///
/// Uses Inter with tabular figures for financial amounts so numbers align
/// cleanly across dashboards, lists, and tables.
@immutable
class AppTypographyExtension extends ThemeExtension<AppTypographyExtension> {
  const AppTypographyExtension({
    required this.financialHero,
    required this.financialMedium,
    required this.financialRow,
    required this.pinCode,
    required this.pageTitle,
    required this.appBarTitle,
    required this.sectionTitle,
    required this.cardTitle,
    required this.bannerTitle,
    required this.body,
    required this.bodyMuted,
    required this.caption,
    required this.captionStrong,
    required this.button,
    required this.buttonCompact,
    required this.inputLabel,
    required this.inputValue,
    required this.brandHeader,
    required this.navLabel,
    required this.navLabelActive,
    required this.tabLabel,
    required this.tabLabelActive,
  });

  final TextStyle financialHero;
  final TextStyle financialMedium;
  final TextStyle financialRow;
  final TextStyle pinCode;
  final TextStyle pageTitle;
  final TextStyle appBarTitle;
  final TextStyle sectionTitle;
  final TextStyle cardTitle;
  final TextStyle bannerTitle;
  final TextStyle body;
  final TextStyle bodyMuted;
  final TextStyle caption;
  final TextStyle captionStrong;
  final TextStyle button;
  final TextStyle buttonCompact;
  final TextStyle inputLabel;
  final TextStyle inputValue;
  final TextStyle brandHeader;
  final TextStyle navLabel;
  final TextStyle navLabelActive;
  final TextStyle tabLabel;
  final TextStyle tabLabelActive;

  static AppTypographyExtension fromColors(AppSemanticColors colors) {
    final base = GoogleFonts.interTextTheme();
    TextStyle inter({
      required double size,
      required FontWeight weight,
      required Color color,
      double? height,
      double? letterSpacing,
      List<FontFeature>? fontFeatures,
    }) {
      return (base.bodyMedium ?? const TextStyle()).copyWith(
        fontFamily: GoogleFonts.inter().fontFamily,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        fontFeatures: fontFeatures,
      );
    }

    const tabular = [FontFeature.tabularFigures()];

    return AppTypographyExtension(
      financialHero: inter(
        size: 32,
        weight: FontWeight.w700,
        color: colors.textPrimary,
        height: 1.15,
        letterSpacing: -0.5,
        fontFeatures: tabular,
      ),
      financialMedium: inter(
        size: 24,
        weight: FontWeight.w700,
        color: colors.textPrimary,
        height: 1.2,
        letterSpacing: -0.3,
        fontFeatures: tabular,
      ),
      financialRow: inter(
        size: 15,
        weight: FontWeight.w600,
        color: colors.textPrimary,
        height: 1.35,
        fontFeatures: tabular,
      ),
      pinCode: inter(
        size: 24,
        weight: FontWeight.w700,
        color: colors.textPrimary,
        height: 1.2,
        letterSpacing: 8,
        fontFeatures: tabular,
      ),
      pageTitle: inter(
        size: 26,
        weight: FontWeight.w700,
        color: colors.textPrimary,
        height: 1.2,
        letterSpacing: -0.3,
      ),
      appBarTitle: inter(
        size: 22,
        weight: FontWeight.w700,
        color: colors.textPrimary,
        height: 1.2,
        letterSpacing: -0.3,
      ),
      sectionTitle: inter(
        size: 18,
        weight: FontWeight.w700,
        color: colors.textPrimary,
        height: 1.3,
        letterSpacing: -0.2,
      ),
      cardTitle: inter(
        size: 16,
        weight: FontWeight.w600,
        color: colors.textPrimary,
        height: 1.35,
      ),
      bannerTitle: inter(
        size: 14,
        weight: FontWeight.w600,
        color: colors.textPrimary,
        height: 1.35,
      ),
      body: inter(
        size: 15,
        weight: FontWeight.w400,
        color: colors.textPrimary,
        height: 1.45,
      ),
      bodyMuted: inter(
        size: 14,
        weight: FontWeight.w400,
        color: colors.textSecondary,
        height: 1.45,
      ),
      caption: inter(
        size: 12,
        weight: FontWeight.w400,
        color: colors.textSecondary,
        height: 1.4,
      ),
      captionStrong: inter(
        size: 12,
        weight: FontWeight.w600,
        color: colors.textPrimary,
        height: 1.4,
      ),
      button: inter(
        size: 15,
        weight: FontWeight.w600,
        color: colors.onPrimary,
        height: 1.2,
      ),
      buttonCompact: inter(
        size: 14,
        weight: FontWeight.w600,
        color: colors.onPrimary,
        height: 1.2,
      ),
      inputLabel: inter(
        size: 12,
        weight: FontWeight.w500,
        color: colors.textSecondary,
        height: 1.3,
      ),
      inputValue: inter(
        size: 15,
        weight: FontWeight.w500,
        color: colors.textPrimary,
        height: 1.4,
      ),
      brandHeader: inter(
        size: 16,
        weight: FontWeight.w600,
        color: colors.primary,
        height: 1.2,
      ),
      navLabel: inter(
        size: 11,
        weight: FontWeight.w500,
        color: colors.textSecondary,
        height: 1.2,
      ),
      navLabelActive: inter(
        size: 11,
        weight: FontWeight.w600,
        color: colors.primary,
        height: 1.2,
      ),
      tabLabel: inter(
        size: 14,
        weight: FontWeight.w500,
        color: colors.textSecondary,
        height: 1.2,
      ),
      tabLabelActive: inter(
        size: 14,
        weight: FontWeight.w600,
        color: colors.primary,
        height: 1.2,
      ),
    );
  }

  static TextTheme buildTextTheme(AppSemanticColors colors) {
    final t = fromColors(colors);
    return TextTheme(
      displaySmall: t.financialHero,
      headlineMedium: t.pageTitle,
      headlineSmall: t.financialMedium,
      titleLarge: t.sectionTitle,
      titleMedium: t.cardTitle,
      titleSmall: t.financialRow,
      bodyLarge: t.body,
      bodyMedium: t.bodyMuted,
      bodySmall: t.caption,
      labelLarge: t.button,
      labelMedium: t.inputLabel,
      labelSmall: t.navLabel,
    );
  }

  @override
  AppTypographyExtension copyWith({
    TextStyle? financialHero,
    TextStyle? financialMedium,
    TextStyle? financialRow,
    TextStyle? pinCode,
    TextStyle? pageTitle,
    TextStyle? appBarTitle,
    TextStyle? sectionTitle,
    TextStyle? cardTitle,
    TextStyle? bannerTitle,
    TextStyle? body,
    TextStyle? bodyMuted,
    TextStyle? caption,
    TextStyle? captionStrong,
    TextStyle? button,
    TextStyle? buttonCompact,
    TextStyle? inputLabel,
    TextStyle? inputValue,
    TextStyle? brandHeader,
    TextStyle? navLabel,
    TextStyle? navLabelActive,
    TextStyle? tabLabel,
    TextStyle? tabLabelActive,
  }) {
    return AppTypographyExtension(
      financialHero: financialHero ?? this.financialHero,
      financialMedium: financialMedium ?? this.financialMedium,
      financialRow: financialRow ?? this.financialRow,
      pinCode: pinCode ?? this.pinCode,
      pageTitle: pageTitle ?? this.pageTitle,
      appBarTitle: appBarTitle ?? this.appBarTitle,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      cardTitle: cardTitle ?? this.cardTitle,
      bannerTitle: bannerTitle ?? this.bannerTitle,
      body: body ?? this.body,
      bodyMuted: bodyMuted ?? this.bodyMuted,
      caption: caption ?? this.caption,
      captionStrong: captionStrong ?? this.captionStrong,
      button: button ?? this.button,
      buttonCompact: buttonCompact ?? this.buttonCompact,
      inputLabel: inputLabel ?? this.inputLabel,
      inputValue: inputValue ?? this.inputValue,
      brandHeader: brandHeader ?? this.brandHeader,
      navLabel: navLabel ?? this.navLabel,
      navLabelActive: navLabelActive ?? this.navLabelActive,
      tabLabel: tabLabel ?? this.tabLabel,
      tabLabelActive: tabLabelActive ?? this.tabLabelActive,
    );
  }

  @override
  AppTypographyExtension lerp(
    ThemeExtension<AppTypographyExtension>? other,
    double t,
  ) {
    if (other is! AppTypographyExtension) return this;
    return AppTypographyExtension(
      financialHero: TextStyle.lerp(financialHero, other.financialHero, t)!,
      financialMedium:
          TextStyle.lerp(financialMedium, other.financialMedium, t)!,
      financialRow: TextStyle.lerp(financialRow, other.financialRow, t)!,
      pinCode: TextStyle.lerp(pinCode, other.pinCode, t)!,
      pageTitle: TextStyle.lerp(pageTitle, other.pageTitle, t)!,
      appBarTitle: TextStyle.lerp(appBarTitle, other.appBarTitle, t)!,
      sectionTitle: TextStyle.lerp(sectionTitle, other.sectionTitle, t)!,
      cardTitle: TextStyle.lerp(cardTitle, other.cardTitle, t)!,
      bannerTitle: TextStyle.lerp(bannerTitle, other.bannerTitle, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyMuted: TextStyle.lerp(bodyMuted, other.bodyMuted, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
      captionStrong: TextStyle.lerp(captionStrong, other.captionStrong, t)!,
      button: TextStyle.lerp(button, other.button, t)!,
      buttonCompact: TextStyle.lerp(buttonCompact, other.buttonCompact, t)!,
      inputLabel: TextStyle.lerp(inputLabel, other.inputLabel, t)!,
      inputValue: TextStyle.lerp(inputValue, other.inputValue, t)!,
      brandHeader: TextStyle.lerp(brandHeader, other.brandHeader, t)!,
      navLabel: TextStyle.lerp(navLabel, other.navLabel, t)!,
      navLabelActive: TextStyle.lerp(navLabelActive, other.navLabelActive, t)!,
      tabLabel: TextStyle.lerp(tabLabel, other.tabLabel, t)!,
      tabLabelActive: TextStyle.lerp(tabLabelActive, other.tabLabelActive, t)!,
    );
  }
}

extension AppTypographyContext on BuildContext {
  AppTypographyExtension get typography =>
      Theme.of(this).extension<AppTypographyExtension>() ??
      AppTypographyExtension.fromColors(AppSemanticColors.light);
}
