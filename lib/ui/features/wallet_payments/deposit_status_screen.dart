import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'deposit_amount_screen.dart';
import 'deposit_details_screen.dart';
import 'wallet_formatters.dart';
import 'wallet_view_model.dart';

/// Displays deposit processing, pending confirmation, success, and failure states.
class DepositStatusScreen extends StatelessWidget {
  const DepositStatusScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  void _backToWallet(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final typography = context.typography;
        final step = viewModel.depositStepState;
        final currency = viewModel.depositCurrency;
        final amount = viewModel.depositAmount;
        final ref = viewModel.activeDepositReference;
        final method = viewModel.selectedPaymentMethod;
        final tx = viewModel.verifiedDepositTransaction;
        final error = viewModel.depositError;

        final formattedAmount = AppFormatters.formatCurrency(
          tx?.amount ?? amount,
          currency: tx?.currency ?? currency,
        );

        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Deposit'),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: switch (step) {
              DepositStepState.idle ||
              DepositStepState.processing ||
              DepositStepState.pendingConfirmation =>
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Confirming your deposit',
                      style: typography.pageTitle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxBanner(
                      variant: XfxBannerVariant.neutral,
                      message:
                          '${[
                            '$formattedAmount ${currency.code}',
                            if (method != null)
                              WalletTransactionLabels.paymentMethodLabel(method),
                            if (ref != null) 'Reference $ref',
                          ].join(' · ')}. Please don\'t pay again while confirmation is pending.',
                    ),
                    if (error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      XfxBanner(
                        variant: XfxBannerVariant.error,
                        message: error.message,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    XfxButton(
                      label: 'Refresh payment status',
                      isLoading: viewModel.isVerifyingDeposit,
                      onPressed: viewModel.verifyActiveDeposit,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    XfxButton(
                      label: 'Back to wallet',
                      variant: XfxButtonVariant.secondary,
                      onPressed: () => _backToWallet(context),
                    ),
                  ],
                ),
              DepositStepState.succeeded => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deposit received',
                      style: typography.pageTitle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxBanner(
                      variant: XfxBannerVariant.success,
                      icon: Icons.check_circle_outline_rounded,
                      message: _successMessage(
                        formattedAmount: formattedAmount,
                        currency: tx?.currency ?? currency,
                        availableBalance: viewModel.summary
                            ?.availableFor(tx?.currency ?? currency),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (tx != null) ...[
                      XfxButton(
                        label: 'View receipt',
                        onPressed: () {
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  DepositDetailsScreen(transaction: tx),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    XfxButton(
                      label: 'Back to wallet',
                      variant: tx != null
                          ? XfxButtonVariant.secondary
                          : XfxButtonVariant.primary,
                      onPressed: () => _backToWallet(context),
                    ),
                  ],
                ),
              DepositStepState.failed => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deposit not completed',
                      style: typography.pageTitle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxBanner(
                      variant: XfxBannerVariant.error,
                      icon: Icons.error_outline_rounded,
                      message: error?.message ??
                          'The payment provider could not confirm this deposit. Your wallet has not been credited. Check the provider status before retrying.',
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    XfxButton(
                      label: 'Retry deposit',
                      onPressed: viewModel.canInitiateDeposit
                          ? () {
                              Navigator.of(context).pushReplacement<void, void>(
                                MaterialPageRoute<void>(
                                  builder: (_) => DepositAmountScreen(
                                    viewModel: viewModel,
                                  ),
                                ),
                              );
                            }
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    XfxButton(
                      label: 'Back to wallet',
                      variant: XfxButtonVariant.secondary,
                      onPressed: () => _backToWallet(context),
                    ),
                  ],
                ),
            },
          ),
        );
      },
    );
  }

  String _successMessage({
    required String formattedAmount,
    required AppCurrency currency,
    required double? availableBalance,
  }) {
    final base =
        '$formattedAmount has been credited to your ${currency.code} wallet.';
    if (availableBalance == null) return base;
    return '$base Your updated available balance is '
        '${AppFormatters.formatCurrency(availableBalance, currency: currency)}.';
  }
}
