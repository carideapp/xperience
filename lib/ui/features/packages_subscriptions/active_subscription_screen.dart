import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'package_formatters.dart';
import 'packages_screen.dart';
import 'packages_subscriptions_view_model.dart';
import 'subscription_checkout_screen.dart';
import 'subscription_history_screen.dart';

/// Displays the user's current subscription (`Active`, `Expiring soon`, or `Expired`).
/// Expired subscriptions explicitly preserve access to financial records and
/// eligible withdrawals per AGENTS.md Section 12.
class ActiveSubscriptionScreen extends StatelessWidget {
  const ActiveSubscriptionScreen({
    super.key,
    required this.viewModel,
    this.onReturnHome,
    this.onCreateInvestment,
    this.onExplorePackages,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final VoidCallback? onReturnHome;
  final VoidCallback? onCreateInvestment;
  final VoidCallback? onExplorePackages;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final sub = viewModel.activeSubscription;

        if (viewModel.isLoadingSubscription && sub == null) {
          return const XfxScaffold(
            appBar: XfxAppBar(title: 'My subscription'),
            body: XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading your subscription status...',
            ),
          );
        }

        if (sub == null) {
          return XfxScaffold(
            appBar: const XfxAppBar(title: 'My subscription'),
            body: XfxStateView(
              kind: XfxStateKind.empty,
              title: 'No active subscription',
              message:
                  'Choose a package to unlock investment management access.',
              actionLabel: 'Explore packages',
              onAction: () => _openPackages(context),
            ),
          );
        }

        final isExpired =
            sub.status == SubscriptionStatus.expired || !sub.isActive;
        final isExpiringSoon =
            !isExpired && sub.status == SubscriptionStatus.expiringSoon;

        if (isExpired) {
          return _buildExpiredView(context, sub);
        }

        return _buildActiveView(
          context,
          sub,
          isExpiringSoon: isExpiringSoon,
        );
      },
    );
  }

  Widget _buildActiveView(
    BuildContext context,
    SubscriptionRecord sub, {
    required bool isExpiringSoon,
  }) {
    final typography = context.typography;
    final remainingLabel = PackageDisplayFormatters.formatRemainingPeriod(sub);
    final feeLabel = AppFormatters.formatCurrency(
      sub.pricePaid,
      currency: sub.currency,
      decimalDigits: 0,
    );

    return XfxScaffold(
      appBar: XfxAppBar(
        title: isExpiringSoon ? 'Expiry reminder' : 'My subscription',
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          if (isExpiringSoon) ...[
            Text('Your subscription expires soon', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.lg),
            XfxBanner(
              variant: XfxBannerVariant.warning,
              icon: Icons.schedule_rounded,
              message:
                  '${sub.packageName} expires on ${AppFormatters.formatDate(sub.expiryDate)}. Renew to continue creating investments. Your financial records and eligible withdrawals remain available.',
            ),
            const SizedBox(height: AppSpacing.lg),
          ] else ...[
            Text(sub.packageName, style: typography.brandHeader),
            const SizedBox(height: AppSpacing.md),
            XfxBanner(
              variant: XfxBannerVariant.neutral,
              message:
                  '${PackageDisplayFormatters.statusLabel(sub.status)} · $remainingLabel',
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          XfxKeyValueRow(
            label: 'Start date',
            value: AppFormatters.formatDate(sub.startDate),
          ),
          XfxKeyValueRow(
            label: 'Expiry date',
            value: AppFormatters.formatDate(sub.expiryDate),
          ),
          XfxKeyValueRow(
            label: 'Subscription fee',
            value: feeLabel,
          ),
          XfxKeyValueRow(
            label: 'Status',
            value: PackageDisplayFormatters.statusLabel(sub.status),
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Renew subscription',
            onPressed: () => _startRenewal(context, sub),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Subscription history',
            variant: XfxButtonVariant.secondary,
            onPressed: () => _openHistory(context),
          ),
          if (onCreateInvestment != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Create an investment',
              variant: XfxButtonVariant.secondary,
              onPressed: onCreateInvestment,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExpiredView(BuildContext context, SubscriptionRecord sub) {
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Subscription expired'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Subscription expired', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.lg),
          const XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                'New investments are paused. Your financial records and eligible withdrawals remain fully accessible.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Renew access',
            onPressed: () => _startRenewal(context, sub),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Subscription history',
            variant: XfxButtonVariant.secondary,
            onPressed: () => _openHistory(context),
          ),
          if (onReturnHome != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Return to home',
              variant: XfxButtonVariant.secondary,
              onPressed: onReturnHome,
            ),
          ],
        ],
      ),
    );
  }

  void _startRenewal(BuildContext context, SubscriptionRecord sub) {
    final pkg = viewModel.resolvePackageForRenewal();
    if (pkg == null) {
      _openPackages(context);
      return;
    }
    viewModel.startCheckout(pkg, isRenew: true);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubscriptionCheckoutScreen(
          viewModel: viewModel,
          onReturnHome: onReturnHome,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubscriptionHistoryScreen(
          viewModel: viewModel,
          onReturnHome: onReturnHome,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }

  void _openPackages(BuildContext context) {
    if (onExplorePackages != null) {
      onExplorePackages!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PackagesScreen(
          viewModel: viewModel,
          onReturnHome: onReturnHome,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }
}
