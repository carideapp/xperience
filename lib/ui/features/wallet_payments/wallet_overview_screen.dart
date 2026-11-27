import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'deposit_amount_screen.dart';
import 'deposit_details_screen.dart';
import 'deposit_sheets.dart';
import 'transaction_details_screen.dart';
import 'wallet_transaction_history_screen.dart';
import 'wallet_transaction_tile.dart';
import 'wallet_view_model.dart';

/// Main Wallet overview screen with separate NGN & USD currency tabs,
/// deposit initiation, withdrawal entry point, and recent transactions.
class WalletOverviewScreen extends StatelessWidget {
  const WalletOverviewScreen({
    super.key,
    required this.viewModel,
    this.onWithdrawTap,
    this.onViewInvestment,
    this.onContactSupport,
  });

  final WalletViewModel viewModel;
  final ValueChanged<AppCurrency>? onWithdrawTap;
  final ValueChanged<String>? onViewInvestment;
  final VoidCallback? onContactSupport;

  Future<void> _startDeposit(BuildContext context) async {
    if (!viewModel.canInitiateDeposit) return;
    viewModel.startDepositFlow(initialCurrency: viewModel.selectedCurrency);

    final selected = await showDepositCurrencySheet(
      context: context,
      viewModel: viewModel,
    );
    if (selected == null || !context.mounted) return;

    viewModel.setDepositCurrency(selected);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DepositAmountScreen(viewModel: viewModel),
      ),
    );
  }

  void _openHistory(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WalletTransactionHistoryScreen(
          viewModel: viewModel,
          onViewInvestment: onViewInvestment,
          onMakeDeposit: () {
            Navigator.of(context).pop();
            _startDeposit(context);
          },
        ),
      ),
    );
  }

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
        return XfxScaffold(
          appBar: const XfxAppBar(
            title: 'Wallet',
            showBack: false,
          ),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    final summary = viewModel.summary;

    if (viewModel.isLoadingSummary && summary == null) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        title: 'Retrieving wallet balances',
        message:
            'Loading confirmed balances and recent ledger entries. Do not submit duplicate payments.',
      );
    }

    if (viewModel.summaryError != null && summary == null) {
      return _buildSummaryError(context, viewModel.summaryError!);
    }

    final currency = viewModel.selectedCurrency;
    final typography = context.typography;
    final colors = context.colors;
    final recent = viewModel.recentTransactionsForSelectedCurrency;
    final pendingDeposit = viewModel.latestPendingDeposit;

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          XfxSegmentedTabs<AppCurrency>(
            items: AppCurrency.values,
            selected: currency,
            labelBuilder: (c) => c.code,
            onChanged: viewModel.selectCurrency,
          ),
          const SizedBox(height: AppSpacing.md),
          if (viewModel.platformConfig != null &&
              !viewModel.isPaymentProviderConfigured) ...[
            const XfxBanner(
              variant: XfxBannerVariant.warning,
              icon: Icons.info_outline_rounded,
              message: 'Payment service is not configured yet',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            'Available ${currency.code} balance',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppFormatters.formatCurrency(
              summary?.availableFor(currency),
              currency: currency,
            ),
            style: typography.financialHero,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Available for investment or eligible withdrawal',
            style: typography.caption,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: XfxButton(
                  label: 'Deposit',
                  onPressed: viewModel.canInitiateDeposit
                      ? () => _startDeposit(context)
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: XfxButton(
                  label: 'Withdraw',
                  variant: XfxButtonVariant.secondary,
                  onPressed: onWithdrawTap != null
                      ? () => onWithdrawTap!(currency)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          if (currency == AppCurrency.ngn) ...[
            XfxKeyValueRow(
              label: 'Available USD balance',
              subtitle: 'Separate USD wallet',
              value: AppFormatters.formatCurrency(
                summary?.availableUsd,
                currency: AppCurrency.usd,
              ),
              onTap: () => viewModel.selectCurrency(AppCurrency.usd),
            ),
            XfxKeyValueRow(
              label: 'Allocated capital',
              subtitle: 'Not available balance',
              value: AppFormatters.formatCurrency(
                summary?.allocatedCapitalNgn,
                currency: AppCurrency.ngn,
              ),
            ),
            XfxKeyValueRow(
              label: 'Pending deposits',
              value: AppFormatters.formatCurrency(
                summary?.pendingDepositsNgn,
                currency: AppCurrency.ngn,
              ),
              onTap: pendingDeposit != null
                  ? () => _openTransaction(context, pendingDeposit)
                  : null,
            ),
            XfxKeyValueRow(
              label: 'Pending withdrawals',
              value: AppFormatters.formatCurrency(
                summary?.pendingWithdrawalsNgn,
                currency: AppCurrency.ngn,
              ),
              showDivider: false,
            ),
          ] else ...[
            Text(
              'USD funds are maintained separately from NGN.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.sm),
            XfxKeyValueRow(
              label: 'Allocated USD capital',
              value: AppFormatters.formatCurrency(
                summary?.allocatedCapitalUsd,
                currency: AppCurrency.usd,
              ),
            ),
            XfxKeyValueRow(
              label: 'Pending USD deposits',
              value: AppFormatters.formatCurrency(
                summary?.pendingDepositsUsd,
                currency: AppCurrency.usd,
              ),
              onTap: pendingDeposit != null
                  ? () => _openTransaction(context, pendingDeposit)
                  : null,
            ),
            XfxKeyValueRow(
              label: 'Pending USD withdrawals',
              value: AppFormatters.formatCurrency(
                summary?.pendingWithdrawalsUsd,
                currency: AppCurrency.usd,
              ),
              showDivider: false,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  currency == AppCurrency.usd
                      ? 'Recent USD activity'
                      : 'Recent transactions',
                  style: typography.sectionTitle,
                ),
              ),
              XfxLinkAction(
                label: 'View all',
                onTap: () => _openHistory(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (viewModel.isLoadingTransactions && viewModel.transactions.isEmpty)
            const XfxStateView(
              kind: XfxStateKind.loading,
              compact: true,
            )
          else if (viewModel.transactionsError != null &&
              viewModel.transactions.isEmpty)
            XfxStateView.fromException(
              viewModel.transactionsError!,
              onRetry: viewModel.refresh,
              compact: true,
            )
          else if (recent.isEmpty)
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: XfxStateView(
                kind: XfxStateKind.empty,
                compact: true,
                title: 'No wallet transactions yet',
                message:
                    'Your NGN and USD wallets are ready. Fund a wallet to begin. Currencies are managed separately.',
                actionLabel:
                    viewModel.canInitiateDeposit ? 'Make a deposit' : null,
                onAction: viewModel.canInitiateDeposit
                    ? () => _startDeposit(context)
                    : null,
              ),
            )
          else
            ...List.generate(recent.length, (index) {
              final tx = recent[index];
              return WalletTransactionTile(
                transaction: tx,
                showDivider: index < recent.length - 1,
                onTap: () => _openTransaction(context, tx),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSummaryError(BuildContext context, AppException error) {
    return switch (error.kind) {
      AppErrorKind.network || AppErrorKind.timeout => XfxStateView(
          kind: XfxStateKind.networkError,
          title: 'You\'re offline',
          message:
              'We couldn\'t refresh your balances. Your funds are unchanged. Reconnect to view the latest provider-confirmed activity.',
          actionLabel: 'Retry',
          onAction: viewModel.refresh,
        ),
      AppErrorKind.permissionDenied => XfxStateView(
          kind: XfxStateKind.permissionDenied,
          title: 'Wallet action unavailable',
          message:
              'Your role or account status does not permit this action. Financial records remain available. Contact support for assistance.',
          actionLabel: 'View financial records',
          onAction: () => _openHistory(context),
          secondaryActionLabel: onContactSupport != null ? 'Contact support' : null,
          onSecondaryAction: onContactSupport,
        ),
      _ => XfxStateView(
          kind: XfxStateKind.serverError,
          title: 'Wallet temporarily unavailable',
          message:
              'Your request was not submitted. Try again in a moment; do not repeat an already pending payment.',
          actionLabel: 'Retry',
          onAction: viewModel.refresh,
        ),
    };
  }
}
