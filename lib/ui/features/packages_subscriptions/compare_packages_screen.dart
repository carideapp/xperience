import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';
import 'subscription_checkout_screen.dart';

/// Side-by-side comparison of available packages (`Compare packages`).
class ComparePackagesScreen extends StatelessWidget {
  const ComparePackagesScreen({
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
        final packages = viewModel.availablePackages;
        final currency = viewModel.selectedCurrency;

        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Compare packages'),
          body: packages.isEmpty
              ? XfxStateView(
                  kind: XfxStateKind.unavailable,
                  title: 'No packages to compare',
                  message:
                      'Package configurations are not available right now.',
                  actionLabel: 'Back',
                  onAction: () => Navigator.of(context).maybePop(),
                )
              : ListView(
                  padding: AppSpacing.screenPadding,
                  children: [
                    XfxKeyValueRow(
                      label: 'Subscription',
                      value: packages.map((p) => p.name).join(' / '),
                    ),
                    XfxKeyValueRow(
                      label: 'Price',
                      value: packages
                          .map((p) =>
                              PackageDisplayFormatters.formatPrice(p, currency))
                          .join(' / '),
                    ),
                    XfxKeyValueRow(
                      label: 'Validity',
                      value: packages
                          .map((p) => PackageDisplayFormatters.formatValidity(
                              p.validityMonths))
                          .join(' / '),
                    ),
                    XfxKeyValueRow(
                      label: 'Indicative monthly',
                      value: packages
                          .map((p) =>
                              PackageDisplayFormatters.formatIndicativeReturn(
                                  p))
                          .join(' / '),
                    ),
                    XfxKeyValueRow(
                      label: 'Risk classification',
                      value: packages
                          .map((p) => p.riskClassification)
                          .join(' / '),
                    ),
                    XfxKeyValueRow(
                      label: 'Trading approach',
                      value: packages
                          .map((p) => p.tradingApproach)
                          .toSet()
                          .join(' / '),
                      showDivider: false,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const XfxBanner(
                      variant: XfxBannerVariant.neutral,
                      message:
                          'Both packages carry investment risk. Higher indicative return ranges involve greater risk.',
                    ),
                    if (!viewModel.isPaymentServiceConfigured) ...[
                      const SizedBox(height: AppSpacing.md),
                      const XfxBanner(
                        variant: XfxBannerVariant.warning,
                        icon: Icons.info_outline_rounded,
                        message: 'Payment service is not configured yet.',
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    ...List.generate(packages.length, (index) {
                      final pkg = packages[index];
                      final isPrimary = index == 0;
                      final canChoose = pkg.isConfiguredFor(currency) &&
                          viewModel.isPaymentServiceConfigured;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: XfxButton(
                          label: pkg.isConfiguredFor(currency)
                              ? 'Choose ${pkg.name}'
                              : '${pkg.name} · Price not configured',
                          variant: isPrimary
                              ? XfxButtonVariant.primary
                              : XfxButtonVariant.secondary,
                          onPressed: canChoose
                              ? () => _choosePackage(context, pkg)
                              : null,
                        ),
                      );
                    }),
                  ],
                ),
        );
      },
    );
  }

  void _choosePackage(BuildContext context, PackageConfig pkg) {
    viewModel.startCheckout(pkg);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubscriptionCheckoutScreen(
          viewModel: viewModel,
          onReturnHome: onReturnHome,
          onViewMySubscription: onViewMySubscription,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }
}
