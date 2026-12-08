import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'active_subscription_screen.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';

/// Handles payment initiation, processing, pending, successful (and renewal
/// success), and failed states for subscription checkout/renewal.
class SubscriptionPaymentFlowScreen extends StatelessWidget {
  const SubscriptionPaymentFlowScreen({
    super.key,
    required this.viewModel,
    this.onReturnHome,
    this.onViewMySubscription,
    this.onCreateInvestment,
    this.paymentUrlLauncher,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final VoidCallback? onReturnHome;
  final VoidCallback? onViewMySubscription;
  final VoidCallback? onCreateInvestment;
  final Future<bool> Function(Uri uri)? paymentUrlLauncher;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final colors = context.colors;
        final step = viewModel.paymentStep;
        final isRenew = viewModel.isRenewFlow;

        final appBarTitle = switch (step) {
          SubscriptionPaymentStep.checkout ||
          SubscriptionPaymentStep.initiation =>
            'Payment initiation',
          SubscriptionPaymentStep.processing => 'Payment processing',
          SubscriptionPaymentStep.pending => 'Payment pending',
          SubscriptionPaymentStep.successful =>
            isRenew ? 'Subscription renewal success' : 'Payment successful',
          SubscriptionPaymentStep.failed => 'Payment failed',
        };

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(title: appBarTitle),
          body: _buildStepBody(context, step),
        );
      },
    );
  }

  Widget _buildStepBody(BuildContext context, SubscriptionPaymentStep step) {
    final pkg = viewModel.selectedPackage;
    final currency = viewModel.selectedCurrency;
    final ref = viewModel.paymentReference ?? '—';
    final isRenew = viewModel.isRenewFlow;
    final packageSummary = pkg != null
        ? '${pkg.name} · ${PackageDisplayFormatters.formatPrice(pkg, currency)}'
        : null;

    return switch (step) {
      SubscriptionPaymentStep.checkout ||
      SubscriptionPaymentStep.initiation =>
        _PaymentStepLayout(
          step: step,
          statusLabel: 'Initiation',
          icon: Icons.payments_outlined,
          headline: 'Ready for payment',
          packageSummary: packageSummary,
          reference: ref,
          bannerVariant: XfxBannerVariant.neutral,
          bannerMessage:
              'Your payment reference is $ref. Continue securely with the enabled provider.',
          primaryLabel: 'Continue to payment',
          isLoading: viewModel.isSubmitting,
          onPrimary: () => _launchProviderPayment(context),
          secondaryLabel: 'Return to home',
          onSecondary: () => _returnHome(context),
        ),
      SubscriptionPaymentStep.processing => _PaymentStepLayout(
        step: step,
        statusLabel: 'Processing',
        icon: Icons.sync_rounded,
        headline: 'Confirming your payment',
        packageSummary: packageSummary,
        reference: ref,
        bannerVariant: XfxBannerVariant.neutral,
        bannerMessage:
            'Please don’t pay twice. Your payment provider is processing reference $ref.',
        primaryLabel: 'Check payment status',
        isLoading: viewModel.isSubmitting,
        onPrimary: viewModel.verifyPayment,
        secondaryLabel: 'Return to home',
        onSecondary: () => _returnHome(context),
      ),
      SubscriptionPaymentStep.pending => _PaymentStepLayout(
        step: step,
        statusLabel: 'Pending',
        icon: Icons.hourglass_top_rounded,
        headline: 'Awaiting confirmation',
        packageSummary: packageSummary,
        reference: ref,
        bannerVariant: XfxBannerVariant.neutral,
        bannerMessage:
            '${pkg != null ? PackageDisplayFormatters.formatPrice(pkg, currency) : ''} ${currency.code} · ${pkg?.name ?? 'Subscription'}. Your subscription will activate after the provider confirms payment.'
                .trim(),
        primaryLabel: 'Refresh status',
        isLoading: viewModel.isSubmitting,
        onPrimary: viewModel.verifyPayment,
        secondaryLabel: 'Return to home',
        onSecondary: () => _returnHome(context),
      ),
      SubscriptionPaymentStep.successful => _PaymentStepLayout(
        step: step,
        statusLabel: 'Confirmed',
        icon: Icons.check_circle_outline_rounded,
        headline: isRenew ? 'Renewal confirmed' : 'You’re subscribed',
        packageSummary: packageSummary,
        reference: ref,
        bannerVariant: XfxBannerVariant.success,
        bannerMessage: isRenew
            ? 'Your ${pkg?.name ?? 'subscription'} is active until ${AppFormatters.formatDate(viewModel.verifiedSubscription?.expiryDate)}. Renewal has been recorded in subscription history.'
            : '${pkg?.name ?? 'Your package'} is active for ${PackageDisplayFormatters.formatValidity(pkg?.validityMonths)}. Your investment capital remains separate.',
        primaryLabel: 'View subscription',
        onPrimary: () => _openActiveSubscription(context),
        secondaryLabel: 'Return to home',
        onSecondary: () => _returnHome(context),
      ),
      SubscriptionPaymentStep.failed => _PaymentStepLayout(
        step: step,
        statusLabel: 'Not completed',
        icon: Icons.error_outline_rounded,
        headline: 'Payment not completed',
        packageSummary: packageSummary,
        reference: ref,
        bannerVariant: XfxBannerVariant.error,
        bannerMessage:
            viewModel.paymentError?.message ??
            'The provider could not complete this payment. No subscription has been activated. Check the provider status before retrying.',
        primaryLabel: 'Retry payment',
        onPrimary: () {
          viewModel.resetToCheckout();
          Navigator.of(context).maybePop();
        },
        secondaryLabel: 'Return to home',
        onSecondary: () => _returnHome(context),
      ),
    };
  }

  Future<void> _launchProviderPayment(BuildContext context) async {
    final urlString = viewModel.paymentUrl;
    if (urlString == null || urlString.isEmpty) {
      viewModel.markPaymentProcessing();
      return;
    }

    final uri = Uri.tryParse(urlString);
    if (uri == null) {
      viewModel.markPaymentProcessing();
      return;
    }

    viewModel.markPaymentProcessing();
    final launcher =
        paymentUrlLauncher ??
        (Uri target) => launchUrl(target, mode: LaunchMode.externalApplication);
    await launcher(uri);
  }

  void _openActiveSubscription(BuildContext context) {
    if (onViewMySubscription != null) {
      onViewMySubscription!();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ActiveSubscriptionScreen(
          viewModel: viewModel,
          onReturnHome: onReturnHome,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }

  void _returnHome(BuildContext context) {
    if (onReturnHome != null) {
      onReturnHome!();
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

class _PaymentStepLayout extends StatelessWidget {
  const _PaymentStepLayout({
    required this.step,
    required this.statusLabel,
    required this.icon,
    required this.headline,
    required this.reference,
    required this.bannerVariant,
    required this.bannerMessage,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
    this.packageSummary,
    this.isLoading = false,
  });

  final SubscriptionPaymentStep step;
  final String statusLabel;
  final IconData icon;
  final String headline;
  final String? packageSummary;
  final String reference;
  final XfxBannerVariant bannerVariant;
  final String bannerMessage;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;
  final bool isLoading;

  int get _activeStepIndex => switch (step) {
    SubscriptionPaymentStep.checkout ||
    SubscriptionPaymentStep.initiation =>
      0,
    SubscriptionPaymentStep.processing ||
    SubscriptionPaymentStep.pending =>
      1,
    SubscriptionPaymentStep.successful => 2,
    SubscriptionPaymentStep.failed => 1,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isFailed = step == SubscriptionPaymentStep.failed;
    final isSuccess = step == SubscriptionPaymentStep.successful;

    final statusDotColor = isSuccess
        ? colors.heroAccent
        : isFailed
        ? colors.error
        : colors.warning;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        Container(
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
                        children: [
                          Container(
                            width: AppSpacing.quickActionTileSize,
                            height: AppSpacing.quickActionTileSize,
                            decoration: BoxDecoration(
                              color: colors.heroSurface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusLg,
                              ),
                              border: Border.all(
                                color: colors.heroBorder,
                                width: AppSpacing.borderHairline,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              icon,
                              size: AppSpacing.iconMd,
                              color: isFailed
                                  ? colors.errorSurface
                                  : colors.heroAccent,
                            ),
                          ),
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
                              border: Border.all(
                                color: colors.heroBorder,
                                width: AppSpacing.borderHairline,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: AppSpacing.sm,
                                  height: AppSpacing.sm,
                                  decoration: BoxDecoration(
                                    color: statusDotColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  statusLabel,
                                  style: typography.captionStrong.copyWith(
                                    color: colors.onPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        headline,
                        style: typography.pageTitle.copyWith(
                          color: colors.onPrimary,
                        ),
                      ),
                      if (packageSummary != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          packageSummary!,
                          style: typography.bodyMuted.copyWith(
                            color: colors.heroTextMuted,
                          ),
                        ),
                      ],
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
                        child: Text(
                          'Reference: $reference',
                          style: typography.captionStrong.copyWith(
                            color: colors.onPrimary,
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
                  _StepIndicatorPill(
                    label: '1. Initiate',
                    active: _activeStepIndex >= 0,
                    failed: false,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _StepIndicatorPill(
                    label: '2. Verify',
                    active: _activeStepIndex >= 1,
                    failed: isFailed,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _StepIndicatorPill(
                    label: '3. Active',
                    active: _activeStepIndex >= 2,
                    failed: false,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxBanner(variant: bannerVariant, message: bannerMessage),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: primaryLabel,
          isLoading: isLoading,
          onPressed: onPrimary,
        ),
        const SizedBox(height: AppSpacing.md),
        XfxButton(
          label: secondaryLabel,
          variant: XfxButtonVariant.secondary,
          onPressed: onSecondary,
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _StepIndicatorPill extends StatelessWidget {
  const _StepIndicatorPill({
    required this.label,
    required this.active,
    required this.failed,
  });

  final String label;
  final bool active;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bg = failed
        ? colors.errorSurface
        : active
        ? colors.accentTintSurface
        : colors.surface;
    final fg = failed
        ? colors.error
        : active
        ? colors.primary
        : colors.textMuted;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: typography.captionStrong.copyWith(color: fg),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
