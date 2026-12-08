import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../dashboard_view_model.dart';

/// Reported performance chart card with pill `1W | 1M | 3M | All` selector and
/// honest empty state when no approved performance records exist.
class DashboardPerformanceSection extends StatelessWidget {
  const DashboardPerformanceSection({
    super.key,
    required this.selectedRange,
    required this.onRangeChanged,
    required this.points,
    required this.selectedCurrency,
    this.dateRangeLabel,
    this.onViewTap,
  });

  final PerformanceRange selectedRange;
  final ValueChanged<PerformanceRange> onRangeChanged;
  final List<XfxChartPoint> points;
  final AppCurrency selectedCurrency;
  final String? dateRangeLabel;
  final VoidCallback? onViewTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSpacing.iconBadgeSize,
                height: AppSpacing.iconBadgeSize,
                decoration: BoxDecoration(
                  color: colors.accentTintSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.insights_rounded,
                  size: AppSpacing.iconSm,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Reported performance', style: typography.cardTitle),
                    Text(
                      dateRangeLabel != null
                          ? '${selectedCurrency.code} · $dateRangeLabel'
                          : 'Reported equity · ${selectedCurrency.code}',
                      style: typography.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (onViewTap != null)
                InkWell(
                  onTap: onViewTap,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accentTintSurface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View',
                          style: typography.captionStrong.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Icon(
                          Icons.north_east_rounded,
                          size: AppSpacing.iconXs,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            child: Row(
              children: PerformanceRange.values.map((range) {
                final isSelected = range == selectedRange;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onRangeChanged(range),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.surfaceElevated
                            : colors.transparent,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: colors.cardShadow,
                                  blurRadius: AppSpacing.sm,
                                  offset: const Offset(0, AppSpacing.xxs),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        range.label,
                        style: isSelected
                            ? typography.tabLabelActive
                            : typography.tabLabel,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxLineChart(
            points: points,
            emptyMessage:
                'No reported performance records are available for this period yet.',
          ),
        ],
      ),
    );
  }
}
