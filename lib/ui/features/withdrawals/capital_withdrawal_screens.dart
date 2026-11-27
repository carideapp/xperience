import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'bank_accounts_screens.dart';
import 'withdrawal_formatters.dart';
import 'withdrawal_history_screens.dart';
import 'withdrawals_view_model.dart';

/// Matured capital selection screen matching `Capital selection.png`.
class CapitalSelectionScreen extends StatelessWidget {
  const CapitalSelectionScreen({super.key, this.onContactSupport});

  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final matured = vm.maturedInvestmentsForSelectedCurrency;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Withdraw matured capital', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Choose a matured investment to withdraw its eligible remaining capital.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: matured.isEmpty
                  ? const XfxStateView(
                      kind: XfxStateKind.empty,
                      title: 'No matured investments',
                      message:
                          'Matured investments with eligible remaining capital will appear here.',
                    )
                  : ListView.separated(
                      itemCount: matured.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final inv = matured[index];
                        return _MaturedInvestmentTile(
                          investment: inv,
                          onSelect: () {
                            vm.selectCapitalInvestment(inv);
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChangeNotifierProvider.value(
                                  value: vm,
                                  child: CapitalAmountScreen(
                                    onContactSupport: onContactSupport,
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MaturedInvestmentTile extends StatelessWidget {
  const _MaturedInvestmentTile({
    required this.investment,
    required this.onSelect,
  });

  final InvestmentRecord investment;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        XfxCard(
          onTap: onSelect,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${investment.packageName} · Matured',
                style: typography.cardTitle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${investment.reference}\nMatured ${AppFormatters.formatDate(investment.maturityDate)}',
                style: typography.bodyMuted,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        XfxKeyValueRow(
          label: 'Initial capital',
          value: AppFormatters.formatCurrency(
            investment.initialCapital,
            currency: investment.currency,
          ),
        ),
        XfxKeyValueRow(
          label: 'Eligible remaining capital',
          value: AppFormatters.formatCurrency(
            investment.eligibleCapitalRemaining,
            currency: investment.currency,
          ),
          showDivider: false,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Only matured, unsettled capital can be requested.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.md),
        XfxButton(
          label: 'Continue',
          onPressed: onSelect,
        ),
      ],
    );
  }
}

/// Capital amount entry screen matching `Capital amount.png`.
class CapitalAmountScreen extends StatefulWidget {
  const CapitalAmountScreen({super.key, this.onContactSupport});

  final VoidCallback? onContactSupport;

  @override
  State<CapitalAmountScreen> createState() => _CapitalAmountScreenState();
}

class _CapitalAmountScreenState extends State<CapitalAmountScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    final vm = context.read<WithdrawalsViewModel>();
    final initial = vm.capitalDraftInvestment?.eligibleCapitalRemaining;
    _amountController = TextEditingController(
      text: initial != null ? initial.toStringAsFixed(2) : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;

    if (inv == null) {
      return const XfxScaffold(
        appBar: XfxAppBar(showBrandTitle: true),
        body: XfxStateView(
          kind: XfxStateKind.empty,
          title: 'No investment selected',
          message: 'Go back and select a matured investment.',
        ),
      );
    }

    final parsed =
        double.tryParse(_amountController.text.replaceAll(',', '').trim()) ?? 0;
    final remaining = (inv.eligibleCapitalRemaining - parsed)
        .clamp(0.0, inv.eligibleCapitalRemaining);

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text('Capital withdrawal amount', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Withdraw from your matured investment.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Eligible matured capital', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${AppFormatters.formatCurrency(inv.eligibleCapitalRemaining, currency: inv.currency)} · ${inv.currency.code}',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxTextField(
              label: 'Withdrawal amount (${inv.currency.code})',
              controller: _amountController,
              prefixText: '${inv.currency.symbol} ',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => AppValidators.amount(
                v,
                max: inv.eligibleCapitalRemaining,
                currencySymbol: inv.currency.symbol,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            XfxKeyValueRow(
              label: 'Investment',
              value: inv.reference,
            ),
            XfxKeyValueRow(
              label: 'Remaining after request',
              value: AppFormatters.formatCurrency(
                remaining,
                currency: inv.currency,
              ),
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Choose destination',
              onPressed: () {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                final cleaned =
                    _amountController.text.replaceAll(',', '').trim();
                final amount = double.tryParse(cleaned);
                if (amount == null) return;
                vm.setCapitalDraftAmount(amount);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: vm,
                      child: const CapitalDestinationScreen(),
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

/// Capital destination screen matching `Capital destination.png`.
class CapitalDestinationScreen extends StatelessWidget {
  const CapitalDestinationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;
    final currency = inv?.currency ?? vm.selectedCurrency;
    final bank = vm.capitalDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Choose destination', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Use a verified account in your name.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (bank != null)
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${bank.bankName} · ${bank.maskedNumber}',
                    style: typography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    bank.isDefault
                        ? '${bank.accountName} · Default payout account'
                        : bank.accountName,
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            )
          else
            const XfxBanner(
              title: 'No payout account found',
              message:
                  'Add a verified bank account in this currency to continue.',
              variant: XfxBannerVariant.warning,
            ),
          const SizedBox(height: AppSpacing.md),
          XfxNavRow(
            title: 'Change payout account',
            subtitle: 'Choose another verified destination',
            showDivider: false,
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
                vm.setCapitalDraftBank(chosen);
              }
            },
          ),
          const SizedBox(height: AppSpacing.xxl),
          XfxButton(
            label: 'Review capital withdrawal',
            onPressed: bank == null
                ? null
                : () {
                    vm.setCapitalDraftBank(bank);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const CapitalReviewScreen(),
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

/// Capital review screen matching `Capital review.png`.
class CapitalReviewScreen extends StatelessWidget {
  const CapitalReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;
    final amount = vm.capitalDraftAmount ?? 0;
    final currency = inv?.currency ?? vm.selectedCurrency;
    final bank = vm.capitalDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Review capital withdrawal', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Confirm the source and destination.',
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
                  'Matured capital withdrawal · ${currency.code}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Investment',
            value: inv != null
                ? '${inv.reference} · ${inv.packageName}'
                : 'Unavailable',
          ),
          XfxKeyValueRow(
            label: 'Maturity date',
            value: AppFormatters.formatDate(inv?.maturityDate),
          ),
          XfxKeyValueRow(
            label: 'Eligible remaining capital',
            value: AppFormatters.formatCurrency(
              inv?.eligibleCapitalRemaining,
              currency: currency,
            ),
          ),
          XfxKeyValueRow(
            label: 'Destination',
            value: bank != null
                ? '${bank.bankName} · ${bank.maskedNumber}'
                : 'Not selected',
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Final fees, if any, are disclosed before submission. No estimated or guaranteed profits are included.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Authenticate withdrawal',
            onPressed: bank == null || inv == null
                ? null
                : () {
                    vm.clearActionError();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const CapitalAuthenticationScreen(),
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

/// Capital authentication screen matching `Capital authentication.png`.
class CapitalAuthenticationScreen extends StatefulWidget {
  const CapitalAuthenticationScreen({super.key});

  @override
  State<CapitalAuthenticationScreen> createState() =>
      _CapitalAuthenticationScreenState();
}

class _CapitalAuthenticationScreenState
    extends State<CapitalAuthenticationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _totpController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    _totpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;
    final currency = inv?.currency ?? vm.selectedCurrency;
    final amount = vm.capitalDraftAmount ?? 0;
    final bank = vm.capitalDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text('Verify capital withdrawal', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Additional verification protects your funds.',
              style: typography.bodyMuted,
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
            if (vm.isTotpEnabled) ...[
              const SizedBox(height: AppSpacing.lg),
              XfxPinInput(
                controller: _totpController,
                length: 6,
                label: 'Authenticator code',
                validator: AppValidators.otp,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (bank != null)
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Confirm destination', style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${bank.bankName} · ${bank.maskedNumber}',
                      style: typography.bodyMuted,
                    ),
                    Text(
                      '${bank.accountName} · ${AppFormatters.formatCurrency(amount, currency: currency)}',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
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
              label: 'Submit capital request',
              isLoading: vm.isSubmittingWithdrawal,
              onPressed: () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                final record = await vm.submitCapitalWithdrawal(
                  transactionPin: _pinController.text.trim(),
                );
                if (record != null && context.mounted) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: CapitalConfirmationScreen(
                          record: record,
                          investmentReference: inv?.reference,
                        ),
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Capital confirmation screen matching `Capital confirmation.png`.
class CapitalConfirmationScreen extends StatelessWidget {
  const CapitalConfirmationScreen({
    super.key,
    required this.record,
    this.investmentReference,
  });

  final WithdrawalRecord record;
  final String? investmentReference;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Capital request submitted', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Your matured capital withdrawal is awaiting review.',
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
                  'Matured capital · ${WithdrawalFormatters.statusLabel(record.status)}',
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
            label: 'Related investment',
            value: investmentReference ?? record.investmentId ?? 'Unavailable',
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Your subscription status does not block access to eligible funds.',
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
