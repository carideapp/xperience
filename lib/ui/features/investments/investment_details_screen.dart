import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'investment_maturity_screens.dart';
import 'investment_performance_history_screen.dart';
import 'investment_transactions_screen.dart';
import 'investments_overview_screen.dart';
import 'investments_view_model.dart';

class InvestmentDetailsScreen extends StatefulWidget {
  const InvestmentDetailsScreen({
    super.key,
    required this.investmentId,
    this.initialInvestment,
    this.onNavigateToSubscription,
    this.onNavigateToWalletDeposit,
    this.onNavigateToCapitalWithdrawal,
  });

  final String investmentId;
  final InvestmentRecord? initialInvestment;
  final VoidCallback? onNavigateToSubscription;
  final VoidCallback? onNavigateToWalletDeposit;
  final void Function(InvestmentRecord investment)?
      onNavigateToCapitalWithdrawal;

  @override
  State<InvestmentDetailsScreen> createState() =>
      _InvestmentDetailsScreenState();
}

class _InvestmentDetailsScreenState extends State<InvestmentDetailsScreen> {
  ChartTimeframe _timeframe = ChartTimeframe.oneMonth;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Investment details'),
      body: StreamBuilder<InvestmentRecord?>(
        stream: vm.watchInvestmentById(widget.investmentId),
        initialData: widget.initialInvestment,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading investment details...',
            );
          }

          if (snapshot.hasError) {
            return XfxStateView.fromException(
              AppException.from(snapshot.error!),
              onRetry: () => setState(() {}),
            );
          }

          final investment = snapshot.data;
          if (investment == null) {
            return XfxStateView(
              kind: XfxStateKind.empty,
              title: 'Investment not found',
              message: 'This investment record is no longer available.',
              actionLabel: 'Back to investments',
              onAction: () => Navigator.of(context).maybePop(),
            );
          }

          return _DetailsContent(
            investment: investment,
            timeframe: _timeframe,
            onTimeframeChanged: (tf) => setState(() => _timeframe = tf),
            onNavigateToSubscription: widget.onNavigateToSubscription,
            onNavigateToWalletDeposit: widget.onNavigateToWalletDeposit,
            onNavigateToCapitalWithdrawal: widget.onNavigateToCapitalWithdrawal,
          );
        },
      ),
    );
  }
}

class _DetailsContent extends StatelessWidget {
  const _DetailsContent({
    required this.investment,
    required this.timeframe,
    required this.onTimeframeChanged,
    this.onNavigateToSubscription,
    this.onNavigateToWalletDeposit,
    this.onNavigateToCapitalWithdrawal,
  });

  final InvestmentRecord investment;
  final ChartTimeframe timeframe;
  final ValueChanged<ChartTimeframe> onTimeframeChanged;
  final VoidCallback? onNavigateToSubscription;
  final VoidCallback? onNavigateToWalletDeposit;
  final void Function(InvestmentRecord investment)?
      onNavigateToCapitalWithdrawal;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    final pnl = investment.reportedProfitLoss;
    final pnlPct = investment.initialCapital > 0
        ? (pnl / investment.initialCapital) * 100
        : null;

    final remainingDays = investment.remainingDays;
    final remainingLabel = remainingDays == 0
        ? 'Matured'
        : (remainingDays >= 30
            ? '${(remainingDays / 30).ceil()} ${(remainingDays / 30).ceil() == 1 ? 'month' : 'months'} remaining'
            : '$remainingDays ${remainingDays == 1 ? 'day' : 'days'} remaining');

