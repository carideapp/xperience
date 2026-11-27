import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'bank_accounts_screens.dart';
import 'withdrawal_formatters.dart';
import 'withdrawal_history_screens.dart';
import 'withdrawals_overview_screen.dart';
import 'withdrawals_view_model.dart';

/// Profit eligibility & server-side Saturday window check screen
/// matching `Profit eligibility.png` and `Window closed.png`.
class ProfitEligibilityScreen extends StatelessWidget {
  const ProfitEligibilityScreen({
    super.key,
    required this.onOpenHistory,
    required this.onOpenCapital,
    this.onContactSupport,
    this.onForgotPin,
  });

  final VoidCallback onOpenHistory;
  final VoidCallback onOpenCapital;
  final VoidCallback? onContactSupport;
  final VoidCallback? onForgotPin;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final currency = vm.selectedCurrency;
    final eligibleProfit = vm.eligibleProfitForSelectedCurrency;
    final window = vm.windowStatus;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(
        context,
        vm,
        typography,
        currency,
        eligibleProfit,
        window,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WithdrawalsViewModel vm,
    AppTypographyExtension typography,
    AppCurrency currency,
    double? eligibleProfit,
    WithdrawalWindowStatus? window,
  ) {
    if (vm.isLoadingWindow && window == null) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        message: 'Checking server withdrawal window...',
      );
    }

    if (vm.windowError != null && window == null) {
      if (vm.windowError!.kind == AppErrorKind.network ||
          vm.windowError!.kind == AppErrorKind.timeout) {
        return WithdrawalNetworkErrorView(onRetry: vm.refreshWindowStatus);
      }
      if (vm.windowError!.kind == AppErrorKind.permissionDenied) {
        return WithdrawalAccessRestrictedView(
          onContactSupport: onContactSupport,
        );
      }
      return XfxStateView.fromException(
        vm.windowError!,
        onRetry: vm.refreshWindowStatus,
      );
    }

    if (window == null || !window.isConfigured) {
      return XfxStateView(
        kind: XfxStateKind.unavailable,
        title: 'Withdrawal window not configured',
        message:
            'The profit withdrawal schedule is not configured yet. Matured capital withdrawals remain available when eligible.',
        actionLabel: 'Withdraw matured capital',
        onAction: onOpenCapital,
        secondaryActionLabel: 'Refresh',
        onSecondaryAction: vm.refreshWindowStatus,
      );
    }

    if (!window.isOpen) {
      return ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Next withdrawal window', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Profit requests are available during the Saturday window.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Window closed', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Next window: ${WithdrawalFormatters.nextWindowSummary(window)}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Eligible profit',
            value: AppFormatters.formatCurrency(
              eligibleProfit,
              currency: currency,
            ),
            subtitle: currency.code,
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Your balance is unaffected. Matured capital withdrawal remains available when eligible.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xxl),
          XfxButton(
            label: 'View withdrawal history',
            onPressed: onOpenHistory,
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Withdraw matured capital',
            variant: XfxButtonVariant.secondary,
            onPressed: onOpenCapital,
          ),
        ],
      );
    }

    final hasEligibleProfit = (eligibleProfit ?? 0) > 0;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        Text('Profit withdrawal', style: typography.pageTitle),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Saturday withdrawal window is open.',
          style: typography.bodyMuted,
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
        XfxKeyValueRow(
          label: 'Current window',
          value: WithdrawalFormatters.windowHoursSummary(window),
        ),
        const XfxKeyValueRow(
          label: 'Eligibility checked',
          value: 'Confirmed by platform server',
          showDivider: false,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Eligibility and window times are confirmed by the platform, not your device clock.',
          style: typography.bodyMuted,
        ),
        if (!hasEligibleProfit) ...[
          const SizedBox(height: AppSpacing.md),
          const XfxBanner(
            message:
                'You currently have no eligible profit available to withdraw.',
            variant: XfxBannerVariant.neutral,
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        XfxButton(
          label: 'Continue',
          onPressed: hasEligibleProfit
              ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: ProfitAmountScreen(
                          onForgotPin: onForgotPin,
                        ),
                      ),
                    ),
                  );
                }
              : null,
        ),
      ],
    );
  }
}

/// Profit amount entry screen matching `Profit amount.png` and `Withdrawal validation.png`.
class ProfitAmountScreen extends StatefulWidget {
  const ProfitAmountScreen({super.key, this.onForgotPin});

  final VoidCallback? onForgotPin;

  @override
  State<ProfitAmountScreen> createState() => _ProfitAmountScreenState();
}

