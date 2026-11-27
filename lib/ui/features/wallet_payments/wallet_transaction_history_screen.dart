import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'deposit_details_screen.dart';
import 'transaction_details_screen.dart';
import 'transaction_filters_sheet.dart';
import 'wallet_transaction_tile.dart';
import 'wallet_view_model.dart';

/// Full wallet transaction history with segment tabs and multi-criteria filters.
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
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final filtered = viewModel.filteredTransactions;
        final allEmpty = viewModel.transactions.isEmpty;
        final filterCount = viewModel.activeFilterCount;

        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Transaction history'),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                ),
                child: Column(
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
                    const SizedBox(height: AppSpacing.sm),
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
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
              Expanded(
                child: _buildBody(
                  context,
                  filtered: filtered,
                  allEmpty: allEmpty,
                ),
              ),
            ],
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
    if (viewModel.isLoadingTransactions && allEmpty) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        message: 'Loading confirmed transactions...',
      );
    }

    if (viewModel.transactionsError != null && allEmpty) {
      return XfxStateView.fromException(
        viewModel.transactionsError!,
        onRetry: viewModel.refresh,
      );
    }

    if (allEmpty) {
      return XfxStateView(
        kind: XfxStateKind.empty,
        title: 'No wallet transactions yet',
        message:
            'Your NGN and USD wallets are ready. Fund a wallet to begin. Currencies are managed separately.',
        actionLabel: viewModel.canInitiateDeposit && onMakeDeposit != null
            ? 'Make a deposit'
            : null,
        onAction: viewModel.canInitiateDeposit ? onMakeDeposit : null,
        secondaryActionLabel: 'Back to wallet',
        onSecondaryAction: () => Navigator.of(context).pop(),
      );
    }

    if (filtered.isEmpty) {
      return XfxStateView(
        kind: XfxStateKind.noResults,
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
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.sm,
        ),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final tx = filtered[index];
          return WalletTransactionTile(
            transaction: tx,
            showCurrencyInSubtitle: true,
            showDivider: index < filtered.length - 1,
            onTap: () => _openTransaction(context, tx),
          );
        },
      ),
    );
  }
}
