import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';
import 'subscription_payment_flow_screen.dart';

/// Checkout and renewal review screen (`Review subscription` / `Renew subscription`).
class SubscriptionCheckoutScreen extends StatelessWidget {
  const SubscriptionCheckoutScreen({
    super.key,
    required this.viewModel,
    this.onReturnHome,
    this.onViewMySubscription,
    this.onViewWallet,
    this.onCreateInvestment,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final VoidCallback? onReturnHome;
  final VoidCallback? onViewMySubscription;
  final VoidCallback? onViewWallet;
  final VoidCallback? onCreateInvestment;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final colors = context.colors;
        final typography = context.typography;
        final pkg = viewModel.selectedPackage;
        final currency = viewModel.selectedCurrency;
        final isRenew = viewModel.isRenewFlow;

        if (pkg == null) {
          return XfxScaffold(
            backgroundColor: colors.surface,
            appBar: XfxAppBar(
              title: isRenew ? 'Renew subscription' : 'Review subscription',
            ),
            body: XfxStateView(
              kind: XfxStateKind.empty,
              title: 'No package selected',
              message: 'Choose a package to continue with your subscription.',
              actionLabel: 'Back to packages',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final isConfigured = pkg.isConfiguredFor(currency);
        final priceLabel = PackageDisplayFormatters.formatPrice(pkg, currency);
        final validityLabel = PackageDisplayFormatters.formatValidity(
          pkg.validityMonths,
        );
        final availableBalance =
            viewModel.availableWalletBalanceForSelectedCurrency;
        final walletBalanceSubtitle = viewModel.isLoadingWalletSummary &&
                availableBalance == null
            ? 'Checking wallet balance...'
            : availableBalance != null
                ? 'Available: ${AppFormatters.formatCurrency(availableBalance, currency: currency)}'
                : 'Wallet balance unavailable';
        final projectedExpiry =
            isRenew ? viewModel.projectedRenewalExpiry(pkg) : null;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            title: isRenew ? 'Renew subscription' : 'Review subscription',
          ),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _CheckoutHeroCard(
                packageName: pkg.name,
                isRenew: isRenew,
                priceLabel: priceLabel,
                isConfigured: isConfigured,
                validityLabel: validityLabel,
                projectedExpiry: projectedExpiry,
                currencies: viewModel.enabledCurrencies,
                selectedCurrency: currency,
                onCurrencyChanged: viewModel.setCurrency,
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
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMd,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.summarize_outlined,
                            size: AppSpacing.iconSm,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            isRenew ? 'Renewal summary' : 'Checkout breakdown',
                            style: typography.cardTitle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxKeyValueRow(
                      label: isRenew ? 'Package' : 'Selected package',
                      value: pkg.name,
                    ),
                    XfxKeyValueRow(
                      label: isRenew ? 'Additional access' : 'Subscription',
                      value: validityLabel,
                    ),
                    if (isRenew && projectedExpiry != null)
                      XfxKeyValueRow(
                        label: 'New expiry',
                        value: AppFormatters.formatDate(projectedExpiry),
                      ),
                    XfxKeyValueRow(
                      label: 'Currency',
                      value: currency.code,
                      onTap: viewModel.enabledCurrencies.length > 1
                          ? () => _showCurrencyPicker(context)
                          : null,
                    ),
                    XfxKeyValueRow(
                      label: 'Payment method',
                      value: PackageDisplayFormatters.paymentMethodLabel(
                        'wallet',
                      ),
                      subtitle: walletBalanceSubtitle,
                    ),
                    XfxKeyValueRow(
                      label: isRenew ? 'Total' : 'Total payable',
                      value: priceLabel,
                      showDivider: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                bordered: viewModel.termsValidationError != null,
                onTap: () =>
                    viewModel.setTermsAccepted(!viewModel.termsAccepted),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: viewModel.termsAccepted,
                      activeColor: colors.primary,
                      onChanged: (val) =>
                          viewModel.setTermsAccepted(val ?? false),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          isRenew
                              ? 'I accept the current terms, subscription price and risk disclosure.'
                              : 'I accept the subscription terms and risk disclosure. This payment purchases access, not investment capital.',
                          style: typography.bodyMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (viewModel.termsValidationError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  viewModel.termsValidationError!,
                  style: typography.caption.copyWith(color: colors.error),
                ),
              ],
              if (!isConfigured) ...[
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  variant: XfxBannerVariant.warning,
                  icon: Icons.info_outline_rounded,
                  message: 'Price not configured for the selected currency.',
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: isConfigured
                    ? (isRenew ? 'Renew from wallet' : 'Pay from wallet')
                    : 'Price not configured',
                isLoading: viewModel.isSubmitting,
                onPressed: (isConfigured && !viewModel.isSubmitting)
                    ? () => _onSubmit(context)
                    : null,
              ),
              if (!isRenew) ...[
                const SizedBox(height: AppSpacing.md),
                XfxButton(
                  label: 'Change package',
                  variant: XfxButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        );
      },
    );
  }

  Future<void> _onSubmit(BuildContext context) async {
    final started = await viewModel.initiatePayment();
    if (!context.mounted) return;

    final insufficient = viewModel.insufficientBalanceDetails;
    if (insufficient != null) {
      await _showInsufficientWalletSheet(context, insufficient);
      return;
    }

    if (started || viewModel.paymentStep == SubscriptionPaymentStep.failed) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SubscriptionPaymentFlowScreen(
            viewModel: viewModel,
            onReturnHome: onReturnHome,
            onViewMySubscription: onViewMySubscription,
            onCreateInvestment: onCreateInvestment,
          ),
        ),
      );
    }
  }

