import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'bank_accounts_screens.dart';
import 'capital_withdrawal_screens.dart';
import 'profit_withdrawal_screens.dart';
import 'withdrawal_history_screens.dart';
import 'withdrawals_view_model.dart';

/// Withdrawals overview screen matching `Withdrawals.png` and handling
/// loading, empty, network error, server error, and access restricted states.
class WithdrawalsOverviewScreen extends StatelessWidget {
  const WithdrawalsOverviewScreen({
    super.key,
    this.onContactSupport,
    this.onForgotPin,
  });

  final VoidCallback? onContactSupport;
  final VoidCallback? onForgotPin;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(context, vm, colors, typography),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WithdrawalsViewModel vm,
    AppSemanticColors colors,
    AppTypographyExtension typography,
  ) {
    if (vm.isLoadingOverview &&
        vm.walletSummary == null &&
        vm.withdrawals.isEmpty) {
      return _LoadingWithdrawalsView(onRefresh: vm.retryOverview);
    }

    final error = vm.overviewError;
    if (error != null && vm.walletSummary == null && vm.withdrawals.isEmpty) {
      if (error.kind == AppErrorKind.permissionDenied) {
        return WithdrawalAccessRestrictedView(
          onContactSupport: onContactSupport,
        );
      }
      if (error.kind == AppErrorKind.network ||
          error.kind == AppErrorKind.timeout) {
        return WithdrawalNetworkErrorView(onRetry: vm.retryOverview);
      }
      return WithdrawalServerErrorView(
        onRetry: vm.retryOverview,
        onContactSupport: onContactSupport,
      );
    }

    final currency = vm.selectedCurrency;
    final eligibleProfit = vm.eligibleProfitForSelectedCurrency;
    final maturedTotal = vm.maturedCapitalTotalForSelectedCurrency;
    final pendingList = vm.pendingWithdrawalsForSelectedCurrency;
    final completedList = vm.completedWithdrawalsForSelectedCurrency;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () async => vm.retryOverview(),
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Withdrawals', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Manage eligible withdrawals and follow every request.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.md),
          XfxSegmentedTabs<AppCurrency>(
            items: AppCurrency.values,
            selected: currency,
            labelBuilder: (c) => c.code,
            onChanged: vm.setSelectedCurrency,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppFormatters.formatCurrency(
                    eligibleProfit,
                    currency: currency,
                  ),
                  style: typography.financialMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Eligible profit · ${currency.code}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxNavRow(
            title: 'Matured capital',
            subtitle: maturedTotal == null
                ? 'Unavailable'
                : '${AppFormatters.formatCurrency(maturedTotal, currency: currency)} available',
            onTap: () => _openCapitalFlow(context, vm),
          ),
          XfxNavRow(
            title: 'Pending requests',
            subtitle:
                '${AppFormatters.formatCurrency(vm.pendingWithdrawalsTotalForSelectedCurrency, currency: currency)} · ${pendingList.length} ${pendingList.length == 1 ? 'request' : 'requests'}',
            onTap: () => _openHistory(
              context,
              vm,
              initialStatus: WithdrawalStatus.underReview,
            ),
          ),
          XfxNavRow(
            title: 'Completed withdrawals',
            subtitle:
                '${AppFormatters.formatCurrency(vm.completedWithdrawalsTotalForSelectedCurrency, currency: currency)} · ${completedList.length} ${completedList.length == 1 ? 'payout' : 'payouts'}',
            onTap: () => _openHistory(
              context,
              vm,
              initialStatus: WithdrawalStatus.paid,
            ),
          ),
          XfxNavRow(
            title: 'Withdrawal history',
            subtitle: 'Track requests and payout status',
            onTap: () => _openHistory(context, vm),
          ),
          XfxNavRow(
            title: 'Payout bank accounts',
            subtitle:
                '${vm.bankAccountsFor(currency).length} verified ${currency.code} ${vm.bankAccountsFor(currency).length == 1 ? 'account' : 'accounts'}',
            showDivider: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChangeNotifierProvider.value(
                  value: vm,
                  child: const BankAccountsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          XfxButton(
            label: 'Request withdrawal',
            onPressed: () => _showWithdrawalTypeSheet(context, vm),
          ),
        ],
      ),
    );
  }

  Future<void> _showWithdrawalTypeSheet(
    BuildContext context,
    WithdrawalsViewModel vm,
  ) async {
    final currency = vm.selectedCurrency;
    final eligibleProfit = vm.eligibleProfitForSelectedCurrency;
    final maturedTotal = vm.maturedCapitalTotalForSelectedCurrency;

    await showXfxBottomSheet<void>(
      context: context,
      title: 'What would you like to withdraw?',
      subtitle:
          'Profit and matured capital have different eligibility rules.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          XfxNavRow(
            title: 'Withdraw Eligible Profit',
            subtitle:
                '${AppFormatters.formatCurrency(eligibleProfit, currency: currency)} · Available during Saturday window',
            onTap: () {
              Navigator.of(context).pop();
              _openProfitFlow(context, vm);
            },
          ),
          XfxNavRow(
            title: 'Withdraw Matured Capital',
            subtitle:
                '${AppFormatters.formatCurrency(maturedTotal, currency: currency)} · From matured investments',
            showDivider: false,
            onTap: () {
              Navigator.of(context).pop();
              _openCapitalFlow(context, vm);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Withdraw Eligible Profit',
            onPressed: () {
              Navigator.of(context).pop();
              _openProfitFlow(context, vm);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Withdraw Matured Capital',
            variant: XfxButtonVariant.secondary,
            onPressed: () {
              Navigator.of(context).pop();
              _openCapitalFlow(context, vm);
            },
          ),
        ],
      ),
    );
  }

  void _openProfitFlow(BuildContext context, WithdrawalsViewModel vm) {
    vm.refreshWindowStatus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: ProfitEligibilityScreen(
            onOpenHistory: () => _openHistory(context, vm),
            onOpenCapital: () {
              Navigator.of(context).pop();
              _openCapitalFlow(context, vm);
            },
            onContactSupport: onContactSupport,
            onForgotPin: onForgotPin,
          ),
        ),
      ),
    );
  }

  void _openCapitalFlow(BuildContext context, WithdrawalsViewModel vm) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: CapitalSelectionScreen(
            onContactSupport: onContactSupport,
          ),
        ),
      ),
    );
  }

  void _openHistory(
    BuildContext context,
    WithdrawalsViewModel vm, {
    WithdrawalStatus? initialStatus,
  }) {
    if (initialStatus != null) {
      vm.updateHistoryFilter(
        WithdrawalHistoryFilter(
          status: initialStatus,
          currency: vm.selectedCurrency,
        ),
      );
    } else {
      vm.clearHistoryFilters();
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: WithdrawalHistoryScreen(
            onCheckEligibility: () => _showWithdrawalTypeSheet(context, vm),
            onContactSupport: onContactSupport,
          ),
        ),
      ),
    );
  }
}

