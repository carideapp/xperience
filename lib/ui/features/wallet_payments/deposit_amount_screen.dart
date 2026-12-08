import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'deposit_review_screen.dart';
import 'deposit_sheets.dart';
import 'wallet_view_model.dart';

/// Deposit amount entry screen with emerald wallet hero, elevated form card,
/// inline validation, and payment method step.
class DepositAmountScreen extends StatefulWidget {
  const DepositAmountScreen({
    super.key,
    required this.viewModel,
    this.fixedPaymentMethod,
  });

  final WalletViewModel viewModel;
  final String? fixedPaymentMethod;

  @override
  State<DepositAmountScreen> createState() => _DepositAmountScreenState();
}

class _DepositAmountScreenState extends State<DepositAmountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _currencyController = TextEditingController();
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.viewModel.depositAmount;
    if (existing != null && existing > 0) {
      _amountController.text = existing.toStringAsFixed(2);
    }
    _syncCurrencyText();
  }

  void _syncCurrencyText() {
    final currency = widget.viewModel.depositCurrency;
    final currencyName =
        currency == AppCurrency.ngn ? 'Nigerian naira' : 'US dollar';
    final text = '${currency.code} · $currencyName';
    if (_currencyController.text != text) {
      _currencyController.text = text;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    setState(() => _hasSubmitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final cleaned = _amountController.text.replaceAll(',', '').trim();
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) return;

    widget.viewModel.setDepositAmount(parsed);

    final fixedMethod = widget.fixedPaymentMethod;
    if (fixedMethod != null && fixedMethod.isNotEmpty) {
      widget.viewModel.setPaymentMethod(fixedMethod);
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => DepositReviewScreen(viewModel: widget.viewModel),
        ),
      );
      return;
    }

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
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final currency = vm.depositCurrency;
        final currencyName =
            currency == AppCurrency.ngn ? 'Nigerian naira' : 'US dollar';
        final available = vm.summary?.availableFor(currency);
        _syncCurrencyText();

        return XfxScaffold(
          backgroundColor: colors.surface,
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
                  _DepositAmountHero(
                    currency: currency,
                    currencyName: currencyName,
                    availableBalance: available,
                  ),
                  if (!vm.isPaymentProviderConfigured) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const XfxBanner(
                      variant: XfxBannerVariant.warning,
                      icon: Icons.info_outline_rounded,
                      message: 'Payment service is not configured yet',
                    ),
                  ],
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
                                Icons.payments_outlined,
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
                                    'Deposit details',
                                    style: typography.cardTitle,
                                  ),
                                  Text(
                                    'Separate ${currency.code} wallet funding',
                                    style: typography.caption,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        XfxTextField(
                          label: 'Currency',
                          readOnly: true,
                          controller: _currencyController,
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
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.,]'),
                            ),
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
                      ],
                    ),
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
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DepositAmountHero extends StatelessWidget {
  const _DepositAmountHero({
    required this.currency,
    required this.currencyName,
    required this.availableBalance,
  });

  final AppCurrency currency;
  final String currencyName;
  final double? availableBalance;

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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                Icons.arrow_downward_rounded,
                                size: AppSpacing.iconSm,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: Text(
                                'Fund your ${currency.code} wallet',
                                style: typography.cardTitle.copyWith(
                                  color: colors.onPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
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
                          currency.code,
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Available ${currency.code} balance',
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
                        currency: currency,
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
                      '${currency.code} · $currencyName',
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 1,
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