    final isMatured = investment.status == InvestmentStatus.matured ||
        investment.status == InvestmentStatus.partiallyWithdrawn;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        StreamBuilder<List<PerformanceRecord>>(
          stream: vm.watchPerformanceForInvestment(investment.id),
          builder: (context, perfSnap) {
            final records = perfSnap.data ?? const <PerformanceRecord>[];
            final hasPerformance = records.isNotEmpty || pnl != 0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InvestmentDetailsHeroCard(
                  investment: investment,
                  hasPerformance: hasPerformance,
                  pnl: pnl,
                  pnlPct: pnlPct,
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _DetailsMetricCard(
                        icon: Icons.savings_outlined,
                        label: 'Initial capital',
                        value: AppFormatters.formatCurrency(
                          investment.initialCapital,
                          currency: investment.currency,
                          decimalDigits: 0,
                        ),
                        subtitle: '${investment.durationMonths}-month term',
                        accentColor: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _DetailsMetricCard(
                        icon: Icons.event_available_rounded,
                        label: 'Maturity date',
                        value: AppFormatters.formatShortDate(
                          investment.maturityDate,
                        ),
                        subtitle: remainingLabel,
                        accentColor:
                            isMatured ? colors.success : colors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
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
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.show_chart_rounded,
                              size: AppSpacing.iconSm,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Equity curve',
                                  style: typography.cardTitle,
                                ),
                                Text(
                                  'Approved platform-reported performance',
                                  style: typography.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxSegmentedTabs<ChartTimeframe>(
                        items: ChartTimeframe.values,
                        selected: timeframe,
                        labelBuilder: (tf) => switch (tf) {
                          ChartTimeframe.oneMonth => '1M',
                          ChartTimeframe.threeMonths => '3M',
                          ChartTimeframe.all => 'All',
                        },
                        onChanged: onTimeframeChanged,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _PerformanceChartSection(
                        investment: investment,
                        records: records,
                        timeframe: timeframe,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxCard(
          elevated: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Allocation terms', style: typography.cardTitle),
                  XfxStatusBadge(
                    label: investmentStatusLabel(investment.status),
                    tone: investmentStatusTone(investment.status),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              XfxKeyValueRow(
                label: 'Start → maturity',
                subtitle:
                    '${investment.startDate.year} · ${investment.durationMonths}-month investment · $remainingLabel',
                value:
                    '${AppFormatters.formatShortDate(investment.startDate)} → ${AppFormatters.formatShortDate(investment.maturityDate)}',
              ),
              XfxKeyValueRow(
                label: 'Investment status',
                value: investmentStatusLabel(investment.status),
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxCard(
          elevated: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Records & ledger', style: typography.cardTitle),
              const SizedBox(height: AppSpacing.md),
              _DetailsNavTile(
                icon: Icons.bar_chart_rounded,
                title: 'Daily performance',
                subtitle: 'Platform-reported records',
                trailingLabel: 'View history',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: InvestmentPerformanceHistoryScreen(
                          investment: investment,
                        ),
                      ),
                    ),
                  );
                },
              ),
              Divider(color: colors.border, height: AppSpacing.xl),
              _DetailsNavTile(
                icon: Icons.receipt_long_rounded,
                title: 'Transactions',
                subtitle: 'Wallet ledger entries for this allocation',
                trailingLabel: 'View ledger',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: InvestmentTransactionsScreen(
                          investment: investment,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const XfxBanner(
          variant: XfxBannerVariant.neutral,
          message:
              'Capital withdrawal becomes eligible at maturity. Profit withdrawal is subject to server-confirmed Saturday eligibility.',
        ),
        const SizedBox(height: AppSpacing.lg),
        if (isMatured)
          XfxButton(
            label: 'Review settlement',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: CapitalSettlementScreen(
                      investment: investment,
                      onWithdrawCapital: onNavigateToCapitalWithdrawal != null
                          ? () => onNavigateToCapitalWithdrawal!(investment)
                          : null,
                      onNavigateToSubscription: onNavigateToSubscription,
                      onNavigateToWalletDeposit: onNavigateToWalletDeposit,
                    ),
                  ),
                ),
              );
            },
          )
        else
          XfxButton(
            label: 'View maturity',
            variant: XfxButtonVariant.secondary,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: UpcomingMaturityScreen(investment: investment),
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _InvestmentDetailsHeroCard extends StatelessWidget {
  const _InvestmentDetailsHeroCard({
    required this.investment,
    required this.hasPerformance,
    required this.pnl,
    required this.pnlPct,
  });

  final InvestmentRecord investment;
  final bool hasPerformance;
  final double pnl;
  final double? pnlPct;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final pnlIcon = !hasPerformance
        ? Icons.schedule_rounded
        : pnl > 0
            ? Icons.north_east_rounded
            : pnl < 0
                ? Icons.south_east_rounded
                : Icons.remove_rounded;
    final pnlTint = !hasPerformance
        ? colors.heroTextMuted
        : pnl >= 0
            ? colors.heroAccent
            : colors.errorSurface;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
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
                  width: AppSpacing.huge * 3.2,
                  height: AppSpacing.huge * 3.2,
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
                  width: AppSpacing.huge * 2.5,
                  height: AppSpacing.huge * 2.5,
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
                    children: [
                      Flexible(
                        child: Text(
                          '${investment.packageName} · ${investment.reference}',
                          style: typography.captionStrong.copyWith(
                            color: colors.heroTextMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.heroAccent,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          investmentStatusLabel(investment.status),
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Current investment equity',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppFormatters.formatCurrency(
                        investment.currentEquity,
                        currency: investment.currency,
                        decimalDigits: 0,
                      ),
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                        Icon(pnlIcon, size: AppSpacing.iconXs, color: pnlTint),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            hasPerformance
                                ? '${AppFormatters.formatCurrency(pnl, currency: investment.currency, decimalDigits: 0, showPlusSign: true)} reported profit · ${AppFormatters.formatPercentage(pnlPct)}'
                                : 'No reported performance yet',
                            style: typography.captionStrong.copyWith(
                              color: pnlTint,
                            ),
                            overflow: TextOverflow.ellipsis,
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

class _DetailsMetricCard extends StatelessWidget {
  const _DetailsMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accentColor;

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
              color: colors.accentTintSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: AppSpacing.iconSm, color: accentColor),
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
            child: Text(value, style: typography.financialRow),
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

class _DetailsNavTile extends StatelessWidget {
  const _DetailsNavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailingLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String trailingLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            Container(
              width: AppSpacing.iconBadgeSize,
              height: AppSpacing.iconBadgeSize,
              decoration: BoxDecoration(
                color: colors.accentTintSurface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: AppSpacing.iconSm, color: colors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(subtitle, style: typography.caption),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              trailingLabel,
              style: typography.buttonCompact.copyWith(color: colors.primary),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.iconSm,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _PerformanceChartSection extends StatelessWidget {
  const _PerformanceChartSection({
    required this.investment,
    required this.records,
    required this.timeframe,
  });

  final InvestmentRecord investment;
  final List<PerformanceRecord> records;
  final ChartTimeframe timeframe;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    if (records.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Text(
          'Approved performance will appear after the first result is published.',
          style: typography.bodyMuted,
        ),
      );
    }

    final now = DateTime.now();
    final cutoff = switch (timeframe) {
      ChartTimeframe.oneMonth => now.subtract(const Duration(days: 30)),
      ChartTimeframe.threeMonths => now.subtract(const Duration(days: 90)),
      ChartTimeframe.all => DateTime.fromMillisecondsSinceEpoch(0),
    };

    final filtered = records
        .where((r) => r.tradingDate.isAfter(cutoff))
        .toList()
      ..sort((a, b) => a.tradingDate.compareTo(b.tradingDate));

    double runningEquity = investment.initialCapital;
    final points = filtered.map((r) {
      runningEquity += r.investmentImpactAmount ??
          (runningEquity * (r.dailyPercentage / 100));
      return XfxChartPoint(
        label: AppFormatters.formatShortDate(r.tradingDate),
        value: runningEquity,
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        XfxLineChart(
          points: points,
          emptyMessage:
              'Approved performance will appear after the first result is published.',
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${investment.currency.code} equity · ${AppFormatters.formatCurrency(investment.initialCapital, currency: investment.currency, decimalDigits: 0)} → ${AppFormatters.formatCurrency(investment.currentEquity, currency: investment.currency, decimalDigits: 0)}',
          style: typography.caption,
        ),
      ],
    );
  }
}