class _LoadingWithdrawalsView extends StatelessWidget {
  const _LoadingWithdrawalsView({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Loading withdrawals', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Retrieving the latest request status.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Checking your records...', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Your account balances are unchanged.',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const XfxStateView(kind: XfxStateKind.loading, compact: true),
          const Spacer(),
          XfxButton(
            label: 'Refresh',
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

/// Reusable network error view matching `Withdrawal network error.png`.
class WithdrawalNetworkErrorView extends StatelessWidget {
  const WithdrawalNetworkErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Couldn't load withdrawals", style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Check your connection and try again.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your records are safe', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Do not resubmit an existing request. Refresh to confirm its current status.',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Try again',
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// Reusable server error view matching `Withdrawal server error.png`.
class WithdrawalServerErrorView extends StatelessWidget {
  const WithdrawalServerErrorView({
    super.key,
    required this.onRetry,
    this.onContactSupport,
  });

  final VoidCallback onRetry;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Requests temporarily unavailable',
            style: typography.pageTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'We could not load withdrawal records. Do not submit a duplicate request; reload your history to check its status.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Text(
              'Your wallet balance and eligible funds remain visible.',
              style: typography.bodyMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Reload history',
            onPressed: onRetry,
          ),
          if (onContactSupport != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Help and support',
              variant: XfxButtonVariant.secondary,
              onPressed: onContactSupport,
            ),
          ],
        ],
      ),
    );
  }
}

/// Reusable access restricted view matching `Withdrawal access restricted.png`.
class WithdrawalAccessRestrictedView extends StatelessWidget {
  const WithdrawalAccessRestrictedView({
    super.key,
    this.onContactSupport,
  });

  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('This action needs review', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'A security or verification requirement prevents this request. You can still view financial records. Contact support for help.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Text(
              'Your wallet balance and eligible funds remain visible.',
              style: typography.bodyMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Contact support',
            onPressed: onContactSupport ?? () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}
