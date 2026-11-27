import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../dashboard_view_model.dart';

/// Reported performance chart section with `1W | 1M | 3M | All` tabs and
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
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Reported performance', style: typography.sectionTitle),
            XfxLinkAction(
              label: 'View',
              onTap: onViewTap,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        XfxSegmentedTabs<PerformanceRange>(
          items: PerformanceRange.values,
          selected: selectedRange,
          labelBuilder: (r) => r.label,
          onChanged: onRangeChanged,
        ),
        const SizedBox(height: AppSpacing.sm),
        XfxLineChart(
          points: points,
          emptyMessage:
              'No reported performance records are available for this period yet.',
        ),
        if (points.isNotEmpty && dateRangeLabel != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Reported equity · ${selectedCurrency.code} · $dateRangeLabel',
            style: typography.caption,
          ),
        ],
      ],
    );
  }
}
