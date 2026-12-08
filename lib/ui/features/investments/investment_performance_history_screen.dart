import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'investments_view_model.dart';

class InvestmentPerformanceHistoryScreen extends StatelessWidget {
  const InvestmentPerformanceHistoryScreen({
    super.key,
    required this.investment,
  });

  final InvestmentRecord investment;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Daily performance'),
      body: StreamBuilder<List<PerformanceRecord>>(
        stream: vm.watchPerformanceForInvestment(investment.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading daily performance records...',
            );
          }

          if (snapshot.hasError) {
            return XfxStateView.fromException(
              AppException.from(snapshot.error!),
              onRetry: () => vm.refresh(),
            );
          }

          final records = (snapshot.data ?? const <PerformanceRecord>[])
              .toList()
            ..sort((a, b) => b.tradingDate.compareTo(a.tradingDate));

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _PerformanceHeroCard(
                investment: investment,
                recordCount: records.length,
              ),
              const SizedBox(height: AppSpacing.lg),
              const XfxBanner(
                variant: XfxBannerVariant.neutral,
                message:
                    'Platform-reported · Approved records only. Not live MT5 data.',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (records.isEmpty)
                const XfxCard(
                  elevated: true,
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: XfxStateView(
                    kind: XfxStateKind.empty,
                    title: 'No performance records yet',
                    message:
                        'Approved daily performance records for this investment will appear here once published.',
                  ),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Approved records', style: typography.sectionTitle),
                    Text(
                      '${records.length} ${records.length == 1 ? 'day' : 'days'}',
                      style: typography.caption,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...records.map((rec) {
                  final impact = rec.investmentImpactAmount;
                  final impactText = impact == null
                      ? ''
                      : '${AppFormatters.formatCurrency(impact, currency: rec.currency ?? investment.currency, decimalDigits: 0, showPlusSign: true)} impact · ';
                  final statusLabel = rec.status.isEmpty
                      ? 'Approved'
                      : '${rec.status[0].toUpperCase()}${rec.status.substring(1)}';
                  final isPositive = rec.dailyPercentage >= 0;
                  final pctColor = isPositive ? colors.success : colors.error;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: XfxCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        children: [
                          Container(
                            width: AppSpacing.iconBadgeSize,
                            height: AppSpacing.iconBadgeSize,
                            decoration: BoxDecoration(
                              color: isPositive
                                  ? colors.accentTintSurface
                                  : colors.errorSurface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              isPositive
                                  ? Icons.trending_up_rounded
                                  : Icons.trending_down_rounded,
                              size: AppSpacing.iconSm,
                              color: pctColor,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppFormatters.formatDate(rec.tradingDate),
                                  style: typography.cardTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  '$impactText$statusLabel',
                                  style: typography.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              AppFormatters.formatPercentage(
                                rec.dailyPercentage,
                              ),
                              style: typography.financialRow.copyWith(
                                color: pctColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: AppSpacing.sm),
              XfxButton(
                label: 'Investment details',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          );
        },
      ),
    );
  }
}

class _PerformanceHeroCard extends StatelessWidget {
  const _PerformanceHeroCard({
    required this.investment,
    required this.recordCount,
  });

  final InvestmentRecord investment;
  final int recordCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final pnl = investment.reportedProfitLoss;
    final hasPnl = recordCount > 0 || pnl != 0;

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
                          '$recordCount ${recordCount == 1 ? 'record' : 'records'}',
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                        Icon(
                          !hasPnl
                              ? Icons.schedule_rounded
                              : pnl >= 0
                                  ? Icons.north_east_rounded
                                  : Icons.south_east_rounded,
                          size: AppSpacing.iconXs,
                          color: !hasPnl
                              ? colors.heroTextMuted
                              : pnl >= 0
                                  ? colors.heroAccent
                                  : colors.errorSurface,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            hasPnl
                                ? '${AppFormatters.formatCurrency(pnl, currency: investment.currency, decimalDigits: 0, showPlusSign: true)} platform-reported P&L'
                                : 'No reported performance yet',
                            style: typography.captionStrong.copyWith(
                              color: !hasPnl
                                  ? colors.heroTextMuted
                                  : pnl >= 0
                                      ? colors.heroAccent
                                      : colors.errorSurface,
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
