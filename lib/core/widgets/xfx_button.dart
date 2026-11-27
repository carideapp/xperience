import 'package:flutter/material.dart';

import '../theme/theme.dart';

enum XfxButtonVariant {
  primary,
  secondary,
  destructive,
  outline,
  ghost,
}

/// Centralised button component with built-in loading state and double-tap
/// protection. Zero gradients, flat elevation.
class XfxButton extends StatelessWidget {
  const XfxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = XfxButtonVariant.primary,
    this.isLoading = false,
    this.compact = false,
    this.icon,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final XfxButtonVariant variant;
  final bool isLoading;
  final bool compact;
  final IconData? icon;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final effectiveOnPressed = isLoading ? null : onPressed;
    final height =
        compact ? AppSpacing.buttonHeightCompact : AppSpacing.buttonHeight;

    final (bg, fg, borderColor) = switch (variant) {
      XfxButtonVariant.primary => (
          colors.primary,
          colors.onPrimary,
          Colors.transparent,
        ),
      XfxButtonVariant.secondary => (
          colors.surface,
          colors.textPrimary,
          Colors.transparent,
        ),
      XfxButtonVariant.destructive => (
          colors.error,
          colors.onPrimary,
          Colors.transparent,
        ),
      XfxButtonVariant.outline => (
          colors.background,
          colors.textPrimary,
          colors.border,
        ),
      XfxButtonVariant.ghost => (
          Colors.transparent,
          colors.primary,
          Colors.transparent,
        ),
    };

    final child = isLoading
        ? SizedBox(
            width: AppSpacing.iconSm,
            height: AppSpacing.iconSm,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppSpacing.iconSm, color: fg),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  style: (compact
                          ? typography.buttonCompact
                          : typography.button)
                      .copyWith(
                    color: effectiveOnPressed == null && !isLoading
                        ? colors.onDisabled
                        : fg,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return SizedBox(
      width: expanded ? double.infinity : null,
      height: height,
      child: Material(
        color: effectiveOnPressed == null && variant == XfxButtonVariant.primary
            ? colors.disabled
            : bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: InkWell(
          onTap: effectiveOnPressed,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: borderColor == Colors.transparent
                  ? null
                  : Border.all(
                      color: borderColor,
                      width: AppSpacing.borderHairline,
                    ),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Compact inline action link (e.g. `View >`, `Renew >`, `Forgot password? >`).
class XfxLinkAction extends StatelessWidget {
  const XfxLinkAction({
    super.key,
    required this.label,
    required this.onTap,
    this.muted = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final color = muted ? colors.textPrimary : colors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: typography.buttonCompact.copyWith(color: color),
            ),
            const SizedBox(width: AppSpacing.xxs),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.iconXs,
              color: color,
            ),
          ],
        ),
      ),
    );
  }
}
