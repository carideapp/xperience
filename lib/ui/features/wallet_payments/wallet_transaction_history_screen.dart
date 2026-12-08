import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'deposit_details_screen.dart';
import 'transaction_details_screen.dart';
import 'transaction_filters_sheet.dart';
import 'wallet_transaction_tile.dart';
import 'wallet_view_model.dart';

/// Full wallet transaction history with emerald summary header,
/// elevated filter card, and multi-criteria ledger list.
class WalletTransactionHistoryScreen extends StatelessWidget {
  const WalletTransactionHistoryScreen({
    super.key,
    required this.viewModel,
    this.onViewInvestment,
    this.onMakeDeposit,
  });

  final WalletViewModel viewModel;
  final ValueChanged<String>? onViewInvestment;
  final VoidCallback? onMakeDeposit;

  void _openTransaction(BuildContext context, WalletTransaction tx) {
    if (tx.type == TransactionType.deposit) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => DepositDetailsScreen(transaction: tx),
        ),
      );
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TransactionDetailsScreen(
          transaction: tx,
          onViewInvestment: onViewInvestment,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final filtered = viewModel.filteredTransactions;
        final allEmpty = viewModel.transactions.isEmpty;
        final filterCount = viewModel.activeFilterCount;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(title: 'Transaction history'),
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: viewModel.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                _HistorySummaryHero(
                  recordCount: filtered.length,
                  totalCount: viewModel.transactions.length,
                  activeTab: viewModel.historyTab,
                  filterCount: filterCount,
                  filterCurrency: viewModel.filterCurrency,
                  isLoading: viewModel.isLoadingTransactions && allEmpty,
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      XfxSegmentedTabs<WalletHistoryTab>(
                        items: WalletHistoryTab.values,
                        selected: viewModel.historyTab,
                        labelBuilder: (tab) => switch (tab) {
                          WalletHistoryTab.all => 'All',
                          WalletHistoryTab.deposits => 'Deposits',
                          WalletHistoryTab.withdrawals => 'Withdrawals',
                        },
                        onChanged: viewModel.setHistoryTab,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxButton(
                        label: filterCount > 0
                            ? 'Date, type, currency and status ($filterCount)'
                            : 'Date, type, currency and status',
                        variant: XfxButtonVariant.secondary,
                        compact: true,
                        icon: Icons.tune_rounded,
                        onPressed: () => showTransactionFiltersSheet(
                          context: context,
                          viewModel: viewModel,
                        ),
                      ),
                      if (filterCount > 0) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Align(
                          alignment: Alignment.centerRight,
                          child: XfxLinkAction(
                            label: 'Clear filters',
                            onTap: viewModel.clearFilters,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _buildBody(
                  context,
                  filtered: filtered,
                  allEmpty: allEmpty,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required List<WalletTransaction> filtered,
    required bool allEmpty,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    if (viewModel.isLoadingTransactions && allEmpty) {
      return const XfxCard(
        elevated: true,
        padding: EdgeInsets.all(AppSpacing.xl),
        child: XfxStateView(
          kind: XfxStateKind.loading,
          compact: true,
          message: 'Loading confirmed transactions...',
        ),
      );
    }

    if (viewModel.transactionsError != null && allEmpty) {
      return XfxCard(
        elevated: true,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: XfxStateView.fromException(
          viewModel.transactionsError!,
          onRetry: viewModel.refresh,
          compact: true,
        ),
      );
    }

    if (allEmpty) {
      return XfxCard(
        elevated: true,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: XfxStateView(
          kind: XfxStateKind.empty,
          compact: true,
          title: 'No wallet transactions yet',
          message:
              'Your NGN and USD wallets are ready. Fund a wallet to begin. Currencies are managed separately.',
          actionLabel: viewModel.canInitiateDeposit && onMakeDeposit != null
              ? 'Make a deposit'
              : null,
          onAction: viewModel.canInitiateDeposit ? onMakeDeposit : null,
          secondaryActionLabel: 'Back to wallet',
          onSecondaryAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    if (filtered.isEmpty) {
      return XfxCard(
        elevated: true,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: XfxStateView(
          kind: XfxStateKind.noResults,
          compact: true,
          title: 'No matching transactions',
          message:
              'There are no transactions for this combination of dates, currency, status and type.',
          actionLabel: 'Clear filters',
          onAction: () {
            viewModel.clearFilters();
            viewModel.setHistoryTab(WalletHistoryTab.all);
          },
          secondaryActionLabel: 'Back to wallet',
          onSecondaryAction: () => Navigator.of(context).pop(),
        ),
      );
    }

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
                  Icons.receipt_long_rounded,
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
                      'Confirmed ledger entries',
                      style: typography.cardTitle,
                    ),
                    Text(
                      '${filtered.length} ${filtered.length == 1 ? 'transaction' : 'transactions'} shown',
                      style: typography.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ...List.generate(filtered.length, (index) {
            final tx = filtered[index];
            return WalletTransactionTile(
              transaction: tx,
              showCurrencyInSubtitle: true,
              showDivider: index < filtered.length - 1,
              onTap: () => _openTransaction(context, tx),
            );
          }),
        ],
      ),
    );
  }
}

class _HistorySummaryHero extends StatelessWidget {
  const _HistorySummaryHero({
    required this.recordCount,
    required this.totalCount,
    required this.activeTab,
    required this.filterCount,
    required this.filterCurrency,
    required this.isLoading,
  });

  final int recordCount;
  final int totalCount;
  final WalletHistoryTab activeTab;
  final int filterCount;
  final AppCurrency? filterCurrency;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final tabLabel = switch (activeTab) {
      WalletHistoryTab.all => 'All activity',
      WalletHistoryTab.deposits => 'Deposits',
      WalletHistoryTab.withdrawals => 'Withdrawals',
    };

    final scopeLabel = filterCurrency != null
        ? '${filterCurrency!.code} · $tabLabel'
        : tabLabel;

    final countText = isLoading
        ? 'Loading ledger...'
        : '$recordCount ${recordCount == 1 ? 'record' : 'records'}';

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
                  width: AppSpacing.huge * 2.2,
                  height: AppSpacing.huge * 2.2,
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: AppSpacing.iconBadgeSize,
                              height: AppSpacing.iconBadgeSize,
                              decoration: BoxDecoration(
                                color: colors.heroSurface,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                border: Border.all(
                                  color: colors.heroBorder,
                                  width: AppSpacing.borderHairline,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.receipt_long_rounded,
                                size: AppSpacing.iconSm,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: Text(
                                'Wallet ledger',
                                style: typography.cardTitle.copyWith(
                                  color: colors.onPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: filterCount > 0
                              ? colors.heroAccent
                              : colors.heroSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: filterCount > 0
                              ? null
                              : Border.all(
                                  color: colors.heroBorder,
                                  width: AppSpacing.borderHairline,
                                ),
                        ),
                        child: Text(
                          filterCount > 0
                              ? '$filterCount active ${filterCount == 1 ? 'filter' : 'filters'}'
                              : scopeLabel,
                          style: typography.captionStrong.copyWith(
                            color: filterCount > 0
                                ? colors.onHeroAccent
                                : colors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    totalCount > 0 && recordCount != totalCount
                        ? 'Showing matching entries out of $totalCount'
                        : 'Recorded wallet activity',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      countText,
                      style: typography.financialMedium.copyWith(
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
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Text(
                      'NGN and USD transactions are maintained separately',
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
