import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'performance_analytics_view_model.dart';
import 'performance_details_screen.dart';
import 'performance_filters_sheet.dart';
import 'widgets/performance_state_view.dart';

/// Displays chronological administrator-reported performance records with
/// positive/negative colour coding and filter controls.
class PerformanceHistoryScreen extends StatelessWidget {
  const PerformanceHistoryScreen({
    super.key,
    required this.viewModel,
    this.onViewInvestment,
    this.onViewInvestments,
    this.onReturnHome,
  });

  final PerformanceAnalyticsViewModel viewModel;
  final void Function(String investmentId)? onViewInvestment;
  final VoidCallback? onViewInvestments;
  final VoidCallback? onReturnHome;

  String _formatStatus(String status) {
    if (status.isEmpty) return 'Approved';
    return status[0].toUpperCase() + status.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Performance history'),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (viewModel.isLoading) {
      return PerformanceStateView(
        kind: XfxStateKind.loading,
        title: 'Loading reported performance',
        message: 'Retrieving approved reported daily records...',
        primaryLabel: 'Refresh',
        onPrimaryAction: viewModel.refresh,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: onReturnHome,
      );
    }

    if (viewModel.error != null) {
      return PerformanceStateView.fromException(
        viewModel.error!,
        onRetry: viewModel.refresh,
        onViewInvestments: onViewInvestments,
        onReturnHome: onReturnHome,
      );
    }

    if (viewModel.currencyRecords.isEmpty) {
      return PerformanceStateView(
        kind: XfxStateKind.empty,
        title: 'No reported performance yet',
        message:
            'Approved performance will appear after the first trading result is published. No projected returns are displayed.',
        primaryLabel: onViewInvestments != null ? 'View investments' : 'Refresh',
        onPrimaryAction: onViewInvestments ?? viewModel.refresh,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: onReturnHome,
      );
    }

    final records = viewModel.filteredRecords;
    if (records.isEmpty && viewModel.hasActiveFilters) {
      return PerformanceStateView(
        kind: XfxStateKind.noResults,
        title: 'No matching performance',
        message:
            'No approved records match this date range, package and investment.',
        primaryLabel: 'Clear filters',
        onPrimaryAction: viewModel.clearFilters,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: onReturnHome,
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                'Reported performance · Positive and negative approved records are shown.',
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: viewModel.hasActiveFilters
                ? 'Filter performance (Active)'
                : 'Filter performance',
            variant: XfxButtonVariant.secondary,
            onPressed: () => showPerformanceFiltersSheet(
              context: context,
              viewModel: viewModel,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < records.length; i++)
            _PerformanceHistoryRow(
              record: records[i],
              statusLabel: _formatStatus(records[i].status),
              showDivider: i < records.length - 1,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PerformanceDetailsScreen(
                    viewModel: viewModel,
                    initialRecord: records[i],
                    onViewInvestment: onViewInvestment,
                    onViewInvestments: onViewInvestments,
                    onReturnHome: onReturnHome,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PerformanceHistoryRow extends StatelessWidget {
  const _PerformanceHistoryRow({
    required this.record,
    required this.statusLabel,
    required this.showDivider,
    required this.onTap,
  });

  final PerformanceRecord record;
  final String statusLabel;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPositive = record.dailyPercentage >= 0;
    final valueColor = record.dailyPercentage == 0
        ? colors.textPrimary
        : (isPositive ? colors.success : colors.error);

    final refPart = record.investmentReference != null
        ? ' · ${record.investmentReference}'
        : '';
    final impactPart =
        record.investmentImpactAmount != null && record.currency != null
            ? ' · ${AppFormatters.formatCurrency(record.investmentImpactAmount, currency: record.currency!, showPlusSign: true)}'
            : '';

    return XfxKeyValueRow(
      label: AppFormatters.formatDate(record.tradingDate),
      subtitle: '${record.packageName}$refPart · $statusLabel$impactPart',
      value: AppFormatters.formatPercentage(record.dailyPercentage),
      valueColor: valueColor,
      showDivider: showDivider,
      onTap: onTap,
    );
  }
}
