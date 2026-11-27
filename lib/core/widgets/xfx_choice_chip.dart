import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Shared selectable pill/chip component consuming centralised theme tokens.
class XfxChoiceChip extends StatelessWidget {
  const XfxChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: selected ? colors.infoSurface : colors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: AppSpacing.borderHairline,
            ),
          ),
          child: Text(
            label,
            style: selected
                ? typography.tabLabelActive
                : typography.tabLabel.copyWith(color: colors.textPrimary),
          ),
        ),
      ),
    );
  }
}
