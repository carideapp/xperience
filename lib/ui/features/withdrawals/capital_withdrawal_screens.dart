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
    final colors = context.colors;
    final currency = vm.selectedCurrency;
    final matured = vm.maturedInvestmentsForSelectedCurrency;
    final maturedTotal = vm.maturedCapitalTotalForSelectedCurrency;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CapitalHeroCard(
              icon: Icons.savings_outlined,
              title: 'Withdraw matured capital',
              subtitle: 'Eligible matured capital · ${currency.code}',
              amountText: maturedTotal == null
                  ? 'Unavailable'
                  : AppFormatters.formatCurrency(
                      maturedTotal,
                      currency: currency,
                    ),
              badgeLabel:
                  '${matured.length} ${matured.length == 1 ? 'position' : 'positions'}',
              footnote:
                  'Choose a matured investment to withdraw its eligible remaining capital.',
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: matured.isEmpty
                  ? XfxCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: const XfxStateView(
                        kind: XfxStateKind.empty,
                        compact: true,
                        title: 'No matured investments',
                        message:
                            'Matured investments with eligible remaining capital will appear here.',
                      ),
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
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onSelect,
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
                  Icons.savings_outlined,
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
                      '${investment.packageName} · Matured',
                      style: typography.cardTitle,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${investment.reference} · Matured ${AppFormatters.formatDate(investment.maturityDate)}',
                      style: typography.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const XfxStatusBadge(
                label: 'Matured',
                tone: XfxBadgeTone.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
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
            style: typography.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Continue',
            onPressed: onSelect,
          ),
        ],
      ),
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
    final colors = context.colors;
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;

    if (inv == null) {
      return XfxScaffold(
        backgroundColor: colors.surface,
        appBar: const XfxAppBar(showBrandTitle: true),
        body: const XfxStateView(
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
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            _CapitalHeroCard(
              icon: Icons.payments_outlined,
              title: 'Capital withdrawal amount',
              subtitle: 'Eligible matured capital · ${inv.currency.code}',
              amountText: AppFormatters.formatCurrency(
                inv.eligibleCapitalRemaining,
                currency: inv.currency,
              ),
              badgeLabel: inv.currency.code,
              footnote: 'Withdraw from your matured investment.',
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Amount to withdraw', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.md),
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
                ],
              ),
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
    final colors = context.colors;
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;
    final currency = inv?.currency ?? vm.selectedCurrency;
    final bank = vm.capitalDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      backgroundColor: colors.surface,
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
                                '${bank.bankName} · ${bank.maskedNumber}',
                                style: typography.cardTitle,
                              ),
                            ),
                            if (bank.isDefault)
                              const XfxStatusBadge(
                                label: 'Default',
                                tone: XfxBadgeTone.primary,
                              ),
                          ],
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
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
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
                    Icons.swap_horiz_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Change payout account', style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Choose another verified destination',
                        style: typography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _CapitalArrowChip(),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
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
    final colors = context.colors;
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;
    final amount = vm.capitalDraftAmount ?? 0;
    final currency = inv?.currency ?? vm.selectedCurrency;
    final bank = vm.capitalDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _CapitalHeroCard(
            icon: Icons.fact_check_outlined,
            title: 'Review capital withdrawal',
            subtitle: 'Matured capital withdrawal · ${currency.code}',
            amountText: AppFormatters.formatCurrency(amount, currency: currency),
            badgeLabel: 'Ready for PIN',
            footnote: 'Confirm the source and destination.',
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
              ],
            ),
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
    final colors = context.colors;
    final typography = context.typography;
    final inv = vm.capitalDraftInvestment;
    final currency = inv?.currency ?? vm.selectedCurrency;
    final amount = vm.capitalDraftAmount ?? 0;
    final bank = vm.capitalDraftBank ?? vm.defaultBankFor(currency);

    return XfxScaffold(
      backgroundColor: colors.surface,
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
                          Icons.lock_outline_rounded,
                          size: AppSpacing.iconSm,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Security verification',
                          style: typography.cardTitle,
                        ),
                      ),
                    ],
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
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (bank != null)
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
                        color: colors.infoSurface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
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
                            'Confirm destination',
                            style: typography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${bank.bankName} · ${bank.maskedNumber}',
                            style: typography.body,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            '${bank.accountName} · ${AppFormatters.formatCurrency(amount, currency: currency)}',
                            style: typography.bodyMuted,
                          ),
                        ],
                      ),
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
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _CapitalHeroCard(
            icon: Icons.check_circle_outline_rounded,
            title: 'Capital request submitted',
            subtitle: 'Matured capital · ${record.currency.code}',
            amountText: AppFormatters.formatCurrency(
              record.amount,
              currency: record.currency,
            ),
            badgeLabel: WithdrawalFormatters.statusLabel(record.status),
            footnote: 'Your matured capital withdrawal is awaiting review.',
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
                  label: 'Related investment',
                  value: investmentReference ??
                      record.investmentId ??
                      'Unavailable',
                  showDivider: false,
                ),
              ],
            ),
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

class _CapitalHeroCard extends StatelessWidget {
  const _CapitalHeroCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.badgeLabel,
    required this.footnote,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String amountText;
  final String badgeLabel;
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
                          color: colors.heroAccent,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Text(
                          badgeLabel,
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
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

class _CapitalArrowChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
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
    );
  }
}
