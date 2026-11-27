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
    final typography = context.typography;
    final allWithdrawals = vm.withdrawals;
    final filtered = vm.filteredWithdrawals;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(context, vm, typography, allWithdrawals, filtered),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WithdrawalsViewModel vm,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Clear records, from the start', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Request eligible profit during the Saturday window or withdraw matured capital.',
                  style: typography.bodyMuted,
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
            child: Text(
              'Your wallet balance and eligible funds remain visible.',
              style: typography.bodyMuted,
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
        Text('Withdrawal history', style: typography.pageTitle),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'All currencies are shown separately.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.md),
        XfxTextField(
          label: 'Search reference or account',
          controller: _searchController,
          hint: 'e.g. XFX-WD or bank name',
          onChanged: (value) {
            vm.updateHistoryFilter(
              vm.historyFilter.copyWith(searchQuery: value),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ...filtered.map(
          (record) => XfxNavRow(
            title:
                '${AppFormatters.formatCurrency(record.amount, currency: record.currency)} · ${WithdrawalFormatters.shortTypeLabel(record.type)}',
            subtitle:
                '${AppFormatters.formatDate(record.requestedAt)} · ${WithdrawalFormatters.statusLabel(record.status)}\n${record.destinationSummary} · ${record.reference}',
            onTap: () => _openDetails(context, vm, record),
          ),
        ),
        XfxNavRow(
          title: 'Filter history',
          subtitle: 'Date · Type · Status · Currency',
          showDivider: false,
          onTap: () => _openFilterSheet(context, vm),
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(
          label: 'View latest request',
          onPressed: () => _openDetails(context, vm, latest),
        ),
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
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Withdrawal details', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(liveRecord.reference, style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppFormatters.formatCurrency(
                    liveRecord.amount,
                    currency: liveRecord.currency,
                  ),
                  style: typography.financialMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${WithdrawalFormatters.typeLabel(liveRecord.type)} · ${WithdrawalFormatters.statusLabel(liveRecord.status)}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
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
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  WithdrawalFormatters.statusLabel(status),
                  style: typography.pageTitle,
                ),
              ),
              XfxStatusBadge(
                label: WithdrawalFormatters.statusLabel(status),
                tone: WithdrawalFormatters.statusTone(status),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            WithdrawalFormatters.statusSubtitle(status),
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppFormatters.formatCurrency(
                    liveRecord.amount,
                    currency: liveRecord.currency,
                  ),
                  style: typography.financialMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${WithdrawalFormatters.typeLabel(liveRecord.type)} · ${WithdrawalFormatters.statusLabel(status)}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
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