  Future<void> _showInsufficientWalletSheet(
    BuildContext context,
    InsufficientWalletBalanceDetails details,
  ) async {
    final colors = context.colors;
    final typography = context.typography;
    final currency = details.currency;

    await showXfxBottomSheet<void>(
      context: context,
      title: 'Insufficient wallet balance',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: AppSpacing.iconBadgeSize,
                height: AppSpacing.iconBadgeSize,
                decoration: BoxDecoration(
                  color: colors.warningSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  size: AppSpacing.iconSm,
                  color: colors.warning,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Package subscriptions are paid from your ${currency.code} wallet balance. Fund your wallet to complete this subscription.',
                  style: typography.bodyMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                XfxKeyValueRow(
                  label: 'Required amount',
                  value: AppFormatters.formatCurrency(
                    details.requiredAmount,
                    currency: currency,
                  ),
                ),
                XfxKeyValueRow(
                  label: 'Available wallet balance',
                  value: AppFormatters.formatCurrency(
                    details.availableBalance,
                    currency: currency,
                  ),
                ),
                XfxKeyValueRow(
                  label: 'Amount needed',
                  value: AppFormatters.formatCurrency(
                    details.shortfall,
                    currency: currency,
                  ),
                  valueColor: colors.warning,
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Go to Wallet & Deposit',
            variant: XfxButtonVariant.primary,
            onPressed: () {
              viewModel.clearInsufficientBalance();
              Navigator.of(context).pop();
              if (onViewWallet != null) {
                onViewWallet!.call();
              } else {
                GoRouter.maybeOf(context)?.go(AppRoutes.wallet);
              }
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'Cancel',
            variant: XfxButtonVariant.outline,
            onPressed: () {
              viewModel.clearInsufficientBalance();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showCurrencyPicker(BuildContext context) async {
    final currencies = viewModel.enabledCurrencies;
    await showXfxBottomSheet<void>(
      context: context,
      title: 'Select currency',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: currencies
            .map(
              (c) => XfxNavRow(
                title: '${c.code} (${c.symbol})',
                trailing: c == viewModel.selectedCurrency
                    ? const XfxStatusBadge(
                        label: 'Selected',
                        tone: XfxBadgeTone.primary,
                      )
                    : null,
                onTap: () {
                  viewModel.setCurrency(c);
                  Navigator.of(context).pop();
                },
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CheckoutHeroCard extends StatelessWidget {
  const _CheckoutHeroCard({
    required this.packageName,
    required this.isRenew,
    required this.priceLabel,
    required this.isConfigured,
    required this.validityLabel,
    required this.projectedExpiry,
    required this.currencies,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final String packageName;
  final bool isRenew;
  final String priceLabel;
  final bool isConfigured;
  final String validityLabel;
  final DateTime? projectedExpiry;
  final List<AppCurrency> currencies;
  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;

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
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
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
                  width: AppSpacing.huge * 3.2,
                  height: AppSpacing.huge * 3.2,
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
                  width: AppSpacing.huge * 2.5,
                  height: AppSpacing.huge * 2.5,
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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.heroSurface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                            border: Border.all(
                              color: colors.heroBorder,
                              width: AppSpacing.borderHairline,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.workspace_premium_outlined,
                                size: AppSpacing.iconXs,
                                color: colors.heroAccent,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  packageName,
                                  style: typography.captionStrong.copyWith(
                                    color: colors.onPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (currencies.length > 1) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.xxs),
                          decoration: BoxDecoration(
                            color: colors.heroSurface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                            border: Border.all(
                              color: colors.heroBorder,
                              width: AppSpacing.borderHairline,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: currencies.map((c) {
                              final isSelected = c == selectedCurrency;
                              return GestureDetector(
                                onTap: () => onCurrencyChanged(c),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colors.heroAccent
                                        : colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusPill,
                                    ),
                                  ),
                                  child: Text(
                                    c.code,
                                    style: typography.captionStrong.copyWith(
                                      color: isSelected
                                          ? colors.onHeroAccent
                                          : colors.onPrimary,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    isRenew ? 'Review your renewal' : 'Subscription checkout',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      priceLabel,
                      style: isConfigured
                          ? typography.financialHero.copyWith(
                              color: colors.onPrimary,
                            )
                          : typography.sectionTitle.copyWith(
                              color: colors.heroTextMuted,
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: AppSpacing.iconXs,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            projectedExpiry != null
                                ? '$validityLabel · New expiry ${AppFormatters.formatDate(projectedExpiry)}'
                                : 'Access period: $validityLabel',
                            style: typography.captionStrong.copyWith(
                              color: colors.onPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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
