import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';
import 'subscription_checkout_screen.dart';

/// Detailed view for a single package (`XFX SMART` / `XFX SMARTPRO`).
class PackageDetailScreen extends StatelessWidget {
  const PackageDetailScreen({
    super.key,
    required this.viewModel,
    required this.package,
    this.onReturnHome,
    this.onViewMySubscription,
    this.onCreateInvestment,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final PackageConfig package;
  final VoidCallback? onReturnHome;
  final VoidCallback? onViewMySubscription;
  final VoidCallback? onCreateInvestment;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final typography = context.typography;
        final currency = viewModel.selectedCurrency;
        final currentPkg = viewModel.allPackages.firstWhere(
          (p) => p.id == package.id,
          orElse: () => package,
        );
        final isPriceConfigured = currentPkg.isConfiguredFor(currency);
        final isPaymentConfigured = viewModel.isPaymentServiceConfigured;
        final canSubscribe = isPriceConfigured && isPaymentConfigured;

        return XfxScaffold(
          appBar: XfxAppBar(title: currentPkg.name),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text('Managed with intelligence', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                currentPkg.description.isNotEmpty
                    ? currentPkg.description
                    : 'Participate in an AI-powered automated trading strategy, with investment activity and reported performance in one place.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxKeyValueRow(
                label: 'Subscription price',
                value: PackageDisplayFormatters.formatPrice(
                  currentPkg,
                  currency,
                ),
              ),
              XfxKeyValueRow(
                label: 'Access period',
                value: PackageDisplayFormatters.formatValidity(
                  currentPkg.validityMonths,
                ),
              ),
              XfxKeyValueRow(
                label: 'Indicative monthly',
                value: PackageDisplayFormatters.formatIndicativeReturn(
                  currentPkg,
                ),
              ),
              XfxKeyValueRow(
                label: 'Risk classification',
                value: currentPkg.riskClassification,
                showDivider: false,
              ),
              if (currentPkg.benefits.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxBanner(
                  variant: XfxBannerVariant.neutral,
                  message: currentPkg.benefits.join(' '),
                ),
              ] else ...[
                const SizedBox(height: AppSpacing.lg),
                const XfxBanner(
                  variant: XfxBannerVariant.neutral,
                  message:
                      'Includes investment management access, performance history and eligible withdrawal requests. Subscription fees are separate from investment capital.',
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              const XfxBanner(
                variant: XfxBannerVariant.info,
                message:
                    'Risk disclosure: Capital and returns are not guaranteed. Losses may occur. Past performance does not predict future outcomes.',
              ),
              if (!isPriceConfigured) ...[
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
                label: isPriceConfigured ? 'Subscribe' : 'Price not configured',
                onPressed: canSubscribe
                    ? () {
                        viewModel.startCheckout(currentPkg);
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
                    : null,
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        );
      },
    );
  }
}
