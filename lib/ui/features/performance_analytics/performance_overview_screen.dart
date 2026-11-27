import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'performance_analytics_view_model.dart';
import 'performance_filters_sheet.dart';
import 'performance_history_screen.dart';
import 'widgets/performance_state_view.dart';

/// Performance & Analytics Overview screen.
///
/// Displays administrator-reported profit/loss, cumulative percentage,
/// current investment equity, interactive Daily/Cumulative & 1W/1M/3M/All
/// chart, Today & This month summaries, and navigation to history & filters.
class PerformanceOverviewScreen extends StatelessWidget {
  const PerformanceOverviewScreen({
    super.key,
    required this.viewModel,
    this.onViewInvestment,
    this.onViewInvestments,
    this.onReturnHome,
  });

  final PerformanceAnalyticsViewModel viewModel;
  final void Function(String investmentId)? onViewInvestment;
  final VoidCallback? onViewInvestments;
  final VoidCallback? onReturnHome;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Performance'),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (viewModel.isLoading) {
      return PerformanceStateView(
        kind: XfxStateKind.loading,
        title: 'Loading reported performance',
        message: 'Retrieving approved reported daily records...',
        primaryLabel: 'Refresh',
        onPrimaryAction: viewModel.refresh,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: onReturnHome,
      );
    }

    if (viewModel.error != null) {
      return PerformanceStateView.fromException(
        viewModel.error!,
        onRetry: viewModel.refresh,
        onViewInvestments: onViewInvestments,
        onReturnHome: onReturnHome,
      );
    }

    if (viewModel.currencyRecords.isEmpty &&
        viewModel.currencyInvestments.isEmpty) {
      return PerformanceStateView(
        kind: XfxStateKind.empty,
        title: 'No reported performance yet',
        message:
            'Approved performance will appear after the first trading result is published. No projected returns are displayed.',
        primaryLabel: onViewInvestments != null ? 'View investments' : 'Refresh',
        onPrimaryAction: onViewInvestments ?? viewModel.refresh,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: onReturnHome,
      );
    }

    if (viewModel.filteredRecords.isEmpty && viewModel.hasActiveFilters) {
      return PerformanceStateView(
        kind: XfxStateKind.noResults,
        title: 'No matching performance',
        message:
            'No approved records match this date range, package and investment.',
        primaryLabel: 'Clear filters',
        onPrimaryAction: viewModel.clearFilters,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: onReturnHome,
      );
    }

    final colors = context.colors;
    final typography = context.typography;
    final currency = viewModel.selectedCurrency;
    final currencies = viewModel.availableCurrencies;

    final totalPnl = viewModel.totalReportedProfitLoss;
    final cumulativePct = viewModel.cumulativePercentage;
    final equity = viewModel.currentInvestmentEquity;
    final latest = viewModel.latestRecord;
    final monthSummary = viewModel.thisMonthSummary;

    final pnlColor = totalPnl == null || totalPnl == 0
        ? colors.textPrimary
        : (totalPnl > 0 ? colors.success : colors.error);

    final cumulativeColor = cumulativePct == null || cumulativePct == 0
        ? colors.textSecondary
        : (cumulativePct > 0 ? colors.success : colors.error);

    final latestColor = latest == null || latest.dailyPercentage == 0
        ? colors.textPrimary
        : (latest.dailyPercentage > 0 ? colors.success : colors.error);

    final monthPct = monthSummary.percentage;
    final monthColor = monthPct == null || monthPct == 0
        ? colors.textSecondary
        : (monthPct > 0 ? colors.success : colors.error);

    final monthLabel = DateFormat('MMMM yyyy').format(monthSummary.month);

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const XfxBanner(
            variant: XfxBannerVariant.info,
            message:
                'Reported performance · Approved records. Not guaranteed or live MT5 data.',
          ),
          if (currencies.length > 1) ...[
            const SizedBox(height: AppSpacing.md),
            XfxSegmentedTabs<AppCurrency>(
              items: currencies,
              selected: currency,
              labelBuilder: (c) => c.code,
              onChanged: viewModel.setCurrency,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text('Total reported profit / loss', style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppFormatters.formatCurrency(
              totalPnl,
              currency: currency,
              showPlusSign: true,
              unavailableLabel: 'Unavailable',
            ),
            style: typography.financialHero.copyWith(color: pnlColor),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            cumulativePct != null
                ? '${AppFormatters.formatPercentage(cumulativePct)} cumulative · ${currency.code} investments'
                : 'No cumulative return recorded · ${currency.code} investments',
            style: typography.bodyMuted.copyWith(color: cumulativeColor),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Current investment equity',
            value: AppFormatters.formatCurrency(
              equity,
              currency: currency,
              unavailableLabel: 'Unavailable',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxSegmentedTabs<PerformanceChartMode>(
            items: PerformanceChartMode.values,
            selected: viewModel.chartMode,
            labelBuilder: (m) => m.label,
            onChanged: viewModel.setChartMode,
          ),
          XfxSegmentedTabs<PerformanceChartRange>(
            items: PerformanceChartRange.values,
            selected: viewModel.chartRange,
            labelBuilder: (r) => r.label,
            onChanged: viewModel.setChartRange,
          ),
          const SizedBox(height: AppSpacing.md),
          XfxLineChart(
            points: viewModel.chartPoints,
            valueSuffix: '%',
            emptyMessage:
                'Approved performance will appear after the first trading result is published.',
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: latest != null
                ? 'Latest · ${AppFormatters.formatShortDate(latest.tradingDate)}'
                : 'Latest daily result',
            subtitle: 'Latest approved daily percentage',
            value: AppFormatters.formatPercentage(latest?.dailyPercentage),
            valueColor: latestColor,
          ),
          XfxKeyValueRow(
            label: 'This month',
            subtitle: '$monthLabel · Approved records',
            value: AppFormatters.formatPercentage(
              monthPct,
              unavailableLabel: 'No records',
            ),
            valueColor: monthColor,
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Performance history',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PerformanceHistoryScreen(
                  viewModel: viewModel,
                  onViewInvestment: onViewInvestment,
                  onViewInvestments: onViewInvestments,
                  onReturnHome: onReturnHome,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: viewModel.hasActiveFilters
                ? 'Date, package and investment (Filtered)'
                : 'Date, package and investment',
            variant: XfxButtonVariant.secondary,
            onPressed: () => showPerformanceFiltersSheet(
              context: context,
              viewModel: viewModel,
            ),
          ),
        ],
      ),
    );
  }
}
