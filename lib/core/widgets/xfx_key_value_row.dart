import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Hairline-divided key/value row used across dashboards, wallet, and details.
class XfxKeyValueRow extends StatelessWidget {
  const XfxKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.valueColor,
    this.showDivider = true,
    this.onTap,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color? valueColor;
  final bool showDivider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final row = Padding(
      padding: AppSpacing.listItemPadding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxValueWidth = constraints.maxWidth * 0.58;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: typography.body),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(subtitle!, style: typography.caption),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxValueWidth),
                child: Text(
                  value,
                  style: typography.financialRow.copyWith(
                    color: valueColor ?? colors.textPrimary,
                  ),
                  textAlign: TextAlign.end,
                  softWrap: true,
                ),
              ),
            ],
          );
        },
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onTap != null) InkWell(onTap: onTap, child: row) else row,
        if (showDivider)
          Divider(color: colors.border, height: AppSpacing.borderHairline),
      ],
    );
  }
}

/// Navigation list row with title, optional subtitle, and trailing chevron `>`.
class XfxNavRow extends StatelessWidget {
  const XfxNavRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.showDivider = true,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.listItemPadding,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: typography.cardTitle.copyWith(
                          color: destructive
                              ? colors.error
                              : colors.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(subtitle!, style: typography.bodyMuted),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trailing!,
                ],
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppSpacing.iconSm,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(color: colors.border, height: AppSpacing.borderHairline),
      ],
    );
  }
}
