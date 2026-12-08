import 'package:flutter/material.dart';

/// Centralised spacing, radius, sizing, and responsive breakpoint tokens.
abstract final class AppSpacing {
  // Base spacing scale
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  // Screen layout padding
  static const double screenHorizontal = 20;
  static const double screenVertical = 16;
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screenHorizontal,
    vertical: screenVertical,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(
    vertical: 14,
  );
  static const EdgeInsets sheetPadding = EdgeInsets.fromLTRB(20, 12, 20, 24);

  // Border radii
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusSheet = 20;
  static const double radiusXl = 24;
  static const double radiusHero = 28;
  static const double radiusPill = 999;

  // Border widths
  static const double borderHairline = 1;
  static const double borderFocused = 1.5;

  // Elevation
  static const double elevationNone = 0;

  // Component dimensions
  static const double buttonHeight = 52;
  static const double buttonHeightCompact = 44;
  static const double heroButtonHeight = 46;
  static const double inputHeight = 56;
  static const double iconXs = 16;
  static const double iconSm = 18;
  static const double iconMd = 22;
  static const double iconLg = 24;
  static const double iconXl = 32;
  static const double iconHero = 48;
  static const double avatarSm = 32;
  static const double avatarMd = 44;
  static const double quickActionTileSize = 52;
  static const double iconBadgeSize = 40;
  static const double progressBarHeight = 6;
  static const double cardShadowBlur = 20;
  static const double cardShadowOffsetY = 8;
  static const double navBarHeight = 64;
  static const double sheetHandleWidth = 36;
  static const double sheetHandleHeight = 4;
  static const double sheetListMaxHeight = 280;
  static const double chartHeight = 160;
  static const double chartLineWidth = 2.5;
  static const double chartAxisReservedWidth = 40;
  static const double spinnerStrokeWidth = 2.5;
  static const double spinnerStrokeWidthCompact = 2.0;
  static const double otpBoxSize = 48;

  // Responsive breakpoints
  static const double compactWidth = 360;
  static const double tabletWidth = 600;
  static const double maxContentWidth = 520;
}
