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
    this.onViewWallet,
    this.onCreateInvestment,
    this.onExplorePackages,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final VoidCallback? onReturnHome;
  final VoidCallback? onViewWallet;
  final VoidCallback? onCreateInvestment;
  final VoidCallback? onExplorePackages;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final colors = context.colors;
        final sub = viewModel.activeSubscription;

        if (viewModel.isLoadingSubscription && sub == null) {
          return XfxScaffold(
            backgroundColor: colors.surface,
            appBar: const XfxAppBar(title: 'My subscription'),
            body: const XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading your subscription status...',
            ),
          );
        }

        if (sub == null) {
          return XfxScaffold(
            backgroundColor: colors.surface,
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
    final colors = context.colors;
    final typography = context.typography;
    final remainingLabel = PackageDisplayFormatters.formatRemainingPeriod(sub);
    final statusLabel = PackageDisplayFormatters.statusLabel(sub.status);
    final feeLabel = AppFormatters.formatCurrency(
      sub.pricePaid,
      currency: sub.currency,
      decimalDigits: 0,
    );

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        title: isExpiringSoon ? 'Expiry reminder' : 'My subscription',
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _SubscriptionStatusHeroCard(
            packageName: sub.packageName,
            statusLabel: statusLabel,
            statusDotColor: isExpiringSoon ? colors.warning : colors.heroAccent,
            headline: isExpiringSoon
                ? 'Your subscription expires soon'
                : feeLabel,
            subtitle:
                '${AppFormatters.formatDate(sub.startDate)} – ${AppFormatters.formatDate(sub.expiryDate)}',
            chipIcon: Icons.schedule_rounded,
            chipLabel: '$statusLabel · $remainingLabel',
            isFinancialHeadline: !isExpiringSoon,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (isExpiringSoon) ...[
            XfxBanner(
              variant: XfxBannerVariant.warning,
              icon: Icons.schedule_rounded,
              message:
                  '${sub.packageName} expires on ${AppFormatters.formatDate(sub.expiryDate)}. Renew to continue creating investments. Your financial records and eligible withdrawals remain available.',
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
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
                        Icons.receipt_long_outlined,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Subscription details',
                        style: typography.cardTitle,
                      ),
                    ),
                    XfxStatusBadge(
                      label: statusLabel,
                      tone: isExpiringSoon
                          ? XfxBadgeTone.warning
                          : XfxBadgeTone.success,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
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
                  value: statusLabel,
                  showDivider: false,
                ),
              ],
            ),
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
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildExpiredView(BuildContext context, SubscriptionRecord sub) {
    final colors = context.colors;
    final typography = context.typography;
    final feeLabel = AppFormatters.formatCurrency(
      sub.pricePaid,
      currency: sub.currency,
      decimalDigits: 0,
    );

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Subscription expired'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _SubscriptionStatusHeroCard(
            packageName: sub.packageName,
            statusLabel: PackageDisplayFormatters.statusLabel(sub.status),
            statusDotColor: colors.error,
            headline: 'Subscription expired',
            subtitle:
                'Expired on ${AppFormatters.formatDate(sub.expiryDate)}',
            chipIcon: Icons.lock_clock_outlined,
            chipLabel: 'New investments paused',
            isFinancialHeadline: false,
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
                        Icons.verified_user_outlined,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Your records remain accessible',
                        style: typography.cardTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  variant: XfxBannerVariant.neutral,
                  message:
                      'New investments are paused. Your financial records and eligible withdrawals remain fully accessible.',
                ),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(
                  label: 'Previous package',
                  value: sub.packageName,
                ),
                XfxKeyValueRow(
                  label: 'Expired on',
                  value: AppFormatters.formatDate(sub.expiryDate),
                ),
                XfxKeyValueRow(
                  label: 'Last fee paid',
                  value: feeLabel,
                  showDivider: false,
                ),
              ],
            ),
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
          const SizedBox(height: AppSpacing.xl),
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
          onViewWallet: onViewWallet,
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
          onViewWallet: onViewWallet,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }
}

class _SubscriptionStatusHeroCard extends StatelessWidget {
  const _SubscriptionStatusHeroCard({
    required this.packageName,
    required this.statusLabel,
    required this.statusDotColor,
    required this.headline,
    required this.subtitle,
    required this.chipIcon,
    required this.chipLabel,
    required this.isFinancialHeadline,
  });

  final String packageName;
  final String statusLabel;
  final Color statusDotColor;
  final String headline;
  final String subtitle;
  final IconData chipIcon;
  final String chipLabel;
  final bool isFinancialHeadline;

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
                        child: Text(
                          packageName,
                          style: typography.brandHeader.copyWith(
                            color: colors.heroAccent,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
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
                  if (isFinancialHeadline)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        headline,
                        style: typography.financialHero.copyWith(
                          color: colors.onPrimary,
                        ),
                      ),
                    )
                  else
                    Text(
                      headline,
                      style: typography.pageTitle.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle,
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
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
                          chipIcon,
                          size: AppSpacing.iconXs,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            chipLabel,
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
