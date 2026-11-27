import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'deposit_review_screen.dart';
import 'deposit_sheets.dart';
import 'wallet_view_model.dart';

/// Deposit amount entry screen with inline validation and payment method step.
class DepositAmountScreen extends StatefulWidget {
  const DepositAmountScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  @override
  State<DepositAmountScreen> createState() => _DepositAmountScreenState();
}

class _DepositAmountScreenState extends State<DepositAmountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.viewModel.depositAmount;
    if (existing != null && existing > 0) {
      _amountController.text = existing.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    setState(() => _hasSubmitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final cleaned = _amountController.text.replaceAll(',', '').trim();
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) return;

    widget.viewModel.setDepositAmount(parsed);

    final method = await showDepositPaymentMethodSheet(
      context: context,
      viewModel: widget.viewModel,
    );
    if (method == null || !mounted) return;

    widget.viewModel.setPaymentMethod(method);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DepositReviewScreen(viewModel: widget.viewModel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final typography = context.typography;
        final currency = vm.depositCurrency;
        final currencyName =
            currency == AppCurrency.ngn ? 'Nigerian naira' : 'US dollar';
        final available = vm.summary?.availableFor(currency);

        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Deposit amount'),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              autovalidateMode: _hasSubmitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fund your ${currency.code} wallet',
                    style: typography.sectionTitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (!vm.isPaymentProviderConfigured) ...[
                    const XfxBanner(
                      variant: XfxBannerVariant.warning,
                      icon: Icons.info_outline_rounded,
                      message: 'Payment service is not configured yet',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  XfxTextField(
                    label: 'Currency',
                    readOnly: true,
                    controller: TextEditingController(
                      text: '${currency.code} · $currencyName',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxTextField(
                    label: 'Amount · ${currency.code}',
                    controller: _amountController,
                    hint: '0.00',
                    prefixText: '${currency.symbol} ',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    validator: (value) {
                      final base = AppValidators.amount(
                        value,
                        currencySymbol: currency.symbol,
                      );
                      if (base != null) {
                        return 'Enter an amount greater than zero and within your provider\'s deposit limits.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxBanner(
                    variant: XfxBannerVariant.neutral,
                    message: available == null
                        ? 'Deposit limits and provider fees will be confirmed before you pay.'
                        : 'Available balance ${AppFormatters.formatCurrency(available, currency: currency)}. Deposit limits and provider fees will be confirmed before you pay.',
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  XfxButton(
                    label: 'Continue',
                    onPressed: vm.canInitiateDeposit ? _onContinue : null,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
