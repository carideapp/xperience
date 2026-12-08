import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'deposit_amount_screen.dart';
import 'deposit_details_screen.dart';
import 'wallet_formatters.dart';
import 'wallet_view_model.dart';

/// Displays deposit processing, pending confirmation, success, and failure
/// states with an emerald hero card and elevated status details.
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
    final colors = context.colors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final step = viewModel.depositStepState;
        final currency = viewModel.depositCurrency;
        final amount = viewModel.depositAmount;
        final ref = viewModel.activeDepositReference;
        final method = viewModel.selectedPaymentMethod;
        final tx = viewModel.verifiedDepositTransaction;
        final error = viewModel.depositError;
        final effectiveCurrency = tx?.currency ?? currency;

        final formattedAmount = AppFormatters.formatCurrency(
          tx?.amount ?? amount,
          currency: effectiveCurrency,
        );

        return XfxScaffold(
          backgroundColor: colors.surface,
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
                    _DepositStatusHero(
                      icon: Icons.schedule_rounded,
                      badgeLabel: 'Pending confirmation',
                      emphasizedBadge: false,
                      title: 'Confirming your deposit',
                      formattedAmount: formattedAmount,
                      subtitle: [
                        effectiveCurrency.code,
                        if (method != null)
                          WalletTransactionLabels.paymentMethodLabel(method),
                      ].join(' · '),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          XfxBanner(
                            variant: XfxBannerVariant.neutral,
                            message:
                                '${[
                                  '$formattedAmount ${currency.code}',
                                  if (method != null)
                                    WalletTransactionLabels.paymentMethodLabel(
                                      method,
                                    ),
                                  if (ref != null) 'Reference $ref',
                                ].join(' · ')}. Please don\'t pay again while confirmation is pending.',
                          ),
                          if (ref != null || method != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            if (ref != null)
                              XfxKeyValueRow(
                                label: 'Reference',
                                value: ref,
                                showDivider: method != null,
                              ),
                            if (method != null)
                              XfxKeyValueRow(
                                label: 'Payment method',
                                value: WalletTransactionLabels
                                    .paymentMethodLabel(method),
                                showDivider: false,
                              ),
                          ],
                          if (error != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            XfxBanner(
                              variant: XfxBannerVariant.error,
                              message: error.message,
                            ),
                          ],
                        ],
                      ),
                    ),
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
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              DepositStepState.succeeded => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DepositStatusHero(
                      icon: Icons.check_circle_outline_rounded,
                      badgeLabel: 'Confirmed',
                      emphasizedBadge: true,
                      title: 'Deposit received',
                      formattedAmount: formattedAmount,
                      subtitle: '${effectiveCurrency.code} wallet credited',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          XfxBanner(
                            variant: XfxBannerVariant.success,
                            icon: Icons.check_circle_outline_rounded,
                            message: _successMessage(
                              formattedAmount: formattedAmount,
                              currency: effectiveCurrency,
                              availableBalance: viewModel.summary
                                  ?.availableFor(effectiveCurrency),
                            ),
                          ),
                          if (tx != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            XfxKeyValueRow(
                              label: 'Reference',
                              value: tx.reference,
                            ),
                            XfxKeyValueRow(
                              label: 'Currency',
                              value: tx.currency.code,
                              showDivider: false,
                            ),
                          ],
                        ],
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
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              DepositStepState.failed => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DepositStatusHero(
                      icon: Icons.error_outline_rounded,
                      badgeLabel: 'Not completed',
                      emphasizedBadge: false,
                      title: 'Deposit not completed',
                      formattedAmount: formattedAmount,
                      subtitle: '${effectiveCurrency.code} wallet not credited',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: XfxBanner(
                        variant: XfxBannerVariant.error,
                        icon: Icons.error_outline_rounded,
                        message: error?.message ??
                            'The payment provider could not confirm this deposit. Your wallet has not been credited. Check the provider status before retrying.',
                      ),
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
                    const SizedBox(height: AppSpacing.xxl),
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

class _DepositStatusHero extends StatelessWidget {
  const _DepositStatusHero({
    required this.icon,
    required this.badgeLabel,
    required this.emphasizedBadge,
    required this.title,
    required this.formattedAmount,
    required this.subtitle,
  });

  final IconData icon;
  final String badgeLabel;
  final bool emphasizedBadge;
  final String title;
  final String formattedAmount;
  final String subtitle;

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
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: emphasizedBadge
                                ? colors.heroAccent
                                : colors.heroSurface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                            border: emphasizedBadge
                                ? null
                                : Border.all(
                                    color: colors.heroBorder,
                                    width: AppSpacing.borderHairline,
                                  ),
                          ),
                          child: Text(
                            badgeLabel,
                            style: typography.captionStrong.copyWith(
                              color: emphasizedBadge
                                  ? colors.onHeroAccent
                                  : colors.onPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    title,
                    style: typography.sectionTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formattedAmount,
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
                      subtitle,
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
