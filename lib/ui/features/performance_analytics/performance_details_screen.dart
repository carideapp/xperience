import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'performance_analytics_view_model.dart';
import 'widgets/performance_state_view.dart';

/// Displays full details for a single administrator-reported [PerformanceRecord].
///
/// Supports either receiving [initialRecord] directly or loading by [recordId]
/// via [PerformanceAnalyticsViewModel.fetchRecordById], with full loading,
/// permission-denied, network, and server error states.
class PerformanceDetailsScreen extends StatefulWidget {
  const PerformanceDetailsScreen({
    super.key,
    required this.viewModel,
    this.initialRecord,
    this.recordId,
    this.onViewInvestment,
    this.onViewInvestments,
    this.onReturnHome,
  }) : assert(initialRecord != null || recordId != null);

  final PerformanceAnalyticsViewModel viewModel;
  final PerformanceRecord? initialRecord;
  final String? recordId;
  final void Function(String investmentId)? onViewInvestment;
  final VoidCallback? onViewInvestments;
  final VoidCallback? onReturnHome;

  @override
  State<PerformanceDetailsScreen> createState() =>
      _PerformanceDetailsScreenState();
}

class _PerformanceDetailsScreenState extends State<PerformanceDetailsScreen> {
  PerformanceRecord? _record;
  bool _isLoading = false;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialRecord != null) {
      _record = widget.initialRecord;
    } else {
      _loadRecord();
    }
  }

  Future<void> _loadRecord() async {
    final id = widget.recordId;
    if (id == null) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final fetched = await widget.viewModel.fetchRecordById(id);
      if (!mounted) return;
      if (fetched == null) {
        setState(() {
          _isLoading = false;
          _error = const AppException(
            kind: AppErrorKind.permissionDenied,
            message:
                'You do not have access to this performance record. Only records applicable to your account may be viewed.',
          );
        });
        return;
      }
      setState(() {
        _record = fetched;
        _isLoading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = AppException.from(err);
      });
    }
  }

  String _formatStatus(String status) {
    if (status.isEmpty) return 'Approved';
    return status[0].toUpperCase() + status.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Performance details'),
      body: _buildBody(context, colors, typography),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppSemanticColors colors,
    AppTypographyExtension typography,
  ) {
    if (_isLoading) {
      return PerformanceStateView(
        kind: XfxStateKind.loading,
        title: 'Loading performance details',
        message: 'Retrieving approved reported performance record...',
        primaryLabel: 'Refresh',
        onPrimaryAction: _loadRecord,
        secondaryLabel: widget.onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: widget.onReturnHome,
      );
    }

    if (_error != null) {
      return PerformanceStateView.fromException(
        _error!,
        onRetry: _loadRecord,
        onViewInvestments: widget.onViewInvestments,
        onReturnHome: widget.onReturnHome,
      );
    }

    final record = _record;
    if (record == null) {
      return PerformanceStateView(
        kind: XfxStateKind.empty,
        title: 'Record unavailable',
        message: 'This performance record could not be found.',
        primaryLabel: 'Back to history',
        onPrimaryAction: () => Navigator.of(context).maybePop(),
        secondaryLabel: widget.onReturnHome != null ? 'Return to home' : null,
        onSecondaryAction: widget.onReturnHome,
      );
    }

    final isPositive = record.dailyPercentage >= 0;
    final pctColor = record.dailyPercentage == 0
        ? colors.textPrimary
        : (isPositive ? colors.success : colors.error);

    final impactText =
        record.investmentImpactAmount != null && record.currency != null
            ? AppFormatters.formatCurrency(
                record.investmentImpactAmount,
                currency: record.currency!,
                showPlusSign: true,
              )
            : 'Unavailable';

    final impactColor = record.investmentImpactAmount == null
        ? colors.textSecondary
        : (record.investmentImpactAmount! >= 0 ? colors.success : colors.error);

    final notes = record.notes?.trim();

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppFormatters.formatDate(record.tradingDate),
            style: typography.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Reported daily percentage', style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppFormatters.formatPercentage(record.dailyPercentage),
            style: typography.financialHero.copyWith(color: pctColor),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxKeyValueRow(
            label: 'Package',
            value: record.packageName,
          ),
          XfxKeyValueRow(
            label: 'Applicable investment',
            value: record.investmentReference ?? 'Package-wide',
          ),
          XfxKeyValueRow(
            label: 'Investment impact',
            value: impactText,
            valueColor: impactColor,
          ),
          XfxKeyValueRow(
            label: 'Record status',
            value: _formatStatus(record.status),
            showDivider: false,
          ),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            XfxBanner(
              variant: XfxBannerVariant.neutral,
              message: 'Performance note: $notes',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const XfxBanner(
            variant: XfxBannerVariant.info,
            message:
                'Reported performance is not a live trading feed and is not guaranteed. Capital and returns remain at risk.',
          ),
          const SizedBox(height: AppSpacing.xl),
          if (record.investmentId != null && widget.onViewInvestment != null) ...[
            XfxButton(
              label: 'View investment',
              onPressed: () => widget.onViewInvestment!(record.investmentId!),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          XfxButton(
            label: 'Back to history',
            variant: XfxButtonVariant.secondary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}
