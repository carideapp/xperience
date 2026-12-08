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
    final colors = context.colors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return XfxScaffold(
          backgroundColor: colors.surface,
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

    final colors = context.colors;
    final typography = context.typography;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: viewModel.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
            icon: Icons.tune_rounded,
            onPressed: () => showPerformanceFiltersSheet(
              context: context,
              viewModel: viewModel,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Approved records', style: typography.sectionTitle),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colors.accentTintSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  '${records.length} ${records.length == 1 ? 'record' : 'records'}',
                  style: typography.captionStrong.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < records.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _PerformanceHistoryCard(
                record: records[i],
                statusLabel: _formatStatus(records[i].status),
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
            ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _PerformanceHistoryCard extends StatelessWidget {
  const _PerformanceHistoryCard({
    required this.record,
    required this.statusLabel,
    required this.onTap,
  });

  final PerformanceRecord record;
  final String statusLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final pct = record.dailyPercentage;
    final isNegative = pct < 0;
    final valueColor = pct == 0
        ? colors.textPrimary
        : (pct > 0 ? colors.success : colors.error);

    final badgeBg = isNegative ? colors.errorSurface : colors.accentTintSurface;
    final badgeIconColor = isNegative ? colors.error : colors.primary;
    final badgeIcon = pct == 0
        ? Icons.remove_rounded
        : (pct > 0 ? Icons.north_east_rounded : Icons.south_east_rounded);

    final refPart = record.investmentReference != null
        ? ' · ${record.investmentReference}'
        : '';
    final impactText =
        record.investmentImpactAmount != null && record.currency != null
            ? AppFormatters.formatCurrency(
                record.investmentImpactAmount,
                currency: record.currency!,
                showPlusSign: true,
              )
            : null;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(
              badgeIcon,
              size: AppSpacing.iconSm,
              color: badgeIconColor,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppFormatters.formatDate(record.tradingDate),
                  style: typography.cardTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${record.packageName}$refPart · $statusLabel',
                  style: typography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  AppFormatters.formatPercentage(pct),
                  style: typography.financialRow.copyWith(color: valueColor),
                ),
              ),
              if (impactText != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  impactText,
                  style: typography.caption.copyWith(color: valueColor),
                ),
              ],
            ],
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: AppSpacing.iconSm,
            color: colors.textMuted,
          ),
        ],
      ),
    );
  }
}
