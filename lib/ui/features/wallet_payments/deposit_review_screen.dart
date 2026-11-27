import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'deposit_status_screen.dart';
import 'wallet_formatters.dart';
import 'wallet_view_model.dart';

/// Review deposit summary before initiating server-side payment.
class DepositReviewScreen extends StatelessWidget {
  const DepositReviewScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  Future<void> _confirmAndPay(BuildContext context) async {
    await viewModel.initiateDeposit();
    if (!context.mounted) return;
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => DepositStatusScreen(viewModel: viewModel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final currency = viewModel.depositCurrency;
        final amount = viewModel.depositAmount;
        final method = viewModel.selectedPaymentMethod;
        final canPay = viewModel.canInitiateDeposit &&
            amount != null &&
            amount > 0 &&
            method != null;

        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Review deposit'),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!viewModel.isPaymentProviderConfigured) ...[
                  const XfxBanner(
                    variant: XfxBannerVariant.warning,
                    icon: Icons.info_outline_rounded,
                    message: 'Payment service is not configured yet',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                XfxKeyValueRow(
                  label: 'Amount',
                  value: AppFormatters.formatCurrency(
                    amount,
                    currency: currency,
                  ),
                ),
                XfxKeyValueRow(
                  label: 'Currency',
                  value: currency.code,
                ),
                XfxKeyValueRow(
                  label: 'Payment method',
                  value: method == null
                      ? 'Not selected'
                      : WalletTransactionLabels.paymentMethodLabel(method),
                ),
                XfxKeyValueRow(
                  label: 'Destination',
                  value: '${currency.code} wallet',
                  showDivider: false,
                ),
                const SizedBox(height: AppSpacing.lg),
                const XfxBanner(
                  variant: XfxBannerVariant.neutral,
                  message:
                      'Your available wallet balance updates only after the provider confirms a successful payment.',
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Confirm and pay',
                  isLoading: viewModel.isInitiatingDeposit,
                  onPressed: canPay ? () => _confirmAndPay(context) : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                XfxButton(
                  label: 'Edit amount',
                  variant: XfxButtonVariant.secondary,
                  onPressed: viewModel.isInitiatingDeposit
                      ? null
                      : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
