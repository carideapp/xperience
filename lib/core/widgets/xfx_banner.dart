import 'package:flutter/material.dart';

import '../theme/theme.dart';

enum XfxBannerVariant {
  info,
  success,
  warning,
  error,
  neutral,
}

/// Inline disclosure / status banner matching Figma's soft-surface banners
/// (e.g. "Administrator-reported · Approved records...").
class XfxBanner extends StatelessWidget {
  const XfxBanner({
    super.key,
    required this.message,
    this.title,
    this.variant = XfxBannerVariant.info,
    this.icon,
    this.action,
  });

  final String message;
  final String? title;
  final XfxBannerVariant variant;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final (bg, fg) = switch (variant) {
      XfxBannerVariant.info => (colors.infoSurface, colors.primary),
      XfxBannerVariant.success => (colors.successSurface, colors.success),
      XfxBannerVariant.warning => (colors.warningSurface, colors.warning),
      XfxBannerVariant.error => (colors.errorSurface, colors.error),
      XfxBannerVariant.neutral => (colors.surface, colors.textSecondary),
    };

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSpacing.iconSm, color: fg),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: typography.cardTitle.copyWith(
                      fontSize: 14,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                ],
                Text(
                  message,
                  style: typography.bodyMuted.copyWith(color: fg),
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
