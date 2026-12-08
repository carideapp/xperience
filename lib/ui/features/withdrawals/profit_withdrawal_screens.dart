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
    final colors = context.colors;
    final typography = context.typography;
    final currency = vm.selectedCurrency;
    final eligibleProfit = vm.eligibleProfitForSelectedCurrency;
    final window = vm.windowStatus;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(
        context,
        vm,
        colors,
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
    AppSemanticColors colors,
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
          _ProfitHeroCard(
            icon: Icons.schedule_rounded,
            title: 'Next withdrawal window',
            subtitle: 'Eligible profit · ${currency.code}',
            amountText: AppFormatters.formatCurrency(
              eligibleProfit,
              currency: currency,
            ),
            badgeLabel: 'Window closed',
            badgeEmphasized: false,
            footnote:
                'Profit requests are available during the Saturday window.',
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
                        color: colors.warningSurface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.event_available_outlined,
                        size: AppSpacing.iconSm,
                        color: colors.warning,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Window closed', style: typography.cardTitle),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Next window: ${WithdrawalFormatters.nextWindowSummary(window)}',
                            style: typography.bodyMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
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
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Your balance is unaffected. Matured capital withdrawal remains available when eligible.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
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
        _ProfitHeroCard(
          icon: Icons.trending_up_rounded,
          title: 'Profit withdrawal',
          subtitle: 'Eligible profit · ${currency.code}',
          amountText: AppFormatters.formatCurrency(
            eligibleProfit,
            currency: currency,
          ),
          badgeLabel: 'Saturday window open',
          badgeEmphasized: true,
          footnote: 'Saturday withdrawal window is open.',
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
                      color: colors.successSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.verified_outlined,
                      size: AppSpacing.iconSm,
                      color: colors.success,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Window verification',
                      style: typography.cardTitle,
                    ),
                  ),
                ],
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
            ],
          ),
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
        const SizedBox(height: AppSpacing.xl),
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
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            _ProfitHeroCard(
              icon: Icons.payments_outlined,
              title: _validationBanner != null
                  ? 'Check the amount'
                  : 'Profit amount',
              subtitle: 'Available eligible profit · ${currency.code}',
              amountText: AppFormatters.formatCurrency(
                available,
                currency: currency,
              ),
              badgeLabel: currency.code,
              badgeEmphasized: true,
              footnote: _validationBanner ??
                  'Enter an amount within your available eligible profit.',
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How much would you like to withdraw?',
                    style: typography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxTextField(
                    label: 'Withdrawal amount (${currency.code})',
                    controller: _amountController,
                    prefixText: '${currency.symbol} ',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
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
                  _ProfitActionRow(
                    icon: Icons.bolt_rounded,
                    iconBackground: colors.accentTintSurface,
                    iconColor: colors.primary,
                    title: 'Use available amount',
                    subtitle: AppFormatters.formatCurrency(
                      available,
                      currency: currency,
                    ),
                    onTap: () {
                      _amountController.text = available.toStringAsFixed(2);
                      setState(() => _validationBanner = null);
                    },
                  ),
                ],
              ),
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
    final colors = context.colors;
    final typography = context.typography;
    final currency = vm.selectedCurrency;
    final selectedBank = vm.profitDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      backgroundColor: colors.surface,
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
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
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
                    child: Icon(
                      Icons.account_balance_outlined,
                      size: AppSpacing.iconSm,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Selected payout account',
                                style: typography.cardTitle,
                              ),
                            ),
                            if (selectedBank.isVerified)
                              const XfxStatusBadge(
                                label: 'Verified',
                                tone: XfxBadgeTone.success,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${selectedBank.bankName} · ${selectedBank.maskedNumber}',
                          style: typography.body,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          '${selectedBank.accountName} · ${selectedBank.currency.code}',
                          style: typography.bodyMuted,
                        ),
                      ],
                    ),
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
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                _ProfitActionRow(
                  icon: Icons.swap_horiz_rounded,
                  iconBackground: colors.accentTintSurface,
                  iconColor: colors.primary,
                  title: 'Change account',
                  subtitle: 'Choose another verified account',
                  onTap: () async {
                    final chosen =
                        await Navigator.of(context).push<BankAccount>(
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
                Divider(
                  height: AppSpacing.lg,
                  thickness: AppSpacing.borderHairline,
                  color: colors.border,
                ),
                _ProfitActionRow(
                  icon: Icons.add_business_outlined,
                  iconBackground: colors.infoSurface,
                  iconColor: colors.primary,
                  title: 'Add bank account',
                  subtitle: 'Additional verification required',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: AddBankAccountScreen(initialCurrency: currency),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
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
    final colors = context.colors;
    final typography = context.typography;
    final currency = vm.selectedCurrency;
    final amount = vm.profitDraftAmount ?? 0;
    final bank = vm.profitDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _ProfitHeroCard(
            icon: Icons.fact_check_outlined,
            title: 'Review profit withdrawal',
            subtitle: 'Eligible profit withdrawal · ${currency.code}',
            amountText: AppFormatters.formatCurrency(amount, currency: currency),
            badgeLabel: 'Ready for PIN',
            badgeEmphasized: true,
            footnote: 'Check the details before authenticating.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Withdrawal summary', style: typography.cardTitle),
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
                  value:
                      AppFormatters.formatCurrency(amount, currency: currency),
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
              ],
            ),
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
    final colors = context.colors;
    final typography = context.typography;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.md),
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
                    Icons.account_balance_outlined,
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
                        'Pay to ${widget.bank.bankName}',
                        style: typography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${widget.bank.maskedNumber} · ${widget.bank.accountName}',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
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
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _ProfitHeroCard(
            icon: Icons.check_circle_outline_rounded,
            title: 'Request submitted',
            subtitle: WithdrawalFormatters.typeLabel(record.type),
            amountText: AppFormatters.formatCurrency(
              record.amount,
              currency: record.currency,
            ),
            badgeLabel: WithdrawalFormatters.statusLabel(record.status),
            badgeEmphasized: true,
            footnote: 'Your withdrawal is awaiting review.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Request details', style: typography.cardTitle),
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
              ],
            ),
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

class _ProfitHeroCard extends StatelessWidget {
  const _ProfitHeroCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.badgeLabel,
    required this.badgeEmphasized,
    required this.footnote,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String amountText;
  final String badgeLabel;
  final bool badgeEmphasized;
  final String footnote;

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
                          icon,
                          size: AppSpacing.iconSm,
                          color: colors.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          title,
                          style: typography.cardTitle.copyWith(
                            color: colors.onPrimary,
                          ),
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
                          color: badgeEmphasized
                              ? colors.heroAccent
                              : colors.heroSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: badgeEmphasized
                              ? null
                              : Border.all(
                                  color: colors.heroBorder,
                                  width: AppSpacing.borderHairline,
                                ),
                        ),
                        child: Text(
                          badgeLabel,
                          style: typography.captionStrong.copyWith(
                            color: badgeEmphasized
                                ? colors.onHeroAccent
                                : colors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    subtitle,
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amountText,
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
                      footnote,
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 2,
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

class _ProfitActionRow extends StatelessWidget {
  const _ProfitActionRow({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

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
                color: iconBackground,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: AppSpacing.iconSm, color: iconColor),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle,
                    style: typography.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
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
          ],
        ),
      ),
    );
  }
}
