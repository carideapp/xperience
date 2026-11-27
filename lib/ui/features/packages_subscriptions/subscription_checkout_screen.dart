import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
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
    this.onCreateInvestment,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final VoidCallback? onReturnHome;
  final VoidCallback? onViewMySubscription;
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
        final isPaymentConfigured = viewModel.isPaymentServiceConfigured;
        final priceLabel = PackageDisplayFormatters.formatPrice(pkg, currency);
        final validityLabel =
            PackageDisplayFormatters.formatValidity(pkg.validityMonths);
        final paymentMethods = viewModel.enabledPaymentMethods;
        final selectedMethod = viewModel.selectedPaymentMethod;
        final projectedExpiry =
            isRenew ? viewModel.projectedRenewalExpiry(pkg) : null;

        return XfxScaffold(
          appBar: XfxAppBar(
            title: isRenew ? 'Renew subscription' : 'Review subscription',
          ),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              if (isRenew) ...[
                Text('Review your renewal', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.lg),
              ],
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
                value: selectedMethod != null
                    ? PackageDisplayFormatters.paymentMethodLabel(
                        selectedMethod)
                    : 'Not configured',
                onTap: paymentMethods.isNotEmpty
                    ? () => _showPaymentMethodPicker(context, paymentMethods)
                    : null,
              ),
              XfxKeyValueRow(
                label: isRenew ? 'Total' : 'Total payable',
                value: priceLabel,
                showDivider: false,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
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
              ] else if (!isPaymentConfigured) ...[
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  variant: XfxBannerVariant.warning,
                  icon: Icons.info_outline_rounded,
                  message: 'Payment service is not configured yet.',
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: isConfigured
                    ? (isRenew ? 'Confirm renewal' : 'Pay $priceLabel')
                    : 'Price not configured',
                isLoading: viewModel.isSubmitting,
                onPressed: (isConfigured && isPaymentConfigured)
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
            ],
          ),
        );
      },
    );
  }

  Future<void> _onSubmit(BuildContext context) async {
    final started = await viewModel.initiatePayment();
    if (!context.mounted) return;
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

  Future<void> _showPaymentMethodPicker(
    BuildContext context,
    List<String> methods,
  ) async {
    await showXfxBottomSheet<void>(
      context: context,
      title: 'Select payment method',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: methods
            .map(
              (method) => XfxNavRow(
                title: PackageDisplayFormatters.paymentMethodLabel(method),
                trailing: method == viewModel.selectedPaymentMethod
                    ? const XfxStatusBadge(
                        label: 'Selected',
                        tone: XfxBadgeTone.primary,
                      )
                    : null,
                onTap: () {
                  viewModel.setPaymentMethod(method);
                  Navigator.of(context).pop();
                },
              ),
            )
            .toList(),
      ),
    );
  }
}
