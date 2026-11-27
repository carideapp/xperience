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
        final step = viewModel.paymentStep;
        final isRenew = viewModel.isRenewFlow;

        final appBarTitle = switch (step) {
          SubscriptionPaymentStep.checkout ||
          SubscriptionPaymentStep.initiation =>
            'Payment initiation',
          SubscriptionPaymentStep.processing => 'Payment processing',
          SubscriptionPaymentStep.pending => 'Payment pending',
          SubscriptionPaymentStep.successful => isRenew
              ? 'Subscription renewal success'
              : 'Payment successful',
          SubscriptionPaymentStep.failed => 'Payment failed',
        };

        return XfxScaffold(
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

    return switch (step) {
      SubscriptionPaymentStep.checkout ||
      SubscriptionPaymentStep.initiation =>
        _PaymentStepLayout(
          headline: 'Ready for payment',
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
          headline: 'Confirming your payment',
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
          headline: 'Awaiting confirmation',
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
          headline: isRenew ? 'Renewal confirmed' : 'You’re subscribed',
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
          headline: 'Payment not completed',
          bannerVariant: XfxBannerVariant.error,
          bannerMessage: viewModel.paymentError?.message ??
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
    final launcher = paymentUrlLauncher ??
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
    required this.headline,
    required this.bannerVariant,
    required this.bannerMessage,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
    this.isLoading = false,
  });

  final String headline;
  final XfxBannerVariant bannerVariant;
  final String bannerMessage;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        Text(headline, style: typography.pageTitle),
        const SizedBox(height: AppSpacing.lg),
        XfxBanner(
          variant: bannerVariant,
          message: bannerMessage,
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
      ],
    );
  }
}
