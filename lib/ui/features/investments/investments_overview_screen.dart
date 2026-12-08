import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'create_investment_flow.dart';
import 'investment_details_screen.dart';
import 'investment_maturity_screens.dart';
import 'investments_view_model.dart';

class InvestmentsOverviewScreen extends StatelessWidget {
  const InvestmentsOverviewScreen({
    super.key,
    this.onNavigateToSubscription,
    this.onNavigateToWalletDeposit,
    this.onNavigateToCapitalWithdrawal,
  });

  final VoidCallback? onNavigateToSubscription;
  final VoidCallback? onNavigateToWalletDeposit;
  final void Function(InvestmentRecord investment)?
  onNavigateToCapitalWithdrawal;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;

    final title = switch (vm.selectedTab) {
      InvestmentsTab.active => 'Investments',
      InvestmentsTab.matured => 'Matured investments',
      InvestmentsTab.history => 'Investment history',
    };

    if (vm.isLoading || vm.error != null) {
      return XfxScaffold(
        appBar: XfxAppBar(title: title, showBack: false),
        body: RefreshIndicator(
          color: colors.primary,
          onRefresh: () async => vm.refresh(),
          child: _buildStateBody(vm),
        ),
      );
    }

    return XfxScaffold(
      backgroundColor: colors.surface,
      body: RefreshIndicator(
        color: colors.primary,
        onRefresh: () async => vm.refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSpacing.screenPadding,
          children: [
            _InvestmentsHeroCard(
              title: title,
              vm: vm,
              onCreateInvestment: () => _openCreateFlow(context, vm),
              onOpenSettlement: vm.maturedInvestments.isNotEmpty
                  ? () => _openSettlement(
                      context,
                      vm,
                      vm.maturedInvestments.first,
                    )
                  : null,
              onOpenFilterSheet: () => _showFilterSheet(context, vm),
            ),
            const SizedBox(height: AppSpacing.lg),
            _InvestmentMetricsRow(
              vm: vm,
              onAllocatedTap: () => vm.setTab(InvestmentsTab.active),
              onMaturedTap: () => vm.setTab(InvestmentsTab.matured),
            ),
            const SizedBox(height: AppSpacing.lg),
            _PillSegmentedTabs(
              selectedTab: vm.selectedTab,
              activeCount: vm.activeInvestments.length,
              maturedCount: vm.maturedInvestments.length,
              onChanged: vm.setTab,
            ),
            const SizedBox(height: AppSpacing.lg),
            switch (vm.selectedTab) {
              InvestmentsTab.active => _ActiveInvestmentsTab(
                vm: vm,
                onCreateInvestment: () => _openCreateFlow(context, vm),
                onOpenDetails: (inv) => _openDetails(context, inv),
              ),
              InvestmentsTab.matured => _MaturedInvestmentsTab(
                vm: vm,
                onOpenSettlement: (inv) => _openSettlement(context, vm, inv),
                onOpenDetails: (inv) => _openDetails(context, inv),
              ),
              InvestmentsTab.history => _HistoryInvestmentsTab(
                vm: vm,
                onOpenDetails: (inv) => _openDetails(context, inv),
                onOpenFilterSheet: () => _showFilterSheet(context, vm),
              ),
            },
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildStateBody(InvestmentsViewModel vm) {
    if (vm.isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          XfxStateView(
            kind: XfxStateKind.loading,
            title: 'Loading investment records',
            message:
                'Retrieving capital, equity, maturity dates and approved performance records...',
            actionLabel: 'Refresh',
            onAction: vm.refresh,
          ),
        ],
      );
    }

    final err = vm.error!;
    if (err.kind == AppErrorKind.network || err.kind == AppErrorKind.timeout) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          XfxStateView(
            kind: XfxStateKind.networkError,
            title: "Couldn't refresh investments",
            message:
                'Reconnect to view the latest reported equity and maturity status. Your investment records are unchanged.',
            actionLabel: 'Retry',
            onAction: vm.refresh,
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screenPadding,
      children: [XfxStateView.fromException(err, onRetry: vm.refresh)],
    );
  }

  void _openCreateFlow(BuildContext context, InvestmentsViewModel vm) {
    vm.startCreateFlow(currency: vm.selectedCurrency);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: CreateInvestmentFlowScreen(
            onNavigateToSubscription: onNavigateToSubscription,
            onNavigateToWalletDeposit: onNavigateToWalletDeposit,
            onOpenDetails: (inv) => _openDetails(context, inv),
          ),
        ),
      ),
    );
  }

  void _openDetails(BuildContext context, InvestmentRecord investment) {
    final vm = context.read<InvestmentsViewModel>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: InvestmentDetailsScreen(
            investmentId: investment.id,
            initialInvestment: investment,
            onNavigateToSubscription: onNavigateToSubscription,
            onNavigateToWalletDeposit: onNavigateToWalletDeposit,
            onNavigateToCapitalWithdrawal: onNavigateToCapitalWithdrawal,
          ),
        ),
      ),
    );
  }

  void _openSettlement(
    BuildContext context,
    InvestmentsViewModel vm,
    InvestmentRecord investment,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: CapitalSettlementScreen(
            investment: investment,
            onWithdrawCapital: onNavigateToCapitalWithdrawal != null
                ? () => onNavigateToCapitalWithdrawal!(investment)
                : null,
            onNavigateToSubscription: onNavigateToSubscription,
            onNavigateToWalletDeposit: onNavigateToWalletDeposit,
          ),
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context, InvestmentsViewModel vm) {
    InvestmentStatus? selectedStatus = vm.statusFilter;
    String? selectedPackageId = vm.packageFilterId;

    showXfxBottomSheet<void>(
      context: context,
      title: 'Filter investments',
      subtitle: 'Narrow your investment history by status or package.',
      child: StatefulBuilder(
        builder: (ctx, setModalState) {
          final typography = ctx.typography;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status', style: typography.inputLabel),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _FilterChipButton(
                    label: 'All',
                    selected: selectedStatus == null,
                    onTap: () => setModalState(() => selectedStatus = null),
                  ),
                  ...InvestmentStatus.values.map(
                    (s) => _FilterChipButton(
                      label: investmentStatusLabel(s),
                      selected: selectedStatus == s,
                      onTap: () => setModalState(() => selectedStatus = s),
                    ),
                  ),
                ],
              ),
              if (vm.packages.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text('Package', style: typography.inputLabel),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _FilterChipButton(
                      label: 'All packages',
                      selected: selectedPackageId == null,
                      onTap: () =>
                          setModalState(() => selectedPackageId = null),
                    ),
                    ...vm.packages.map(
                      (p) => _FilterChipButton(
                        label: p.name,
                        selected: selectedPackageId == p.id,
                        onTap: () =>
                            setModalState(() => selectedPackageId = p.id),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Apply filters',
                onPressed: () {
                  vm.applyHistoryFilters(
                    status: selectedStatus,
                    packageId: selectedPackageId,
                  );
                  Navigator.of(ctx).pop();
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              XfxButton(
                label: 'Clear filters',
                variant: XfxButtonVariant.secondary,
                onPressed: () {
                  vm.clearHistoryFilters();
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InvestmentsHeroCard extends StatelessWidget {
  const _InvestmentsHeroCard({
    required this.title,
    required this.vm,
    required this.onCreateInvestment,
    required this.onOpenFilterSheet,
    this.onOpenSettlement,
  });

  final String title;
  final InvestmentsViewModel vm;
  final VoidCallback onCreateInvestment;
  final VoidCallback onOpenFilterSheet;
  final VoidCallback? onOpenSettlement;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isMaturedTab = vm.selectedTab == InvestmentsTab.matured;

    final metricLabel = isMaturedTab
        ? 'Eligible matured capital'
        : 'Current investment equity';
    final metricAmount = isMaturedTab
        ? AppFormatters.formatCurrency(
            vm.eligibleMaturedCapital,
            currency: vm.selectedCurrency,
            decimalDigits: 0,
          )
        : AppFormatters.formatCurrency(
            vm.currentEquity,
            currency: vm.selectedCurrency,
            decimalDigits: 0,
          );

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
                          title,
                          style: typography.appBarTitle.copyWith(
                            color: colors.onPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _HeroCurrencyToggle(
                        selectedCurrency: vm.selectedCurrency,
                        onCurrencyChanged: vm.setCurrency,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    metricLabel,
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      metricAmount,
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (isMaturedTab)
                    _HeroSummaryChip(
                      icon: Icons.event_available_rounded,
                      label:
                          '${vm.maturedInvestments.length} matured ${vm.maturedInvestments.length == 1 ? 'record' : 'records'} · ${vm.selectedCurrency.code}',
                    )
                  else
                    _HeroProfitLossChip(
                      reportedProfitLoss: vm.reportedProfitLoss,
                      currency: vm.selectedCurrency,
                    ),
                  const SizedBox(height: AppSpacing.xl),
                  _buildHeroActions(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroActions() {
    if (vm.selectedTab == InvestmentsTab.matured && onOpenSettlement != null) {
      return Row(
        children: [
          Expanded(
            child: _HeroActionPill(
              label: 'View settlement',
              icon: Icons.account_balance_wallet_outlined,
              emphasized: true,
              onTap: onOpenSettlement,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _HeroActionPill(
              label: 'Create investment',
              icon: Icons.add_rounded,
              onTap: onCreateInvestment,
            ),
          ),
        ],
      );
    }

    if (vm.selectedTab == InvestmentsTab.history) {
      return Row(
        children: [
          Expanded(
            child: _HeroActionPill(
              label: 'Create investment',
              icon: Icons.add_rounded,
              emphasized: true,
              onTap: onCreateInvestment,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _HeroActionPill(
              label: vm.hasActiveFilters ? 'Filtered' : 'Filter',
              icon: Icons.tune_rounded,
              onTap: onOpenFilterSheet,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _HeroActionPill(
            label: 'Create investment',
            icon: Icons.add_rounded,
            emphasized: true,
            onTap: onCreateInvestment,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _HeroActionPill(
            label: vm.maturedInvestments.isNotEmpty ? 'Matured' : 'History',
            icon: vm.maturedInvestments.isNotEmpty
                ? Icons.event_available_rounded
                : Icons.history_rounded,
            onTap: () => vm.setTab(
              vm.maturedInvestments.isNotEmpty
                  ? InvestmentsTab.matured
                  : InvestmentsTab.history,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroCurrencyToggle extends StatelessWidget {
  const _HeroCurrencyToggle({
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: colors.heroBorder,
          width: AppSpacing.borderHairline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: AppCurrency.values.map((currency) {
          final isSelected = currency == selectedCurrency;
          return GestureDetector(
            onTap: () => onCurrencyChanged(currency),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isSelected ? colors.heroAccent : colors.transparent,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                currency.code,
                style: typography.captionStrong.copyWith(
                  color: isSelected ? colors.onHeroAccent : colors.onPrimary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _HeroProfitLossChip extends StatelessWidget {
  const _HeroProfitLossChip({
    required this.reportedProfitLoss,
    required this.currency,
  });

  final double? reportedProfitLoss;
  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (reportedProfitLoss == null) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.heroSurface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
        child: Text(
          'Reported P&L unavailable',
          style: typography.caption.copyWith(color: colors.heroTextMuted),
        ),
      );
    }

    final value = reportedProfitLoss!;
    final icon = value > 0
        ? Icons.north_east_rounded
        : value < 0
        ? Icons.south_east_rounded
        : Icons.remove_rounded;
    final accentColor = value > 0
        ? colors.heroAccent
        : value < 0
        ? colors.errorSurface
        : colors.heroTextMuted;

    final formatted = AppFormatters.formatCurrency(
      value,
      currency: currency,
      decimalDigits: 0,
      showPlusSign: true,
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSpacing.iconXs, color: accentColor),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              '$formatted platform-reported P&L',
              style: typography.captionStrong.copyWith(color: accentColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSummaryChip extends StatelessWidget {
  const _HeroSummaryChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSpacing.iconXs, color: colors.heroAccent),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: typography.captionStrong.copyWith(
                color: colors.heroTextMuted,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroActionPill extends StatelessWidget {
  const _HeroActionPill({
    required this.label,
    required this.icon,
    this.emphasized = false,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool emphasized;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bg = emphasized ? colors.heroAccent : colors.heroSurface;
    final fg = emphasized ? colors.onHeroAccent : colors.onPrimary;

    return Material(
      color: colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Container(
          height: AppSpacing.heroButtonHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: emphasized
                ? null
                : Border.all(
                    color: colors.heroBorder,
                    width: AppSpacing.borderHairline,
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: AppSpacing.iconXs, color: fg),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: typography.buttonCompact.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InvestmentMetricsRow extends StatelessWidget {
  const _InvestmentMetricsRow({
    required this.vm,
    required this.onAllocatedTap,
    required this.onMaturedTap,
  });

  final InvestmentsViewModel vm;
  final VoidCallback onAllocatedTap;
  final VoidCallback onMaturedTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Expanded(
          child: _MetricStatCard(
            icon: Icons.savings_outlined,
            label: 'Total allocated capital',
            value: AppFormatters.formatCurrency(
              vm.totalAllocatedCapital,
              currency: vm.selectedCurrency,
              decimalDigits: 0,
            ),
            subtitle:
                '${vm.activeInvestments.length} active ${vm.activeInvestments.length == 1 ? 'record' : 'records'}',
            accentColor: colors.primary,
            onTap: onAllocatedTap,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _MetricStatCard(
            icon: Icons.event_available_rounded,
            label: 'Eligible matured',
            value: AppFormatters.formatCurrency(
              vm.eligibleMaturedCapital,
              currency: vm.selectedCurrency,
              decimalDigits: 0,
            ),
            subtitle:
                '${vm.maturedInvestments.length} matured ${vm.maturedInvestments.length == 1 ? 'record' : 'records'}',
            accentColor: colors.success,
            onTap: onMaturedTap,
          ),
        ),
      ],
    );
  }
}

class _MetricStatCard extends StatelessWidget {
  const _MetricStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accentColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: colors.accentTintSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: AppSpacing.iconSm, color: accentColor),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: typography.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: typography.financialRow),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: typography.caption.copyWith(color: colors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _PillSegmentedTabs extends StatelessWidget {
  const _PillSegmentedTabs({
    required this.selectedTab,
    required this.activeCount,
    required this.maturedCount,
    required this.onChanged,
  });

  final InvestmentsTab selectedTab;
  final int activeCount;
  final int maturedCount;
  final ValueChanged<InvestmentsTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: colors.border,
          width: AppSpacing.borderHairline,
        ),
      ),
      child: Row(
        children: InvestmentsTab.values.map((tab) {
          final isSelected = tab == selectedTab;
          final label = switch (tab) {
            InvestmentsTab.active => 'Active · $activeCount',
            InvestmentsTab.matured => 'Matured · $maturedCount',
            InvestmentsTab.history => 'History',
          };

          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(tab),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colors.surfaceElevated
                      : colors.transparent,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: colors.cardShadow,
                            blurRadius: AppSpacing.sm,
                            offset: const Offset(0, AppSpacing.xxs),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: isSelected
                      ? typography.tabLabelActive
                      : typography.tabLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ActiveInvestmentsTab extends StatelessWidget {
  const _ActiveInvestmentsTab({
    required this.vm,
    required this.onCreateInvestment,
    required this.onOpenDetails,
  });

  final InvestmentsViewModel vm;
  final VoidCallback onCreateInvestment;
  final void Function(InvestmentRecord investment) onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final active = vm.activeInvestments;

    if (active.isEmpty) {
      return XfxCard(
        elevated: true,
        padding: const EdgeInsets.all(AppSpacing.xl),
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
                  child: Text(
                    'No active investments',
                    style: typography.sectionTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const XfxBanner(
              variant: XfxBannerVariant.neutral,
              message:
                  'Your available wallet balance is separate from investment capital. Select a subscribed package to begin a new investment.',
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxButton(
              label: 'Create investment',
              onPressed: onCreateInvestment,
            ),
            const SizedBox(height: AppSpacing.sm),
            XfxButton(
              label: 'View investments',
              variant: XfxButtonVariant.secondary,
              onPressed: () => vm.setTab(InvestmentsTab.history),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Active allocations', style: typography.sectionTitle),
            Text(
              '${active.length} ${active.length == 1 ? 'position' : 'positions'}',
              style: typography.caption,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ...active.map(
          (inv) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _InvestmentRecordCard(
              icon: Icons.trending_up_rounded,
              title: inv.packageName,
              reference: inv.reference,
              subtitle:
                  '${AppFormatters.formatCurrency(inv.initialCapital, currency: inv.currency, decimalDigits: 0)} capital · Matures ${AppFormatters.formatDate(inv.maturityDate)}',
              amountLabel: AppFormatters.formatCurrency(
                inv.currentEquity,
                currency: inv.currency,
                decimalDigits: 0,
              ),
              amountCaption:
                  '${AppFormatters.formatCurrency(inv.reportedProfitLoss, currency: inv.currency, decimalDigits: 0, showPlusSign: true)} P&L',
              amountCaptionColor: inv.reportedProfitLoss >= 0
                  ? colors.success
                  : colors.error,
              status: inv.status,
              onTap: () => onOpenDetails(inv),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        XfxCard(
          elevated: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Explore other records', style: typography.cardTitle),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'View matured investments',
                variant: XfxButtonVariant.secondary,
                onPressed: () => vm.setTab(InvestmentsTab.matured),
              ),
              const SizedBox(height: AppSpacing.sm),
              XfxButton(
                label: 'Investment history',
                variant: XfxButtonVariant.secondary,
                onPressed: () => vm.setTab(InvestmentsTab.history),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MaturedInvestmentsTab extends StatelessWidget {
  const _MaturedInvestmentsTab({
    required this.vm,
    required this.onOpenSettlement,
    required this.onOpenDetails,
  });

  final InvestmentsViewModel vm;
  final void Function(InvestmentRecord investment) onOpenSettlement;
  final void Function(InvestmentRecord investment) onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final matured = vm.maturedInvestments;

    if (matured.isEmpty) {
      return XfxCard(
        elevated: true,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: XfxStateView(
          kind: XfxStateKind.empty,
          title: 'No matured investments',
          message:
              'Matured investments and capital settlement details will appear here once an investment reaches maturity.',
          actionLabel: 'View active investments',
          onAction: () => vm.setTab(InvestmentsTab.active),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Matured allocations', style: typography.sectionTitle),
            Text(
              '${matured.length} ${matured.length == 1 ? 'position' : 'positions'}',
              style: typography.caption,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ...matured.map(
          (inv) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _InvestmentRecordCard(
              icon: Icons.event_available_rounded,
              title: inv.packageName,
              reference: inv.reference,
              subtitle:
                  'Maturity reached · ${AppFormatters.formatDate(inv.maturityDate)}',
              amountLabel: AppFormatters.formatCurrency(
                inv.eligibleCapitalRemaining,
                currency: inv.currency,
                decimalDigits: 0,
              ),
              amountCaption: 'Eligible capital',
              status: inv.status,
              onTap: () => onOpenDetails(inv),
            ),
          ),
        ),
        const XfxBanner(
          variant: XfxBannerVariant.neutral,
          message:
              'Matured capital is separate from reported profit. Review settlement before requesting a withdrawal.',
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'View settlement',
          onPressed: () => onOpenSettlement(matured.first),
        ),
      ],
    );
  }
}

class _HistoryInvestmentsTab extends StatelessWidget {
  const _HistoryInvestmentsTab({
    required this.vm,
    required this.onOpenDetails,
    required this.onOpenFilterSheet,
  });

  final InvestmentsViewModel vm;
  final void Function(InvestmentRecord investment) onOpenDetails;
  final VoidCallback onOpenFilterSheet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final history = vm.filteredHistoryInvestments;

    if (vm.currencyInvestments.isEmpty) {
      return XfxCard(
        elevated: true,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: XfxStateView(
          kind: XfxStateKind.empty,
          title: 'No investment history',
          message:
              'Your completed, matured, and active investments will appear here.',
          actionLabel: 'View active investments',
          onAction: () => vm.setTab(InvestmentsTab.active),
        ),
      );
    }

    if (history.isEmpty && vm.hasActiveFilters) {
      return XfxCard(
        elevated: true,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: XfxStateView(
          kind: XfxStateKind.noResults,
          title: 'No matching investments',
          message: 'Try another date range, package or investment status.',
          actionLabel: 'Clear filters',
          onAction: vm.clearHistoryFilters,
          secondaryActionLabel: 'View investments',
          onSecondaryAction: () => vm.setTab(InvestmentsTab.active),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('All records', style: typography.sectionTitle),
            InkWell(
              onTap: onOpenFilterSheet,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: vm.hasActiveFilters
                      ? colors.accentTintSurface
                      : colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  border: Border.all(
                    color: vm.hasActiveFilters ? colors.primary : colors.border,
                    width: AppSpacing.borderHairline,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: AppSpacing.iconXs,
                      color: vm.hasActiveFilters
                          ? colors.primary
                          : colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      vm.hasActiveFilters ? 'Filtered' : 'Filter',
                      style: typography.captionStrong.copyWith(
                        color: vm.hasActiveFilters
                            ? colors.primary
                            : colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ...history.map(
          (inv) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _InvestmentRecordCard(
              icon: Icons.receipt_long_rounded,
              title: inv.packageName,
              reference: inv.reference,
              subtitle:
                  '${AppFormatters.formatDate(inv.startDate)} – ${AppFormatters.formatDate(inv.maturityDate)}',
              amountLabel: AppFormatters.formatCurrency(
                inv.initialCapital,
                currency: inv.currency,
                decimalDigits: 0,
              ),
              amountCaption: 'Initial capital',
              status: inv.status,
              onTap: () => onOpenDetails(inv),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        XfxButton(
          label: vm.hasActiveFilters
              ? 'Filter status and date (Active)'
              : 'Filter status and date',
          variant: XfxButtonVariant.secondary,
          onPressed: onOpenFilterSheet,
        ),
      ],
    );
  }
}

class _InvestmentRecordCard extends StatelessWidget {
  const _InvestmentRecordCard({
    required this.icon,
    required this.title,
    required this.reference,
    required this.subtitle,
    required this.amountLabel,
    required this.amountCaption,
    required this.status,
    this.amountCaptionColor,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String reference;
  final String subtitle;
  final String amountLabel;
  final String amountCaption;
  final Color? amountCaptionColor;
  final InvestmentStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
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
                  icon,
                  size: AppSpacing.iconSm,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: typography.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      reference,
                      style: typography.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _CardArrowChip(onTap: onTap),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(color: colors.border, height: AppSpacing.borderHairline),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XfxStatusBadge(
                      label: investmentStatusLabel(status),
                      tone: investmentStatusTone(status),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      subtitle,
                      style: typography.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(amountLabel, style: typography.financialRow),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    amountCaption,
                    style: typography.caption.copyWith(
                      color: amountCaptionColor ?? colors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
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

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return XfxChoiceChip(label: label, selected: selected, onTap: onTap);
  }
}

String investmentStatusLabel(InvestmentStatus status) {
  return switch (status) {
    InvestmentStatus.pending => 'Pending',
    InvestmentStatus.active => 'Active',
    InvestmentStatus.matured => 'Matured',
    InvestmentStatus.withdrawalRequested => 'Withdrawal requested',
    InvestmentStatus.partiallyWithdrawn => 'Partially withdrawn',
    InvestmentStatus.completed => 'Completed',
    InvestmentStatus.cancelled => 'Cancelled',
    InvestmentStatus.suspended => 'Suspended',
  };
}

XfxBadgeTone investmentStatusTone(InvestmentStatus status) {
  return switch (status) {
    InvestmentStatus.active => XfxBadgeTone.success,
    InvestmentStatus.matured ||
    InvestmentStatus.partiallyWithdrawn => XfxBadgeTone.primary,
    InvestmentStatus.pending ||
    InvestmentStatus.withdrawalRequested => XfxBadgeTone.warning,
    InvestmentStatus.cancelled ||
    InvestmentStatus.suspended => XfxBadgeTone.error,
    InvestmentStatus.completed => XfxBadgeTone.neutral,
  };
}
