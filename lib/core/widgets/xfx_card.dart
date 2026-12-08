import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Container card supporting flat surface, bordered surface, or elevated
/// modern fintech card styling using centralised tokens.
class XfxCard extends StatelessWidget {
  const XfxCard({
    super.key,
    required this.child,
    this.padding,
    this.bordered = false,
    this.elevated = false,
    this.borderRadius,
    this.onTap,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool bordered;
  final bool elevated;
  final double? borderRadius;
  final VoidCallback? onTap;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = borderRadius ??
        (elevated ? AppSpacing.radiusXl : AppSpacing.radiusMd);
    final bg = backgroundColor ??
        (elevated
            ? colors.surfaceElevated
            : bordered
                ? colors.background
                : colors.surface);

    final content = Container(
      width: double.infinity,
      padding: padding ?? AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: (bordered || elevated)
            ? Border.all(color: colors.border, width: AppSpacing.borderHairline)
            : null,
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: AppSpacing.cardShadowBlur,
                  offset: const Offset(0, AppSpacing.cardShadowOffsetY),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}