class _ProfitAmountScreenState extends State<ProfitAmountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String? _validationBanner;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final currency = vm.selectedCurrency;
    final available = vm.eligibleProfitForSelectedCurrency ?? 0;
    final minAmount = currency == AppCurrency.ngn
        ? vm.windowStatus?.minWithdrawalNgn
        : vm.windowStatus?.minWithdrawalUsd;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text(
              _validationBanner != null
                  ? 'Check the amount'
                  : 'How much would you like to withdraw?',
              style: typography.pageTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _validationBanner ??
                  'Enter an amount within your available eligible profit.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Available eligible profit', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${AppFormatters.formatCurrency(available, currency: currency)} · ${currency.code}',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxTextField(
              label: 'Withdrawal amount (${currency.code})',
              controller: _amountController,
              prefixText: '${currency.symbol} ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => AppValidators.amount(
                v,
                min: minAmount,
                max: available,
                currencySymbol: currency.symbol,
              ),
              onChanged: (_) {
                if (_validationBanner != null) {
                  setState(() => _validationBanner = null);
                }
              },
            ),
            if (_validationBanner != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Enter ${AppFormatters.formatCurrency(available, currency: currency)} or less.',
                style: typography.bodyMuted.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            XfxNavRow(
              title: 'Use available amount',
              subtitle: AppFormatters.formatCurrency(
                available,
                currency: currency,
              ),
              showDivider: false,
              onTap: () {
                _amountController.text = available.toStringAsFixed(2);
                setState(() => _validationBanner = null);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Final limits and eligibility are checked before confirmation.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: _validationBanner != null ? 'Update amount' : 'Continue',
              onPressed: () {
                final cleaned =
                    _amountController.text.replaceAll(',', '').trim();
                final parsed = double.tryParse(cleaned);
                if (parsed != null && parsed > available) {
                  setState(() {
                    _validationBanner =
                        'The amount exceeds your eligible profit.';
                  });
                }
                if (!(_formKey.currentState?.validate() ?? false)) return;
                if (parsed == null) return;

                vm.setProfitDraftAmount(parsed);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: vm,
                      child: ProfitDestinationScreen(
                        onForgotPin: widget.onForgotPin,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Profit destination bank selection screen matching `Profit destination.png`.
class ProfitDestinationScreen extends StatelessWidget {
  const ProfitDestinationScreen({super.key, this.onForgotPin});

  final VoidCallback? onForgotPin;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final currency = vm.selectedCurrency;
    final selectedBank = vm.profitDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Choose a payout account', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Withdrawals are paid to a verified account in your name.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (selectedBank != null)
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Selected payout account', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${selectedBank.bankName} · ${selectedBank.maskedNumber}',
                    style: typography.bodyMuted,
                  ),
                  Text(
                    '${selectedBank.accountName} · ${selectedBank.currency.code}',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            )
          else
            const XfxBanner(
              title: 'No payout account found',
              message:
                  'Add a verified bank account in this currency before requesting a withdrawal.',
              variant: XfxBannerVariant.warning,
            ),
          const SizedBox(height: AppSpacing.md),
          XfxNavRow(
            title: 'Change account',
            subtitle: 'Choose another verified account',
            onTap: () async {
              final chosen = await Navigator.of(context).push<BankAccount>(
                MaterialPageRoute<BankAccount>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: BankAccountsScreen(
                      selectionMode: true,
                      filterCurrency: currency,
                    ),
                  ),
                ),
              );
              if (chosen != null) {
                vm.setProfitDraftBank(chosen);
              }
            },
          ),
          XfxNavRow(
            title: 'Add bank account',
            subtitle: 'Additional verification required',
            showDivider: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChangeNotifierProvider.value(
                  value: vm,
                  child: AddBankAccountScreen(initialCurrency: currency),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          XfxButton(
            label: 'Review withdrawal',
            onPressed: selectedBank == null
                ? null
                : () {
                    vm.setProfitDraftBank(selectedBank);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: ProfitReviewScreen(onForgotPin: onForgotPin),
                        ),
                      ),
                    );
                  },
          ),
        ],
      ),
    );
  }
}

/// Profit review screen matching `Profit review.png`.
class ProfitReviewScreen extends StatelessWidget {
  const ProfitReviewScreen({super.key, this.onForgotPin});

