import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Flat container card using `#F7F6F7` surface or `#FFFFFF` bordered surface.
/// Zero shadows, zero gradients.
class XfxCard extends StatelessWidget {
  const XfxCard({
    super.key,
    required this.child,
    this.padding,
    this.bordered = false,
    this.onTap,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool bordered;
  final VoidCallback? onTap;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = backgroundColor ?? (bordered ? colors.background : colors.surface);

    final content = Container(
      width: double.infinity,
      padding: padding ?? AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: bordered
            ? Border.all(
                color: colors.border,
                width: AppSpacing.borderHairline,
              )
            : null,
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: content,
      ),
    );
  }
}
