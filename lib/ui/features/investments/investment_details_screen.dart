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
  final void Function(InvestmentRecord investment)? onNavigateToCapitalWithdrawal;

  @override
  State<InvestmentDetailsScreen> createState() =>
      _InvestmentDetailsScreenState();
}

class _InvestmentDetailsScreenState extends State<InvestmentDetailsScreen> {
  ChartTimeframe _timeframe = ChartTimeframe.oneMonth;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();

    return XfxScaffold(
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
  final void Function(InvestmentRecord investment)? onNavigateToCapitalWithdrawal;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    final pnl = investment.reportedProfitLoss;
    final pnlPct = investment.initialCapital > 0
        ? (pnl / investment.initialCapital) * 100
        : null;
    final pnlColor = pnl >= 0 ? colors.success : colors.error;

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
        Text(
          '${investment.packageName} · ${investment.reference}',
          style: typography.cardTitle.copyWith(color: colors.primary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Current investment equity', style: typography.bodyMuted),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppFormatters.formatCurrency(
            investment.currentEquity,
            currency: investment.currency,
            decimalDigits: 0,
          ),
          style: typography.financialHero,
        ),
        const SizedBox(height: AppSpacing.xs),
        StreamBuilder<List<PerformanceRecord>>(
          stream: vm.watchPerformanceForInvestment(investment.id),
          builder: (context, perfSnap) {
            final records = perfSnap.data ?? const <PerformanceRecord>[];
            final hasPerformance = records.isNotEmpty || pnl != 0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasPerformance
                      ? '${AppFormatters.formatCurrency(pnl, currency: investment.currency, decimalDigits: 0, showPlusSign: true)} reported profit · ${AppFormatters.formatPercentage(pnlPct)}'
                      : 'No reported performance yet',
                  style: typography.bodyMuted.copyWith(
                    color: hasPerformance ? pnlColor : colors.success,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(
                  label: 'Initial capital',
                  value: AppFormatters.formatCurrency(
                    investment.initialCapital,
                    currency: investment.currency,
                    decimalDigits: 0,
                  ),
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
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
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
        ),
        XfxNavRow(
          title: 'Daily performance',
          subtitle: 'Platform-reported records',
          trailing: Text(
            'View history',
            style: typography.buttonCompact.copyWith(color: colors.primary),
          ),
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
        XfxNavRow(
          title: 'Transactions',
          trailing: Text(
            'View ledger',
            style: typography.buttonCompact.copyWith(color: colors.primary),
          ),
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
      ],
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