  final VoidCallback? onForgotPin;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final currency = vm.selectedCurrency;
    final amount = vm.profitDraftAmount ?? 0;
    final bank = vm.profitDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Review profit withdrawal', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Check the details before authenticating.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppFormatters.formatCurrency(amount, currency: currency),
                  style: typography.financialMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Eligible profit withdrawal · ${currency.code}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Destination',
            value: bank != null
                ? '${bank.bankName} · ${bank.maskedNumber}'
                : 'Not selected',
          ),
          XfxKeyValueRow(
            label: 'Account name',
            value: bank?.accountName ?? 'Unavailable',
          ),
          XfxKeyValueRow(
            label: 'Amount requested',
            value: AppFormatters.formatCurrency(amount, currency: currency),
          ),
          const XfxKeyValueRow(
            label: 'Processing fee',
            value: 'Shown by provider before final submission',
          ),
          const XfxKeyValueRow(
            label: 'Source',
            value: 'Eligible reported profit',
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Requests are reviewed before payout. Approval does not mean funds have been paid.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Confirm and authenticate',
            onPressed: bank == null
                ? null
                : () => _openPinSheet(context, vm, bank, amount, currency),
          ),
        ],
      ),
    );
  }

  Future<void> _openPinSheet(
    BuildContext context,
    WithdrawalsViewModel vm,
    BankAccount bank,
    double amount,
    AppCurrency currency,
  ) async {
    vm.clearActionError();
    final submitted = await showXfxBottomSheet<WithdrawalRecord>(
      context: context,
      title: 'Enter transaction PIN',
      subtitle:
          'Authenticate this ${AppFormatters.formatCurrency(amount, currency: currency)} profit withdrawal.',
      child: ChangeNotifierProvider.value(
        value: vm,
        child: TransactionPinSheetContent(
          bank: bank,
          onForgotPin: onForgotPin,
        ),
      ),
    );
    if (!context.mounted || submitted == null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: WithdrawalConfirmationScreen(record: submitted),
        ),
      ),
    );
  }
}

/// Transaction PIN bottom sheet matching `Transaction PIN.png`.
class TransactionPinSheetContent extends StatefulWidget {
  const TransactionPinSheetContent({
    super.key,
    required this.bank,
    this.onForgotPin,
  });

  final BankAccount bank;
  final VoidCallback? onForgotPin;

  @override
  State<TransactionPinSheetContent> createState() =>
      _TransactionPinSheetContentState();
}

class _TransactionPinSheetContentState
    extends State<TransactionPinSheetContent> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pay to ${widget.bank.bankName}',
                  style: typography.cardTitle,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${widget.bank.maskedNumber} · ${widget.bank.accountName}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxPinInput(
            controller: _pinController,
            length: 6,
            obscureText: true,
            label: 'Transaction PIN',
            validator: (v) {
              if (v == null || v.trim().length < 4) {
                return 'Enter your transaction PIN.';
              }
              return null;
            },
          ),
          if (widget.onForgotPin != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxNavRow(
              title: 'Forgot transaction PIN?',
              subtitle: 'Recover securely with additional verification',
              showDivider: false,
              onTap: () {
                Navigator.of(context).pop();
                widget.onForgotPin?.call();
              },
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Never share your transaction PIN.',
            style: typography.bodyMuted,
          ),
          if (vm.actionError != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxBanner(
              message: vm.actionError!.message,
              variant: XfxBannerVariant.error,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Submit withdrawal',
            isLoading: vm.isSubmittingWithdrawal,
            onPressed: () async {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              final record = await vm.submitProfitWithdrawal(
                transactionPin: _pinController.text.trim(),
              );
              if (record != null && context.mounted) {
                Navigator.of(context).pop(record);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Withdrawal confirmation screen matching `Withdrawal confirmation.png`.
class WithdrawalConfirmationScreen extends StatelessWidget {
  const WithdrawalConfirmationScreen({super.key, required this.record});

  final WithdrawalRecord record;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Request submitted', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Your withdrawal is awaiting review.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppFormatters.formatCurrency(
                    record.amount,
                    currency: record.currency,
                  ),
                  style: typography.financialMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${WithdrawalFormatters.typeLabel(record.type)} · ${WithdrawalFormatters.statusLabel(record.status)}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Reference',
            value: record.reference,
          ),
          XfxKeyValueRow(
            label: 'Destination',
            value: record.destinationSummary,
          ),
          XfxKeyValueRow(
            label: 'Submitted',
            value: AppFormatters.formatDateTime(record.requestedAt),
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'This is a request confirmation, not a payout receipt.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'View withdrawal status',
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: WithdrawalStatusScreen(record: record),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
