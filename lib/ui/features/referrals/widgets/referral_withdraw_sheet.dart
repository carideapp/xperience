import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/models.dart';
import '../referral_view_model.dart';

Future<WithdrawalRecord?> showReferralWithdrawSheet({
  required BuildContext context,
  required ReferralViewModel viewModel,
  required WithdrawalType type,
  required AppCurrency currency,
  required double availableBalance,
  VoidCallback? onManageBankAccounts,
}) {
  viewModel.clearWithdrawalError();
  final title = type == WithdrawalType.directReferral
      ? 'Withdraw direct referral'
      : 'Withdraw profit share';
  final subtitle =
      'Available: ${AppFormatters.formatCurrency(availableBalance, currency: currency)} (${currency.code})';

  return showXfxBottomSheet<WithdrawalRecord>(
    context: context,
    title: title,
    subtitle: subtitle,
    child: _ReferralWithdrawSheetContent(
      viewModel: viewModel,
      type: type,
      currency: currency,
      availableBalance: availableBalance,
      onManageBankAccounts: onManageBankAccounts,
    ),
  );
}

class _ReferralWithdrawSheetContent extends StatefulWidget {
  const _ReferralWithdrawSheetContent({
    required this.viewModel,
    required this.type,
    required this.currency,
    required this.availableBalance,
    this.onManageBankAccounts,
  });

  final ReferralViewModel viewModel;
  final WithdrawalType type;
  final AppCurrency currency;
  final double availableBalance;
  final VoidCallback? onManageBankAccounts;

  @override
  State<_ReferralWithdrawSheetContent> createState() =>
      _ReferralWithdrawSheetContentState();
}

class _ReferralWithdrawSheetContentState
    extends State<_ReferralWithdrawSheetContent> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  String? _selectedBankId;

  @override
  void initState() {
    super.initState();
    final banks = widget.viewModel.verifiedBankAccountsFor(widget.currency);
    if (banks.isNotEmpty) {
      final defaultBank = banks.firstWhere(
        (b) => b.isDefault,
        orElse: () => banks.first,
      );
      _selectedBankId = defaultBank.id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(BankAccount? selectedBank) async {
    widget.viewModel.clearWithdrawalError();
    if (selectedBank == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final cleaned = _amountCtrl.text.replaceAll(',', '').trim();
    final amount = double.tryParse(cleaned);
    if (amount == null || amount <= 0) return;

    final record = await widget.viewModel.submitReferralWithdrawal(
      type: widget.type,
      currency: widget.currency,
      amount: amount,
      bankAccountId: selectedBank.id,
      transactionPin: _pinCtrl.text.trim(),
    );

    if (record != null && mounted) {
      Navigator.of(context).pop(record);
    }
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final banks = vm.verifiedBankAccountsFor(widget.currency);
        BankAccount? selectedBank;
        if (banks.isNotEmpty) {
          selectedBank = banks.firstWhere(
            (b) => b.id == _selectedBankId,
            orElse: () => banks.first,
          );
          _selectedBankId = selectedBank.id;
        }

        return Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (banks.isEmpty) ...[
                XfxBanner(
                  title: 'No verified ${widget.currency.code} bank account',
                  message:
                      'Add a verified ${widget.currency.code} payout bank account before requesting a withdrawal.',
                  variant: XfxBannerVariant.warning,
                  action: widget.onManageBankAccounts != null
                      ? XfxButton(
                          label: 'Manage bank accounts',
                          variant: XfxButtonVariant.secondary,
                          compact: true,
                          onPressed: () {
                            Navigator.of(context).pop();
                            widget.onManageBankAccounts?.call();
                          },
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.lg),
              ] else ...[
                Text('Payout account', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                ...banks.map((bank) {
                  final isSelected = bank.id == selectedBank?.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: XfxCard(
                      onTap: vm.isSubmittingWithdrawal
                          ? null
                          : () => setState(() => _selectedBankId = bank.id),
                      backgroundColor:
                          isSelected ? colors.infoSurface : colors.surface,
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            size: AppSpacing.iconSm,
                            color: isSelected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${bank.bankName} · ${bank.maskedNumber}',
                                  style: typography.cardTitle,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  bank.accountName,
                                  style: typography.caption,
                                ),
                              ],
                            ),
                          ),
                          if (bank.isDefault)
                            const XfxStatusBadge(
                              label: 'Default',
                              tone: XfxBadgeTone.primary,
                            ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: AppSpacing.md),
              ],
              XfxTextField(
                label: 'Amount (${widget.currency.code})',
                hint: 'Enter amount',
                controller: _amountCtrl,
                prefixText: '${widget.currency.symbol} ',
                enabled: banks.isNotEmpty && !vm.isSubmittingWithdrawal,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => AppValidators.amount(
                  v,
                  max: widget.availableBalance,
                  currencySymbol: widget.currency.symbol,
                ),
              ),
              if (banks.isNotEmpty && widget.availableBalance > 0) ...[
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: Alignment.centerRight,
                  child: XfxLinkAction(
                    label:
                        'Use available (${AppFormatters.formatCurrency(widget.availableBalance, currency: widget.currency)})',
                    onTap: vm.isSubmittingWithdrawal
                        ? null
                        : () {
                            _amountCtrl.text =
                                widget.availableBalance.toStringAsFixed(2);
                          },
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              XfxPinInput(
                controller: _pinCtrl,
                length: 4,
                obscureText: true,
                label: '4-digit transaction PIN',
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.length != 4) {
                    return 'Enter your 4-digit transaction PIN.';
                  }
                  return null;
                },
              ),
              if (vm.withdrawalError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  message: vm.withdrawalError!.message,
                  variant: XfxBannerVariant.error,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Submit withdrawal',
                isLoading: vm.isSubmittingWithdrawal,
                onPressed: selectedBank == null
                    ? null
                    : () => _submit(selectedBank),
              ),
            ],
          ),
        );
      },
    );
  }
}
