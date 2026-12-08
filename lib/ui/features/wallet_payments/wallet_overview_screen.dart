import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'deposit_amount_screen.dart';
import 'deposit_details_screen.dart';
import 'deposit_sheets.dart';
import 'ngn_virtual_account_screen.dart';
import 'transaction_details_screen.dart';
import 'wallet_transaction_history_screen.dart';
import 'wallet_transaction_tile.dart';
import 'wallet_view_model.dart';

/// Main Wallet overview screen with separate NGN & USD currency toggles,
/// emerald hero balance card, elevated breakdown cards, and recent ledger
/// activity driven strictly by backend data.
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
    if (selected == AppCurrency.ngn) {
      final option = await showNgnDepositMethodSheet(
        context,
        hasVirtualAccount: viewModel.virtualAccount?.isActive ?? false,
      );
      if (option == null || !context.mounted) return;

      if (option == NgnDepositOption.virtualAccount) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => NgnVirtualAccountScreen(viewModel: viewModel),
          ),
        );
        return;
      }

      viewModel.setPaymentMethod('bank_transfer');
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => DepositAmountScreen(
            viewModel: viewModel,
            fixedPaymentMethod: 'bank_transfer',
          ),
        ),
      );
      return;
    }

    if (!viewModel.isCurrencyEnabled(AppCurrency.usd)) return;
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
    final colors = context.colors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final summary = viewModel.summary;

        if (viewModel.isLoadingSummary && summary == null) {
          return const XfxScaffold(
            appBar: XfxAppBar(
              title: 'Wallet',
              showBack: false,
            ),
            body: XfxStateView(
              kind: XfxStateKind.loading,
              title: 'Retrieving wallet balances',
              message:
                  'Loading confirmed balances and recent ledger entries. Do not submit duplicate payments.',
            ),
          );
        }

        if (viewModel.summaryError != null && summary == null) {
          return XfxScaffold(
            appBar: const XfxAppBar(
              title: 'Wallet',
              showBack: false,
            ),
            body: _buildSummaryError(context, viewModel.summaryError!),
          );
        }

        return XfxScaffold(
          backgroundColor: colors.surface,
          body: _buildLoadedBody(context, summary),
        );
      },
    );
  }

  Widget _buildLoadedBody(BuildContext context, WalletSummary? summary) {
    final currency = viewModel.selectedCurrency;
    final colors = context.colors;
    final typography = context.typography;
    final recent = viewModel.recentTransactionsForSelectedCurrency;
    final pendingDeposit = viewModel.latestPendingDeposit;

    final isUsd = currency == AppCurrency.usd;
    final otherCurrency = isUsd ? AppCurrency.ngn : AppCurrency.usd;
    final allocatedCapital = isUsd
        ? summary?.allocatedCapitalUsd
        : summary?.allocatedCapitalNgn;
    final pendingDeposits = isUsd
        ? summary?.pendingDepositsUsd
        : summary?.pendingDepositsNgn;
    final pendingWithdrawals = isUsd
        ? summary?.pendingWithdrawalsUsd
        : summary?.pendingWithdrawalsNgn;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: viewModel.refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _WalletHeroCard(
              selectedCurrency: currency,
              availableBalance: summary?.availableFor(currency),
              onCurrencyChanged: viewModel.selectCurrency,
              onDepositTap: viewModel.canInitiateDeposit
                  ? () => _startDeposit(context)
                  : null,
              onWithdrawTap: onWithdrawTap != null
                  ? () => onWithdrawTap!(currency)
                  : null,
              onHistoryTap: () => _openHistory(context),
            ),
            if (viewModel.platformConfig != null &&
                !viewModel.isPaymentProviderConfigured) ...[
              const SizedBox(height: AppSpacing.md),
              const XfxBanner(
                variant: XfxBannerVariant.warning,
                icon: Icons.info_outline_rounded,
                message: 'Payment service is not configured yet',
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _SecondaryWalletCard(
              label: isUsd
                  ? 'Available NGN balance'
                  : 'Available USD balance',
              subtitle: isUsd
                  ? 'USD funds are maintained separately from NGN.'
                  : 'Separate USD wallet',
              value: AppFormatters.formatCurrency(
                isUsd ? summary?.availableNgn : summary?.availableUsd,
                currency: otherCurrency,
              ),
              onTap: () => viewModel.selectCurrency(otherCurrency),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _WalletBreakdownStatCard(
                    icon: Icons.savings_outlined,
                    iconBackground: colors.accentTintSurface,
                    iconColor: colors.primary,
                    label: isUsd
                        ? 'Allocated USD capital'
                        : 'Allocated capital',
                    value: AppFormatters.formatCurrency(
                      allocatedCapital,
                      currency: currency,
                    ),
                    subtitle: 'Not available balance',
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _WalletBreakdownStatCard(
                    icon: Icons.arrow_downward_rounded,
                    iconBackground: colors.infoSurface,
                    iconColor: colors.primary,
                    label: isUsd
                        ? 'Pending USD deposits'
                        : 'Pending deposits',
                    value: AppFormatters.formatCurrency(
                      pendingDeposits,
                      currency: currency,
                    ),
                    subtitle: pendingDeposit != null
                        ? 'Tap to view status'
                        : 'Awaiting confirmation',
                    onTap: pendingDeposit != null
                        ? () => _openTransaction(context, pendingDeposit)
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _PendingWithdrawalsCard(
              label: isUsd
                  ? 'Pending USD withdrawals'
                  : 'Pending withdrawals',
              value: AppFormatters.formatCurrency(
                pendingWithdrawals,
                currency: currency,
              ),
              onTap: onWithdrawTap != null
                  ? () => onWithdrawTap!(currency)
                  : null,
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
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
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
                              isUsd
                                  ? 'Recent USD activity'
                                  : 'Recent transactions',
                              style: typography.cardTitle,
                            ),
                            Text(
                              '${currency.code} wallet ledger',
                              style: typography.caption,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      XfxLinkAction(
                        label: 'View all',
                        onTap: () => _openHistory(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (viewModel.isLoadingTransactions &&
                      viewModel.transactions.isEmpty)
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
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      child: XfxStateView(
                        kind: XfxStateKind.empty,
                        compact: true,
                        title: 'No wallet transactions yet',
                        message:
                            'Your NGN and USD wallets are ready. Fund a wallet to begin. Currencies are managed separately.',
                        actionLabel: viewModel.canInitiateDeposit
                            ? 'Make a deposit'
                            : null,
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
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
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
          secondaryActionLabel:
              onContactSupport != null ? 'Contact support' : null,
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

class _WalletHeroCard extends StatelessWidget {
  const _WalletHeroCard({
    required this.selectedCurrency,
    required this.availableBalance,
    required this.onCurrencyChanged,
    this.onDepositTap,
    this.onWithdrawTap,
    this.onHistoryTap,
  });

  final AppCurrency selectedCurrency;
  final double? availableBalance;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final VoidCallback? onDepositTap;
  final VoidCallback? onWithdrawTap;
  final VoidCallback? onHistoryTap;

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
                    crossAxisAlignment: CrossAxisAlignment.center,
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
                                Icons.account_balance_wallet_outlined,
                                size: AppSpacing.iconSm,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: Text(
                                'Wallet',
                                style: typography.appBarTitle.copyWith(
                                  color: colors.onPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _HeroCurrencyToggle(
                        selectedCurrency: selectedCurrency,
                        onCurrencyChanged: onCurrencyChanged,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Available ${selectedCurrency.code} balance',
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
                        availableBalance,
                        currency: selectedCurrency,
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
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Text(
                      'Available for investment or eligible withdrawal',
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Deposit',
                          icon: Icons.arrow_downward_rounded,
                          emphasized: true,
                          onTap: onDepositTap,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Withdraw',
                          icon: Icons.arrow_upward_rounded,
                          onTap: onWithdrawTap,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'History',
                          icon: Icons.receipt_long_rounded,
                          onTap: onHistoryTap,
                        ),
                      ),
                    ],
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

class _HeroCurrencyToggle extends StatelessWidget {
  const _HeroCurrencyToggle({
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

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
        children: AppCurrency.values.map((currency) {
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

class _HeroActionPill extends StatelessWidget {
  const _HeroActionPill({
    required this.label,
    required this.icon,
    this.emphasized = false,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool emphasized;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final isEnabled = onTap != null;
    final bg = isEnabled
        ? (emphasized ? colors.heroAccent : colors.heroSurface)
        : colors.heroSurface;
    final fg = isEnabled
        ? (emphasized ? colors.onHeroAccent : colors.onPrimary)
        : colors.heroTextMuted;

    return Material(
      color: colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Container(
          height: AppSpacing.heroButtonHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: (emphasized && isEnabled)
                ? null
                : Border.all(
                    color: colors.heroBorder,
                    width: AppSpacing.borderHairline,
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: AppSpacing.iconXs, color: fg),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: typography.buttonCompact.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryWalletCard extends StatelessWidget {
  const _SecondaryWalletCard({
    required this.label,
    required this.subtitle,
    required this.value,
    this.onTap,
  });

  final String label;
  final String subtitle;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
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
            child: Icon(
              Icons.currency_exchange_rounded,
              size: AppSpacing.iconSm,
              color: colors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  style: typography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(value, style: typography.financialRow),
          const SizedBox(width: AppSpacing.sm),
          _CardArrowChip(onTap: onTap),
        ],
      ),
    );
  }
}

class _WalletBreakdownStatCard extends StatelessWidget {
  const _WalletBreakdownStatCard({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: iconBackground,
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
              style: typography.financialRow,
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

class _PendingWithdrawalsCard extends StatelessWidget {
  const _PendingWithdrawalsCard({
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.schedule_rounded,
              size: AppSpacing.iconSm,
              color: colors.warning,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(value, style: typography.financialRow),
              ],
            ),
          ),
          if (onTap != null) _CardArrowChip(onTap: onTap),
        ],
      ),
    );
  }
}

class _CardArrowChip extends StatelessWidget {
  const _CardArrowChip({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: Container(
        width: AppSpacing.avatarSm,
        height: AppSpacing.avatarSm,
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: colors.border,
            width: AppSpacing.borderHairline,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.north_east_rounded,
          size: AppSpacing.iconXs,
          color: colors.textPrimary,
        ),
      ),
    );
  }
}
