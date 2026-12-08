import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'deposit_status_screen.dart';
import 'ngn_bank_transfer_screen.dart';
import 'wallet_formatters.dart';
import 'wallet_view_model.dart';

/// Review deposit summary with emerald hero card and elevated breakdown
/// before initiating server-side payment.
class DepositReviewScreen extends StatelessWidget {
  const DepositReviewScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  Future<void> _confirmAndPay(BuildContext context) async {
    final result = await viewModel.initiateDeposit();
    if (!context.mounted) return;
    if (result?.bankTransfer != null) {
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => NgnBankTransferScreen(
            viewModel: viewModel,
            instructions: result!.bankTransfer!,
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => DepositStatusScreen(viewModel: viewModel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
          backgroundColor: colors.surface,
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
                _DepositReviewHero(
                  amount: amount,
                  currency: currency,
                  methodLabel: method == null
                      ? 'Not selected'
                      : WalletTransactionLabels.paymentMethodLabel(method),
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
                              Icons.receipt_long_rounded,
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
                                  'Deposit summary',
                                  style: typography.cardTitle,
                                ),
                                Text(
                                  'Confirm details before continuing',
                                  style: typography.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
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
                            : WalletTransactionLabels.paymentMethodLabel(
                                method,
                              ),
                      ),
                      XfxKeyValueRow(
                        label: 'Destination',
                        value: '${currency.code} wallet',
                        showDivider: false,
                      ),
                    ],
                  ),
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
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DepositReviewHero extends StatelessWidget {
  const _DepositReviewHero({
    required this.amount,
    required this.currency,
    required this.methodLabel,
  });

  final double? amount;
  final AppCurrency currency;
  final String methodLabel;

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
                                Icons.verified_user_outlined,
                                size: AppSpacing.iconSm,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: Text(
                                'Deposit review',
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
                    'Amount to deposit',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppFormatters.formatCurrency(amount, currency: currency),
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
                      '${currency.code} wallet · $methodLabel',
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
