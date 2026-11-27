import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'dashboard_view_model.dart';
import 'widgets/dashboard_financial_overview.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_performance_section.dart';
import 'widgets/dashboard_state_views.dart';

/// Main Investor Home / Dashboard screen.
///
/// Renders loading, error (offline, permission denied, server), new-account
/// onboarding, and live financial overview states strictly from backend data.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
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
  @override
  void initState() {
    super.initState();
    widget.viewModel.start();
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
              onViewLastOverview:
                  vm.hasCachedOverview ? vm.viewLastOverview : null,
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
                  widget.onNavigateToPackages ?? widget.onNavigateToInvest ?? () {},
              onReturnHome: vm.dismissNewAccountOnboarding,
            ),
          );
        }

        return XfxScaffold(
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: vm.refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DashboardHeader(
                    greeting: vm.greetingFor(DateTime.now()),
                    initials: vm.userInitials,
                    unreadNotificationsCount: vm.unreadNotificationsCount,
                    onNotificationsTap: widget.onNavigateToNotifications,
                    onProfileTap: widget.onNavigateToProfile,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DashboardFinancialOverview(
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
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  DashboardPerformanceSection(
                    selectedRange: vm.selectedRange,
                    onRangeChanged: vm.setPerformanceRange,
                    points: vm.performanceChartPoints,
                    selectedCurrency: vm.selectedCurrency,
                    dateRangeLabel: vm.performanceDateRangeLabel,
                    onViewTap: widget.onNavigateToPerformance,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _InvestmentSummaryRow(
                    activeCount: vm.activeInvestmentsCount,
                    maturedCount: vm.maturedInvestmentsCount,
                    nextMaturityDate: vm.nextMaturityDate,
                    onViewTap: widget.onNavigateToInvestments,
                  ),
                  XfxKeyValueRow(
                    label: 'Pending withdrawals',
                    value: AppFormatters.formatCurrency(
                      vm.pendingWithdrawals,
                      currency: vm.selectedCurrency,
                    ),
                    onTap: widget.onNavigateToWithdraw,
                  ),
                  _RecentActivityRow(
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

class _InvestmentSummaryRow extends StatelessWidget {
  const _InvestmentSummaryRow({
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

    final subtitle = nextMaturityDate != null
        ? 'Next maturity · ${AppFormatters.formatDate(nextMaturityDate)}'
        : 'No active investments';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: AppSpacing.listItemPadding,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$activeCount active · $maturedCount matured',
                      style: typography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(subtitle, style: typography.bodyMuted),
                  ],
                ),
              ),
              XfxLinkAction(
                label: 'View',
                muted: true,
                onTap: onViewTap,
              ),
            ],
          ),
        ),
        Divider(color: colors.border, height: AppSpacing.borderHairline),
      ],
    );
  }
}

class _RecentActivityRow extends StatelessWidget {
  const _RecentActivityRow({
    required this.latestActivity,
    this.onViewAllTap,
  });

  final ActivityItem? latestActivity;
  final VoidCallback? onViewAllTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    final subtitle = latestActivity == null
        ? 'No recent activity yet'
        : [
            latestActivity!.title,
            if (latestActivity!.amountLabel != null)
              latestActivity!.amountLabel!,
            AppFormatters.formatShortDate(latestActivity!.createdAt),
          ].join(' · ');

    return Padding(
      padding: AppSpacing.listItemPadding,
      child: Row(
        children: [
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
          XfxLinkAction(
            label: 'View all',
            muted: true,
            onTap: onViewAllTap,
          ),
        ],
      ),
    );
  }
}
