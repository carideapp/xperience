import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'investments_view_model.dart';

class InvestmentTransactionsScreen extends StatelessWidget {
  const InvestmentTransactionsScreen({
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
      appBar: const XfxAppBar(title: 'Investment transactions'),
      body: StreamBuilder<List<WalletTransaction>>(
        stream: vm.watchTransactionsForInvestment(investment.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading investment transactions...',
            );
          }

          if (snapshot.hasError) {
            return XfxStateView.fromException(
              AppException.from(snapshot.error!),
              onRetry: () => vm.refresh(),
            );
          }

          final txs = (snapshot.data ?? const <WalletTransaction>[]).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _TransactionsHeroCard(
                investment: investment,
                transactionCount: txs.length,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (txs.isEmpty)
                const XfxCard(
                  elevated: true,
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: XfxStateView(
                    kind: XfxStateKind.empty,
                    title: 'No transactions recorded',
                    message:
                        'Ledger entries linked to this investment will appear here.',
                  ),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Ledger entries', style: typography.sectionTitle),
                    Text(
                      '${txs.length} ${txs.length == 1 ? 'entry' : 'entries'}',
                      style: typography.caption,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...txs.map((tx) {
                  final amountText = AppFormatters.formatCurrency(
                    tx.amount,
                    currency: tx.currency,
                    decimalDigits: 0,
                    showPlusSign: tx.isCredit,
                  );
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
                              color: colors.accentTintSurface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              tx.isCredit
                                  ? Icons.south_west_rounded
                                  : Icons.north_east_rounded,
                              size: AppSpacing.iconSm,
                              color: tx.isCredit
                                  ? colors.success
                                  : colors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.description,
                                  style: typography.cardTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  '${AppFormatters.formatDate(tx.createdAt)} · ${_statusLabel(tx.status)}',
                                  style: typography.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  amountText,
                                  style: typography.financialRow.copyWith(
                                    color: tx.isCredit
                                        ? colors.success
                                        : colors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              XfxStatusBadge(
                                label: _statusLabel(tx.status),
                                tone: _statusTone(tx.status),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: AppSpacing.sm),
              const XfxBanner(
                variant: XfxBannerVariant.neutral,
                message:
                    'Daily performance records and wallet ledger transactions have distinct references. Only settled amounts appear as available wallet funds.',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: 'Back to investment',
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

  String _statusLabel(TransactionStatus status) {
    return switch (status) {
      TransactionStatus.initiated => 'Initiated',
      TransactionStatus.pending => 'Pending',
      TransactionStatus.successful => 'Completed',
      TransactionStatus.failed => 'Failed',
      TransactionStatus.cancelled => 'Cancelled',
      TransactionStatus.reversed => 'Reversed',
    };
  }

  XfxBadgeTone _statusTone(TransactionStatus status) {
    return switch (status) {
      TransactionStatus.successful => XfxBadgeTone.success,
      TransactionStatus.initiated ||
      TransactionStatus.pending => XfxBadgeTone.warning,
      TransactionStatus.failed ||
      TransactionStatus.cancelled => XfxBadgeTone.error,
      TransactionStatus.reversed => XfxBadgeTone.neutral,
    };
  }
}

class _TransactionsHeroCard extends StatelessWidget {
  const _TransactionsHeroCard({
    required this.investment,
    required this.transactionCount,
  });

  final InvestmentRecord investment;
  final int transactionCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
                          investment.currency.code,
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Initial allocated capital',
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
                        investment.initialCapital,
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
                          Icons.receipt_long_rounded,
                          size: AppSpacing.iconXs,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '$transactionCount ledger ${transactionCount == 1 ? 'record' : 'records'}',
                          style: typography.captionStrong.copyWith(
                            color: colors.onPrimary,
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
