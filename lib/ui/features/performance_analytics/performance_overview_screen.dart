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
    final colors = context.colors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return XfxScaffold(
          backgroundColor: colors.surface,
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
    final currency = viewModel.selectedCurrency;
    final currencies = viewModel.availableCurrencies;

    final totalPnl = viewModel.totalReportedProfitLoss;
    final cumulativePct = viewModel.cumulativePercentage;
    final equity = viewModel.currentInvestmentEquity;
    final latest = viewModel.latestRecord;
    final monthSummary = viewModel.thisMonthSummary;

    final latestColor = latest == null || latest.dailyPercentage == 0
        ? colors.textPrimary
        : (latest.dailyPercentage > 0 ? colors.success : colors.error);

    final monthPct = monthSummary.percentage;
    final monthColor = monthPct == null || monthPct == 0
        ? colors.textSecondary
        : (monthPct > 0 ? colors.success : colors.error);

    final monthLabel = DateFormat('MMMM yyyy').format(monthSummary.month);

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: viewModel.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          _PerformanceHeroCard(
            selectedCurrency: currency,
            availableCurrencies: currencies,
            onCurrencyChanged: viewModel.setCurrency,
            totalReportedProfitLoss: totalPnl,
            cumulativePercentage: cumulativePct,
            currentInvestmentEquity: equity,
          ),
          const SizedBox(height: AppSpacing.md),
          const XfxBanner(
            variant: XfxBannerVariant.info,
            message:
                'Reported performance · Approved records. Not guaranteed or live MT5 data.',
          ),
          const SizedBox(height: AppSpacing.lg),
          _PerformanceChartCard(
            selectedCurrency: currency,
            chartMode: viewModel.chartMode,
            onChartModeChanged: viewModel.setChartMode,
            chartRange: viewModel.chartRange,
            onChartRangeChanged: viewModel.setChartRange,
            points: viewModel.chartPoints,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _SummaryStatCard(
                  icon: Icons.today_outlined,
                  label: latest != null
                      ? 'Latest · ${AppFormatters.formatShortDate(latest.tradingDate)}'
                      : 'Latest daily result',
                  value: AppFormatters.formatPercentage(latest?.dailyPercentage),
                  subtitle: 'Latest approved daily %',
                  valueColor: latestColor,
                  iconTint: latest != null && latest.dailyPercentage < 0
                      ? colors.errorSurface
                      : colors.accentTintSurface,
                  iconColor: latest != null && latest.dailyPercentage < 0
                      ? colors.error
                      : colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _SummaryStatCard(
                  icon: Icons.calendar_month_outlined,
                  label: 'This month',
                  value: AppFormatters.formatPercentage(
                    monthPct,
                    unavailableLabel: 'No records',
                  ),
                  subtitle: '$monthLabel · Approved',
                  valueColor: monthColor,
                  iconTint: monthPct != null && monthPct < 0
                      ? colors.errorSurface
                      : colors.accentTintSurface,
                  iconColor: monthPct != null && monthPct < 0
                      ? colors.error
                      : colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Performance history',
            icon: Icons.history_rounded,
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
            icon: Icons.tune_rounded,
            onPressed: () => showPerformanceFiltersSheet(
              context: context,
              viewModel: viewModel,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _PerformanceHeroCard extends StatelessWidget {
  const _PerformanceHeroCard({
    required this.selectedCurrency,
    required this.availableCurrencies,
    required this.onCurrencyChanged,
    required this.totalReportedProfitLoss,
    required this.cumulativePercentage,
    required this.currentInvestmentEquity,
  });

  final AppCurrency selectedCurrency;
  final List<AppCurrency> availableCurrencies;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final double? totalReportedProfitLoss;
  final double? cumulativePercentage;
  final double? currentInvestmentEquity;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final pct = cumulativePercentage;
    final pctIcon = pct == null || pct == 0
        ? Icons.remove_rounded
        : (pct > 0 ? Icons.north_east_rounded : Icons.south_east_rounded);
    final pctColor = pct == null || pct == 0
        ? colors.heroTextMuted
        : (pct > 0 ? colors.heroAccent : colors.errorSurface);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: AppSpacing.cardShadowBlur,
            offset: const Offset(0, AppSpacing.cardShadowOffsetY),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        child: Stack(
          children: [
            Positioned(
              right: -AppSpacing.xxxl,
              top: -AppSpacing.xxxl,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 3.0,
                  height: AppSpacing.huge * 3.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Positioned(
              left: -AppSpacing.huge,
              bottom: -AppSpacing.huge,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 2.4,
                  height: AppSpacing.huge * 2.4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Total reported profit / loss',
                          style: typography.bodyMuted.copyWith(
                            color: colors.heroTextMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (availableCurrencies.length > 1)
                        _HeroCurrencyPillToggle(
                          currencies: availableCurrencies,
                          selectedCurrency: selectedCurrency,
                          onCurrencyChanged: onCurrencyChanged,
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.heroSurface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                            border: Border.all(
                              color: colors.heroBorder,
                              width: AppSpacing.borderHairline,
                            ),
                          ),
                          child: Text(
                            selectedCurrency.code,
                            style: typography.captionStrong.copyWith(
                              color: colors.onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppFormatters.formatCurrency(
                        totalReportedProfitLoss,
                        currency: selectedCurrency,
                        showPlusSign: true,
                        unavailableLabel: 'Unavailable',
                      ),
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          pctIcon,
                          size: AppSpacing.iconXs,
                          color: pctColor,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            pct != null
                                ? '${AppFormatters.formatPercentage(pct)} cumulative · ${selectedCurrency.code} investments'
                                : 'No cumulative return recorded · ${selectedCurrency.code} investments',
                            style: typography.captionStrong.copyWith(
                              color: pctColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(
                        color: colors.heroBorder,
                        width: AppSpacing.borderHairline,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: AppSpacing.iconSm,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Current investment equity',
                            style: typography.caption.copyWith(
                              color: colors.heroTextMuted,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              AppFormatters.formatCurrency(
                                currentInvestmentEquity,
                                currency: selectedCurrency,
                                unavailableLabel: 'Unavailable',
                              ),
                              style: typography.financialRow.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCurrencyPillToggle extends StatelessWidget {
  const _HeroCurrencyPillToggle({
    required this.currencies,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final List<AppCurrency> currencies;
  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: colors.heroBorder,
          width: AppSpacing.borderHairline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: currencies.map((currency) {
          final isSelected = currency == selectedCurrency;
          return GestureDetector(
            onTap: () => onCurrencyChanged(currency),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isSelected ? colors.heroAccent : colors.transparent,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                currency.code,
                style: typography.captionStrong.copyWith(
                  color: isSelected ? colors.onHeroAccent : colors.onPrimary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PerformanceChartCard extends StatelessWidget {
  const _PerformanceChartCard({
    required this.selectedCurrency,
    required this.chartMode,
    required this.onChartModeChanged,
    required this.chartRange,
    required this.onChartRangeChanged,
    required this.points,
  });

  final AppCurrency selectedCurrency;
  final PerformanceChartMode chartMode;
  final ValueChanged<PerformanceChartMode> onChartModeChanged;
  final PerformanceChartRange chartRange;
  final ValueChanged<PerformanceChartRange> onChartRangeChanged;
  final List<XfxChartPoint> points;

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
                      '${chartMode.label} return · ${selectedCurrency.code}',
                      style: typography.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _PillSegmentedBar<PerformanceChartMode>(
            items: PerformanceChartMode.values,
            selected: chartMode,
            labelBuilder: (m) => m.label,
            onChanged: onChartModeChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          _PillSegmentedBar<PerformanceChartRange>(
            items: PerformanceChartRange.values,
            selected: chartRange,
            labelBuilder: (r) => r.label,
            onChanged: onChartRangeChanged,
          ),
          const SizedBox(height: AppSpacing.md),
          XfxLineChart(
            points: points,
            valueSuffix: '%',
            emptyMessage:
                'Approved performance will appear after the first trading result is published.',
          ),
        ],
      ),
    );
  }
}

class _PillSegmentedBar<T> extends StatelessWidget {
  const _PillSegmentedBar({
    required this.items,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
  });

  final List<T> items;
  final T selected;
  final String Function(T item) labelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(item),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colors.surfaceElevated
                      : colors.transparent,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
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
                  labelBuilder(item),
                  style: isSelected
                      ? typography.tabLabelActive
                      : typography.tabLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    required this.iconTint,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color valueColor;
  final Color iconTint;
  final Color iconColor;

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
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: iconTint,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: AppSpacing.iconSm,
              color: iconColor,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: typography.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: typography.financialMedium.copyWith(color: valueColor),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: typography.caption.copyWith(color: colors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
