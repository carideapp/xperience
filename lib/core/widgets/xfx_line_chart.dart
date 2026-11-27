import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'xfx_state_view.dart';

class XfxChartPoint {
  const XfxChartPoint({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;
}

/// Restrained solid-burgundy line chart matching Figma (`Home.png` & `Performance.png`).
/// Zero gradients or area fills. Shows an honest empty state if `points` is empty.
class XfxLineChart extends StatelessWidget {
  const XfxLineChart({
    super.key,
    required this.points,
    this.emptyMessage = 'No performance data available yet.',
    this.valueSuffix = '',
    this.height = AppSpacing.chartHeight,
  });

  final List<XfxChartPoint> points;
  final String emptyMessage;
  final String valueSuffix;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: XfxStateView(
          kind: XfxStateKind.empty,
          title: 'Performance data unavailable',
          message: emptyMessage,
          compact: true,
        ),
      );
    }

    final colors = context.colors;
    final typography = context.typography;
    final spots = List.generate(
      points.length,
      (i) => FlSpot(i.toDouble(), points[i].value),
    );

    final minY = points.map((p) => p.value).reduce((a, b) => a < b ? a : b);
    final maxY = points.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final span = (maxY - minY).abs();
    final padding = span == 0 ? 1.0 : span * 0.15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: LineChart(
            LineChartData(
              minY: minY - padding,
              maxY: maxY + padding,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: colors.chartGrid,
                  strokeWidth: AppSpacing.borderHairline,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: valueSuffix.isNotEmpty,
                    reservedSize: 40,
                    getTitlesWidget: (val, _) => Text(
                      '${val.toStringAsFixed(0)}$valueSuffix',
                      style: typography.caption,
                    ),
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => colors.surfaceElevated,
                  getTooltipItems: (touched) => touched.map((spot) {
                    final idx = spot.x.toInt();
                    final label = idx >= 0 && idx < points.length
                        ? points[idx].label
                        : '';
                    return LineTooltipItem(
                      '$label\n${spot.y.toStringAsFixed(2)}$valueSuffix',
                      typography.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: false,
                  color: colors.chartLine,
                  barWidth: 2.5,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(show: false),
                ),
              ],
            ),
          ),
        ),
        if (points.length >= 2) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(points.first.label, style: typography.caption),
              if (points.length >= 3)
                Text(
                  points[points.length ~/ 2].label,
                  style: typography.caption,
                ),
              Text(points.last.label, style: typography.caption),
            ],
          ),
        ],
      ],
    );
  }
}
