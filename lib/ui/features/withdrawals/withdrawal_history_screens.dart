import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'withdrawal_formatters.dart';
import 'withdrawals_overview_screen.dart';
import 'withdrawals_view_model.dart';

/// Withdrawal history screen matching `Withdrawal history.png`,
/// `Withdrawal empty.png`, and `Withdrawal no search results.png`.
class WithdrawalHistoryScreen extends StatefulWidget {
  const WithdrawalHistoryScreen({
    super.key,
    this.onCheckEligibility,
    this.onContactSupport,
  });

  final VoidCallback? onCheckEligibility;
  final VoidCallback? onContactSupport;

  @override
  State<WithdrawalHistoryScreen> createState() =>
      _WithdrawalHistoryScreenState();
}

class _WithdrawalHistoryScreenState extends State<WithdrawalHistoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final vm = context.read<WithdrawalsViewModel>();
    _searchController = TextEditingController(
      text: vm.historyFilter.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final colors = context.colors;
    final typography = context.typography;
    final allWithdrawals = vm.withdrawals;
    final filtered = vm.filteredWithdrawals;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(
        context,
        vm,
        colors,
        typography,
        allWithdrawals,
        filtered,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WithdrawalsViewModel vm,
    AppSemanticColors colors,
    AppTypographyExtension typography,
    List<WithdrawalRecord> allWithdrawals,
    List<WithdrawalRecord> filtered,
  ) {
    if (vm.isLoadingWithdrawals && allWithdrawals.isEmpty) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        message: 'Loading withdrawal history...',
      );
    }

    if (vm.withdrawalsError != null && allWithdrawals.isEmpty) {
      final err = vm.withdrawalsError!;
      if (err.kind == AppErrorKind.permissionDenied) {
        return WithdrawalAccessRestrictedView(
          onContactSupport: widget.onContactSupport,
        );
      }
      if (err.kind == AppErrorKind.network ||
          err.kind == AppErrorKind.timeout) {
        return WithdrawalNetworkErrorView(onRetry: vm.retryOverview);
      }
      return WithdrawalServerErrorView(
        onRetry: vm.retryOverview,
        onContactSupport: widget.onContactSupport,
      );
    }

    if (allWithdrawals.isEmpty) {
      return ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('No withdrawals yet', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Eligible withdrawals will appear here.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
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
                      Text(
                        'Clear records, from the start',
                        style: typography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Request eligible profit during the Saturday window or withdraw matured capital.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Check eligibility',
            onPressed:
                widget.onCheckEligibility ?? () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    if (filtered.isEmpty && vm.historyFilter.hasActiveFilters) {
      return ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('No matching withdrawals', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Try another reference or clear your date and status filters.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: AppSpacing.iconBadgeSize,
                  height: AppSpacing.iconBadgeSize,
                  decoration: BoxDecoration(
                    color: colors.infoSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.filter_list_off_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Your wallet balance and eligible funds remain visible.',
                    style: typography.bodyMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Clear filters',
            onPressed: () {
              _searchController.clear();
              vm.clearHistoryFilters();
            },
          ),
          if (widget.onContactSupport != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Help and support',
              variant: XfxButtonVariant.secondary,
              onPressed: widget.onContactSupport,
            ),
          ],
        ],
      );
    }

    final latest = filtered.first;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        _HistorySummaryHeroCard(
          recordCount: filtered.length,
          hasActiveFilters: vm.historyFilter.hasActiveFilters,
          onFilterTap: () => _openFilterSheet(context, vm),
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxCard(
          elevated: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: XfxTextField(
            label: 'Search reference or account',
            controller: _searchController,
            hint: 'e.g. XFX-WD or bank name',
            onChanged: (value) {
              vm.updateHistoryFilter(
                vm.historyFilter.copyWith(searchQuery: value),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...filtered.map(
          (record) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _WithdrawalHistoryTile(
              record: record,
              onTap: () => _openDetails(context, vm, record),
            ),
          ),
        ),
        XfxCard(
          elevated: true,
          onTap: () => _openFilterSheet(context, vm),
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
                  Icons.tune_rounded,
                  size: AppSpacing.iconSm,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Filter history', style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Date · Type · Status · Currency',
                      style: typography.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const _HistoryArrowChip(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(
          label: 'View latest request',
          onPressed: () => _openDetails(context, vm, latest),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  void _openDetails(
    BuildContext context,
    WithdrawalsViewModel vm,
    WithdrawalRecord record,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: WithdrawalDetailsScreen(
            record: record,
            onContactSupport: widget.onContactSupport,
          ),
        ),
      ),
    );
  }

  Future<void> _openFilterSheet(
    BuildContext context,
    WithdrawalsViewModel vm,
  ) async {
    await showXfxBottomSheet<void>(
      context: context,
      title: 'Filter withdrawal history',
      subtitle: 'Refine by type, status, currency, or date range.',
      child: ChangeNotifierProvider.value(
        value: vm,
        child: _WithdrawalFilterSheetContent(
          onClear: () {
            _searchController.clear();
            vm.clearHistoryFilters();
          },
        ),
      ),
    );
  }
}

class _WithdrawalFilterSheetContent extends StatefulWidget {
  const _WithdrawalFilterSheetContent({required this.onClear});

  final VoidCallback onClear;

  @override
  State<_WithdrawalFilterSheetContent> createState() =>
      _WithdrawalFilterSheetContentState();
}

class _WithdrawalFilterSheetContentState
    extends State<_WithdrawalFilterSheetContent> {
  late WithdrawalType? _type;
  late WithdrawalStatus? _status;
  late AppCurrency? _currency;
  late DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    final filter = context.read<WithdrawalsViewModel>().historyFilter;
    _type = filter.type;
    _status = filter.status;
    _currency = filter.currency;
    _dateRange = filter.dateRange;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<WithdrawalsViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Currency', style: typography.inputLabel),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _currency == null,
              selectedColor: colors.infoSurface,
              onSelected: (_) => setState(() => _currency = null),
            ),
            ...AppCurrency.values.map(
              (c) => ChoiceChip(
                label: Text(c.code),
                selected: _currency == c,
                selectedColor: colors.infoSurface,
                onSelected: (_) => setState(() => _currency = c),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Type', style: typography.inputLabel),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _type == null,
              selectedColor: colors.infoSurface,
              onSelected: (_) => setState(() => _type = null),
            ),
            ...WithdrawalType.values.map(
              (t) => ChoiceChip(
                label: Text(WithdrawalFormatters.shortTypeLabel(t)),
                selected: _type == t,
                selectedColor: colors.infoSurface,
                onSelected: (_) => setState(() => _type = t),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Status', style: typography.inputLabel),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _status == null,
              selectedColor: colors.infoSurface,
              onSelected: (_) => setState(() => _status = null),
            ),
            ...WithdrawalStatus.values.map(
              (s) => ChoiceChip(
                label: Text(WithdrawalFormatters.statusLabel(s)),
                selected: _status == s,
                selectedColor: colors.infoSurface,
                onSelected: (_) => setState(() => _status = s),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        XfxNavRow(
          title: 'Date range',
          subtitle: _dateRange == null
              ? 'Any date'
              : '${AppFormatters.formatShortDate(_dateRange!.start)} – ${AppFormatters.formatShortDate(_dateRange!.end)}',
          showDivider: false,
          onTap: () async {
            final picked = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2024),
              lastDate: DateTime.now().add(const Duration(days: 1)),
              initialDateRange: _dateRange,
            );
            if (picked != null && mounted) {
              setState(() => _dateRange = picked);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Apply filters',
          onPressed: () {
            vm.updateHistoryFilter(
              vm.historyFilter.copyWith(
                type: _type,
                clearType: _type == null,
                status: _status,
                clearStatus: _status == null,
                currency: _currency,
                clearCurrency: _currency == null,
                dateRange: _dateRange,
                clearDateRange: _dateRange == null,
              ),
            );
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        XfxButton(
          label: 'Reset filters',
          variant: XfxButtonVariant.secondary,
          onPressed: () {
            widget.onClear();
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

/// Withdrawal details screen matching `Withdrawal details.png`.
class WithdrawalDetailsScreen extends StatelessWidget {
  const WithdrawalDetailsScreen({
    super.key,
    required this.record,
    this.onContactSupport,
  });

  final WithdrawalRecord record;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final colors = context.colors;
    final typography = context.typography;
    final liveRecord = vm.withdrawals.cast<WithdrawalRecord?>().firstWhere(
          (w) => w?.id == record.id,
          orElse: () => record,
        )!;

    final payoutStatusLabel = switch (liveRecord.status) {
      WithdrawalStatus.requested ||
      WithdrawalStatus.underReview ||
      WithdrawalStatus.approved =>
        'Not yet initiated',
      WithdrawalStatus.processing => 'Processing with payout provider',
      WithdrawalStatus.paid =>
        'Paid ${AppFormatters.formatDateTime(liveRecord.paidAt)}',
      WithdrawalStatus.rejected => 'Not approved',
      WithdrawalStatus.failed => 'Payout failed · Under reconciliation',
      WithdrawalStatus.cancelled => 'Cancelled before payout',
    };

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _RecordHeroCard(
            icon: Icons.receipt_long_rounded,
            title: 'Withdrawal details',
            subtitle: WithdrawalFormatters.typeLabel(liveRecord.type),
            amountText: AppFormatters.formatCurrency(
              liveRecord.amount,
              currency: liveRecord.currency,
            ),
            badgeLabel: WithdrawalFormatters.statusLabel(liveRecord.status),
            footnote: liveRecord.reference,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Payout breakdown', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(
                  label: 'Destination',
                  value: liveRecord.destinationSummary,
                ),
                XfxKeyValueRow(
                  label: 'Requested',
                  value: AppFormatters.formatDateTime(liveRecord.requestedAt),
                ),
                XfxKeyValueRow(
                  label: 'Approval history',
                  value: WithdrawalFormatters.timelineSummary(liveRecord),
                ),
                XfxKeyValueRow(
                  label: 'Payout status',
                  value: payoutStatusLabel,
                ),
                XfxKeyValueRow(
                  label: 'Provider reference',
                  value: liveRecord.status == WithdrawalStatus.paid ||
                          liveRecord.status == WithdrawalStatus.processing
                      ? liveRecord.reference
                      : 'Available after payout initiation',
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Approval and payout completion are separate stages.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'View status',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: WithdrawalStatusScreen(
                      record: liveRecord,
                      onContactSupport: onContactSupport,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Withdrawal status screen covering all 8 statuses:
/// `Requested`, `Under Review`, `Approved`, `Processing`, `Paid`,
/// `Rejected`, `Failed`, `Cancelled`.
class WithdrawalStatusScreen extends StatelessWidget {
  const WithdrawalStatusScreen({
    super.key,
    required this.record,
    this.onContactSupport,
  });

  final WithdrawalRecord record;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final colors = context.colors;
    final typography = context.typography;
    final liveRecord = vm.withdrawals.cast<WithdrawalRecord?>().firstWhere(
          (w) => w?.id == record.id,
          orElse: () => record,
        )!;
    final status = liveRecord.status;

    final footerNote = switch (status) {
      WithdrawalStatus.rejected => liveRecord.rejectionReason != null
          ? 'Reason: ${liveRecord.rejectionReason}'
          : 'This request was not approved. Review your payout account details and submit a new request.',
      WithdrawalStatus.failed =>
        'Do not create a duplicate request while reconciliation is in progress. Contact support with the reference.',
      _ => "We'll notify you when the status changes.",
    };

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _RecordHeroCard(
            icon: _statusIcon(status),
            title: WithdrawalFormatters.statusLabel(status),
            subtitle: WithdrawalFormatters.typeLabel(liveRecord.type),
            amountText: AppFormatters.formatCurrency(
              liveRecord.amount,
              currency: liveRecord.currency,
            ),
            badgeLabel: WithdrawalFormatters.statusLabel(status),
            footnote: WithdrawalFormatters.statusSubtitle(status),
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
                        color: _statusSurface(status, colors),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _statusIcon(status),
                        size: AppSpacing.iconSm,
                        color: _statusColor(status, colors),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text('Status timeline', style: typography.cardTitle),
                    ),
                    XfxStatusBadge(
                      label: WithdrawalFormatters.statusLabel(status),
                      tone: WithdrawalFormatters.statusTone(status),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(
                  label: 'Reference',
                  value: liveRecord.reference,
                ),
                XfxKeyValueRow(
                  label: 'Destination',
                  value: liveRecord.destinationSummary,
                ),
                XfxKeyValueRow(
                  label: 'Progress',
                  value: WithdrawalFormatters.timelineSummary(liveRecord),
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(footerNote, style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.xl),
          if (status == WithdrawalStatus.failed)
            XfxButton(
              label: 'Contact support',
              onPressed:
                  onContactSupport ?? () => Navigator.of(context).maybePop(),
            )
          else
            XfxButton(
              label: 'View withdrawal details',
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: vm,
                      child: WithdrawalDetailsScreen(
                        record: liveRecord,
                        onContactSupport: onContactSupport,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _HistorySummaryHeroCard extends StatelessWidget {
  const _HistorySummaryHeroCard({
    required this.recordCount,
    required this.hasActiveFilters,
    required this.onFilterTap,
  });

  final int recordCount;
  final bool hasActiveFilters;
  final VoidCallback onFilterTap;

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
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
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
                  width: AppSpacing.huge * 2.8,
                  height: AppSpacing.huge * 2.8,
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
                  width: AppSpacing.huge * 2.0,
                  height: AppSpacing.huge * 2.0,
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
                    children: [
                      Container(
                        width: AppSpacing.iconBadgeSize,
                        height: AppSpacing.iconBadgeSize,
                        decoration: BoxDecoration(
                          color: colors.heroSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          border: Border.all(
                            color: colors.heroBorder,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: AppSpacing.iconSm,
                          color: colors.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Withdrawal history',
                              style: typography.appBarTitle.copyWith(
                                color: colors.onPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'All currencies are shown separately.',
                              style: typography.caption.copyWith(
                                color: colors.heroTextMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.heroSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: Border.all(
                            color: colors.heroBorder,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                        child: Text(
                          '$recordCount ${recordCount == 1 ? 'request' : 'requests'}',
                          style: typography.captionStrong.copyWith(
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Material(
                        color: colors.transparent,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        child: InkWell(
                          onTap: onFilterTap,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: hasActiveFilters
                                  ? colors.heroAccent
                                  : colors.heroSurface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                              border: hasActiveFilters
                                  ? null
                                  : Border.all(
                                      color: colors.heroBorder,
                                      width: AppSpacing.borderHairline,
                                    ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: AppSpacing.iconXs,
                                  color: hasActiveFilters
                                      ? colors.onHeroAccent
                                      : colors.onPrimary,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  hasActiveFilters ? 'Filtered' : 'Filter',
                                  style: typography.captionStrong.copyWith(
                                    color: hasActiveFilters
                                        ? colors.onHeroAccent
                                        : colors.onPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _WithdrawalHistoryTile extends StatelessWidget {
  const _WithdrawalHistoryTile({
    required this.record,
    required this.onTap,
  });

  final WithdrawalRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: _statusSurface(record.status, colors),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(
              _statusIcon(record.status),
              size: AppSpacing.iconSm,
              color: _statusColor(record.status, colors),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${AppFormatters.formatCurrency(record.amount, currency: record.currency)} · ${WithdrawalFormatters.shortTypeLabel(record.type)}',
                          style: typography.financialRow,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    XfxStatusBadge(
                      label: WithdrawalFormatters.statusLabel(record.status),
                      tone: WithdrawalFormatters.statusTone(record.status),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${AppFormatters.formatDate(record.requestedAt)} · ${record.destinationSummary}',
                  style: typography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  record.reference,
                  style: typography.caption.copyWith(color: colors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const _HistoryArrowChip(),
        ],
      ),
    );
  }
}

class _RecordHeroCard extends StatelessWidget {
  const _RecordHeroCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.badgeLabel,
    required this.footnote,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String amountText;
  final String badgeLabel;
  final String footnote;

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
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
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
                  width: AppSpacing.huge * 3.0,
                  height: AppSpacing.huge * 3.0,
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
                  width: AppSpacing.huge * 2.2,
                  height: AppSpacing.huge * 2.2,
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
                    children: [
                      Container(
                        width: AppSpacing.iconBadgeSize,
                        height: AppSpacing.iconBadgeSize,
                        decoration: BoxDecoration(
                          color: colors.heroSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          border: Border.all(
                            color: colors.heroBorder,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          icon,
                          size: AppSpacing.iconSm,
                          color: colors.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          title,
                          style: typography.cardTitle.copyWith(
                            color: colors.onPrimary,
                          ),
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
                          color: colors.heroAccent,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Text(
                          badgeLabel,
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    subtitle,
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amountText,
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Text(
                      footnote,
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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

class _HistoryArrowChip extends StatelessWidget {
  const _HistoryArrowChip();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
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
    );
  }
}

IconData _statusIcon(WithdrawalStatus status) {
  return switch (status) {
    WithdrawalStatus.paid => Icons.check_circle_outline_rounded,
    WithdrawalStatus.failed ||
    WithdrawalStatus.rejected =>
      Icons.error_outline_rounded,
    WithdrawalStatus.cancelled => Icons.cancel_outlined,
    WithdrawalStatus.processing ||
    WithdrawalStatus.approved =>
      Icons.sync_rounded,
    WithdrawalStatus.requested ||
    WithdrawalStatus.underReview =>
      Icons.schedule_rounded,
  };
}

Color _statusSurface(WithdrawalStatus status, AppSemanticColors colors) {
  return switch (status) {
    WithdrawalStatus.paid => colors.successSurface,
    WithdrawalStatus.failed ||
    WithdrawalStatus.rejected =>
      colors.errorSurface,
    WithdrawalStatus.cancelled => colors.surface,
    WithdrawalStatus.processing ||
    WithdrawalStatus.approved =>
      colors.accentTintSurface,
    WithdrawalStatus.requested ||
    WithdrawalStatus.underReview =>
      colors.warningSurface,
  };
}

Color _statusColor(WithdrawalStatus status, AppSemanticColors colors) {
  return switch (status) {
    WithdrawalStatus.paid => colors.success,
    WithdrawalStatus.failed || WithdrawalStatus.rejected => colors.error,
    WithdrawalStatus.cancelled => colors.textSecondary,
    WithdrawalStatus.processing || WithdrawalStatus.approved => colors.primary,
    WithdrawalStatus.requested ||
    WithdrawalStatus.underReview =>
      colors.warning,
  };
}
