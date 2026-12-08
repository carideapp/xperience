import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'dashboard_view_model.dart';
import '../packages_subscriptions/packages_subscriptions.dart';
import 'widgets/dashboard_financial_overview.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_performance_section.dart';
import 'widgets/dashboard_state_views.dart';
import 'widgets/welcome_packages_bottom_sheet.dart';

/// Main Investor Home / Dashboard screen.
///
/// Renders loading, error (offline, permission denied, server), new-account
/// onboarding, and live financial overview states strictly from backend data.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    this.packagesViewModel,
    this.showWelcomePackagesSheet = false,
    this.onNavigateToRenew,
    this.onNavigateToPackages,
    this.onNavigateToDeposit,
    this.onNavigateToInvest,
    this.onNavigateToWithdraw,
    this.onNavigateToPerformance,
    this.onNavigateToInvestments,
    this.onNavigateToWallet,
    this.onNavigateToActivity,
    this.onNavigateToNotifications,
    this.onNavigateToProfile,
  });

  final DashboardViewModel viewModel;
  final PackagesSubscriptionsViewModel? packagesViewModel;
  final bool showWelcomePackagesSheet;
  final VoidCallback? onNavigateToRenew;
  final VoidCallback? onNavigateToPackages;
  final VoidCallback? onNavigateToDeposit;
  final VoidCallback? onNavigateToInvest;
  final VoidCallback? onNavigateToWithdraw;
  final VoidCallback? onNavigateToPerformance;
  final VoidCallback? onNavigateToInvestments;
  final VoidCallback? onNavigateToWallet;
  final VoidCallback? onNavigateToActivity;
  final VoidCallback? onNavigateToNotifications;
  final VoidCallback? onNavigateToProfile;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _welcomeSheetShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.viewModel.start();
        _maybeShowWelcomePackagesSheet();
      }
    });
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showWelcomePackagesSheet &&
        !oldWidget.showWelcomePackagesSheet) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _maybeShowWelcomePackagesSheet();
        }
      });
    }
  }

  void _maybeShowWelcomePackagesSheet() {
    if (_welcomeSheetShown || !widget.showWelcomePackagesSheet) return;
    final pkgVm = widget.packagesViewModel;
    if (pkgVm == null) return;
    if (pkgVm.activeSubscription?.isActive == true) return;

    _welcomeSheetShown = true;
    showWelcomePackagesBottomSheet(
      context: context,
      packagesViewModel: pkgVm,
      onExploreAllPackages: widget.onNavigateToPackages,
      onSelectPackageToSubscribe: (pkg) {
        pkgVm.startCheckout(pkg);
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SubscriptionCheckoutScreen(
              viewModel: pkgVm,
              onReturnHome: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
              onViewMySubscription: widget.onNavigateToRenew,
              onViewWallet: widget.onNavigateToWallet,
              onCreateInvestment: widget.onNavigateToInvest,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        if (vm.status == DashboardStatus.loading) {
          return XfxScaffold(
            body: DashboardStateScaffoldView.loading(
              onViewLastOverview: vm.hasCachedOverview
                  ? vm.viewLastOverview
                  : null,
              onReturnHome: vm.hasCachedOverview ? vm.viewLastOverview : null,
            ),
          );
        }

        if (vm.status == DashboardStatus.error && vm.error != null) {
          return XfxScaffold(
            body: DashboardStateScaffoldView.fromException(
              error: vm.error!,
              onRetry: vm.refresh,
              onViewWallet: widget.onNavigateToWallet,
              onReturnHome: vm.hasCachedOverview ? vm.viewLastOverview : null,
            ),
          );
        }

        if (vm.showNewAccountOnboarding) {
          return XfxScaffold(
            body: DashboardStateScaffoldView.noInvestments(
              onExplorePackages:
                  widget.onNavigateToPackages ??
                  widget.onNavigateToInvest ??
                  () {},
              onReturnHome: vm.dismissNewAccountOnboarding,
            ),
          );
        }

        return XfxScaffold(
          backgroundColor: colors.surface,
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: vm.refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DashboardFinancialOverview(
                    header: DashboardHeader(
                      greeting: vm.greetingFor(DateTime.now()),
                      initials: vm.userInitials,
                      unreadNotificationsCount: vm.unreadNotificationsCount,
                      onNotificationsTap: widget.onNavigateToNotifications,
                      onProfileTap: widget.onNavigateToProfile,
                      onHero: true,
                    ),
                    selectedCurrency: vm.selectedCurrency,
                    onCurrencyChanged: vm.setCurrency,
                    activeSubscription: vm.activeSubscription,
                    hasActiveSubscription: vm.hasActiveSubscription,
                    isSubscriptionExpired: vm.isSubscriptionExpired,
                    currentEquity: vm.currentEquity,
                    reportedProfitLoss: vm.reportedProfitLoss,
                    investmentCapital: vm.investmentCapital,
                    availableWallet: vm.availableWallet,
                    onRenewTap: widget.onNavigateToRenew,
                    onExplorePackagesTap: widget.onNavigateToPackages,
                    onDepositTap: widget.onNavigateToDeposit,
                    onInvestTap: widget.onNavigateToInvest,
                    onWithdrawTap: widget.onNavigateToWithdraw,
                    onWalletTap: widget.onNavigateToWallet,
                    onInvestmentsTap: widget.onNavigateToInvestments,
                    onPerformanceTap: widget.onNavigateToPerformance,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DashboardPerformanceSection(
                    selectedRange: vm.selectedRange,
                    onRangeChanged: vm.setPerformanceRange,
                    points: vm.performanceChartPoints,
                    selectedCurrency: vm.selectedCurrency,
                    dateRangeLabel: vm.performanceDateRangeLabel,
                    onViewTap: widget.onNavigateToPerformance,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _InvestmentSummaryCard(
                    activeCount: vm.activeInvestmentsCount,
                    maturedCount: vm.maturedInvestmentsCount,
                    nextMaturityDate: vm.nextMaturityDate,
                    onViewTap: widget.onNavigateToInvestments,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _PendingWithdrawalsCard(
                    pendingWithdrawals: vm.pendingWithdrawals,
                    currency: vm.selectedCurrency,
                    onTap: widget.onNavigateToWithdraw,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _RecentActivityCard(
                    latestActivity: vm.latestActivity,
                    onViewAllTap: widget.onNavigateToActivity,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InvestmentSummaryCard extends StatelessWidget {
  const _InvestmentSummaryCard({
    required this.activeCount,
    required this.maturedCount,
    required this.nextMaturityDate,
    this.onViewTap,
  });

  final int activeCount;
  final int maturedCount;
  final DateTime? nextMaturityDate;
  final VoidCallback? onViewTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final totalCount = activeCount + maturedCount;
    final activeRatio = totalCount > 0 ? activeCount / totalCount : 0.0;
    final subtitle = nextMaturityDate != null
        ? 'Next maturity · ${AppFormatters.formatDate(nextMaturityDate)}'
        : 'No active investments';

    return XfxCard(
      elevated: true,
      onTap: onViewTap,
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
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.pie_chart_outline_rounded,
                  size: AppSpacing.iconSm,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Investments', style: typography.cardTitle),
                    Text(subtitle, style: typography.caption),
                  ],
                ),
              ),
              _CardArrowChip(onTap: onViewTap),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _InvestmentCountPill(
                  label: 'Active',
                  count: activeCount,
                  highlighted: activeCount > 0,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _InvestmentCountPill(
                  label: 'Matured',
                  count: maturedCount,
                  highlighted: false,
                ),
              ),
            ],
          ),
          if (totalCount > 0) ...[
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: LinearProgressIndicator(
                value: activeRatio,
                minHeight: AppSpacing.progressBarHeight,
                backgroundColor: colors.surface,
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InvestmentCountPill extends StatelessWidget {
  const _InvestmentCountPill({
    required this.label,
    required this.count,
    required this.highlighted,
  });

  final String label;
  final int count;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: highlighted ? colors.accentTintSurface : colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: typography.caption.copyWith(
              color: highlighted ? colors.primary : colors.textSecondary,
            ),
          ),
          Text(
            '$count',
            style: typography.financialRow.copyWith(
              color: highlighted ? colors.primary : colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingWithdrawalsCard extends StatelessWidget {
  const _PendingWithdrawalsCard({
    required this.pendingWithdrawals,
    required this.currency,
    this.onTap,
  });

  final double? pendingWithdrawals;
  final AppCurrency currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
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
              Icons.schedule_rounded,
              size: AppSpacing.iconSm,
              color: colors.warning,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pending withdrawals', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  AppFormatters.formatCurrency(
                    pendingWithdrawals,
                    currency: currency,
                  ),
                  style: typography.financialRow,
                ),
              ],
            ),
          ),
          _CardArrowChip(onTap: onTap),
        ],
      ),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({required this.latestActivity, this.onViewAllTap});

  final ActivityItem? latestActivity;
  final VoidCallback? onViewAllTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final subtitle = latestActivity == null
        ? 'No recent activity yet'
        : [
            latestActivity!.title,
            if (latestActivity!.amountLabel != null)
              latestActivity!.amountLabel!,
            AppFormatters.formatShortDate(latestActivity!.createdAt),
          ].join(' · ');

    return XfxCard(
      elevated: true,
      onTap: onViewAllTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: colors.accentTintSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
                Text('Recent activity', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  style: typography.bodyMuted,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          XfxLinkAction(label: 'View all', onTap: onViewAllTap),
        ],
      ),
    );
  }
}

class _CardArrowChip extends StatelessWidget {
  const _CardArrowChip({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: Container(
        width: AppSpacing.avatarSm,
        height: AppSpacing.avatarSm,
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: colors.border,
            width: AppSpacing.borderHairline,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.north_east_rounded,
          size: AppSpacing.iconXs,
          color: colors.textPrimary,
        ),
      ),
    );
  }
}
