import 'package:flutter/material.dart';

import '../theme/theme.dart';

enum XfxBadgeTone {
  neutral,
  primary,
  success,
  warning,
  error,
}

class XfxStatusBadge extends StatelessWidget {
  const XfxStatusBadge({
    super.key,
    required this.label,
    this.tone = XfxBadgeTone.neutral,
  });

  final String label;
  final XfxBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final (bg, fg) = switch (tone) {
      XfxBadgeTone.neutral => (colors.surface, colors.textSecondary),
      XfxBadgeTone.primary => (colors.infoSurface, colors.primary),
      XfxBadgeTone.success => (colors.successSurface, colors.success),
      XfxBadgeTone.warning => (colors.warningSurface, colors.warning),
      XfxBadgeTone.error => (colors.errorSurface, colors.error),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        label,
        style: typography.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
