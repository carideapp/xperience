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
  final void Function(InvestmentRecord investment)? onNavigateToCapitalWithdrawal;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;

    final title = switch (vm.selectedTab) {
      InvestmentsTab.active => 'Investments',
      InvestmentsTab.matured => 'Matured investments',
      InvestmentsTab.history => 'Investment history',
    };

    return XfxScaffold(
      appBar: XfxAppBar(
        title: title,
        showBack: false,
        actions: [
          _CurrencyToggleChip(
            selected: vm.selectedCurrency,
            onChanged: vm.setCurrency,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: colors.primary,
        onRefresh: () async => vm.refresh(),
        child: _buildBody(context, vm),
      ),
    );
  }

  Widget _buildBody(BuildContext context, InvestmentsViewModel vm) {
    if (vm.isLoading) {
      return ListView(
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

    if (vm.error != null) {
      final err = vm.error!;
      if (err.kind == AppErrorKind.network ||
          err.kind == AppErrorKind.timeout) {
        return ListView(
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
        padding: AppSpacing.screenPadding,
        children: [
          XfxStateView.fromException(err, onRetry: vm.refresh),
        ],
      );
    }

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        XfxSegmentedTabs<InvestmentsTab>(
          items: InvestmentsTab.values,
          selected: vm.selectedTab,
          labelBuilder: (tab) => switch (tab) {
            InvestmentsTab.active => 'Active · ${vm.activeInvestments.length}',
            InvestmentsTab.matured =>
              'Matured · ${vm.maturedInvestments.length}',
            InvestmentsTab.history => 'History',
          },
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
      ],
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
          final colors = ctx.colors;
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
              Divider(color: colors.border, height: 1),
            ],
          );
        },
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No active investments', style: typography.sectionTitle),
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
      );
    }

    final pnl = vm.reportedProfitLoss;
    final pnlColor = pnl == null
        ? colors.textSecondary
        : (pnl >= 0 ? colors.success : colors.error);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Current investment equity', style: typography.bodyMuted),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppFormatters.formatCurrency(
            vm.currentEquity,
            currency: vm.selectedCurrency,
            decimalDigits: 0,
          ),
          style: typography.financialHero,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          pnl == null
              ? 'Reported P&L unavailable'
              : '${AppFormatters.formatCurrency(pnl, currency: vm.selectedCurrency, decimalDigits: 0, showPlusSign: true)} platform-reported P&L',
          style: typography.bodyMuted.copyWith(color: pnlColor),
        ),
        const SizedBox(height: AppSpacing.md),
        XfxKeyValueRow(
          label: 'Total allocated capital',
          value: AppFormatters.formatCurrency(
            vm.totalAllocatedCapital,
            currency: vm.selectedCurrency,
            decimalDigits: 0,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Create investment',
          onPressed: onCreateInvestment,
        ),
        const SizedBox(height: AppSpacing.lg),
        ...active.map(
          (inv) => XfxKeyValueRow(
            label: '${inv.packageName} · ${inv.reference}',
            subtitle:
                '${AppFormatters.formatCurrency(inv.initialCapital, currency: inv.currency, decimalDigits: 0)} capital · Matures ${AppFormatters.formatDate(inv.maturityDate)}',
            value: AppFormatters.formatCurrency(
              inv.currentEquity,
              currency: inv.currency,
              decimalDigits: 0,
            ),
            onTap: () => onOpenDetails(inv),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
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
      return XfxStateView(
        kind: XfxStateKind.empty,
        title: 'No matured investments',
        message:
            'Matured investments and capital settlement details will appear here once an investment reaches maturity.',
        actionLabel: 'View active investments',
        onAction: () => vm.setTab(InvestmentsTab.active),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Eligible matured capital', style: typography.bodyMuted),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppFormatters.formatCurrency(
            vm.eligibleMaturedCapital,
            currency: vm.selectedCurrency,
            decimalDigits: 0,
          ),
          style: typography.financialHero,
        ),
        const SizedBox(height: AppSpacing.lg),
        ...matured.map(
          (inv) => XfxKeyValueRow(
            label: '${inv.packageName} · ${inv.reference}',
            subtitle:
                'Maturity reached · ${AppFormatters.formatDate(inv.maturityDate)}',
            value: investmentStatusLabel(inv.status),
            onTap: () => onOpenDetails(inv),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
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
    final history = vm.filteredHistoryInvestments;

    if (vm.currencyInvestments.isEmpty) {
      return XfxStateView(
        kind: XfxStateKind.empty,
        title: 'No investment history',
        message: 'Your completed, matured, and active investments will appear here.',
        actionLabel: 'View active investments',
        onAction: () => vm.setTab(InvestmentsTab.active),
      );
    }

    if (history.isEmpty && vm.hasActiveFilters) {
      return XfxStateView(
        kind: XfxStateKind.noResults,
        title: 'No matching investments',
        message: 'Try another date range, package or investment status.',
        actionLabel: 'Clear filters',
        onAction: vm.clearHistoryFilters,
        secondaryActionLabel: 'View investments',
        onSecondaryAction: () => vm.setTab(InvestmentsTab.active),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...history.map(
          (inv) => XfxKeyValueRow(
            label: inv.reference,
            subtitle:
                '${AppFormatters.formatCurrency(inv.initialCapital, currency: inv.currency, decimalDigits: 0)} · ${AppFormatters.formatDate(inv.startDate)} – ${AppFormatters.formatDate(inv.maturityDate)}',
            value: investmentStatusLabel(inv.status),
            onTap: () => onOpenDetails(inv),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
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

class _CurrencyToggleChip extends StatelessWidget {
  const _CurrencyToggleChip({
    required this.selected,
    required this.onChanged,
  });

  final AppCurrency selected;
  final ValueChanged<AppCurrency> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: AppCurrency.values.map((c) {
          final isSelected = c == selected;
          return InkWell(
            onTap: () => onChanged(c),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isSelected ? colors.background : colors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                c.code,
                style: typography.caption.copyWith(
                  color: isSelected ? colors.primary : colors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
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
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.infoSurface : colors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(
            color: selected ? colors.primary : colors.border,
            width: AppSpacing.borderHairline,
          ),
        ),
        child: Text(
          label,
          style: typography.caption.copyWith(
            color: selected ? colors.primary : colors.textPrimary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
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
    InvestmentStatus.partiallyWithdrawn =>
      XfxBadgeTone.primary,
    InvestmentStatus.pending ||
    InvestmentStatus.withdrawalRequested =>
      XfxBadgeTone.warning,
    InvestmentStatus.cancelled ||
    InvestmentStatus.suspended =>
      XfxBadgeTone.error,
    InvestmentStatus.completed => XfxBadgeTone.neutral,
  };
}
