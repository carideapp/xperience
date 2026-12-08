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
      backgroundColor: colors.surface,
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

    final statusLabel = _formatStatus(record.status);
    final notes = record.notes?.trim();

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PerformanceDetailHeroCard(
            record: record,
            statusLabel: statusLabel,
            impactText: impactText,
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
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
                        'Record breakdown',
                        style: typography.cardTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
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
                  value: statusLabel,
                  showDivider: false,
                ),
              ],
            ),
          ),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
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
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _PerformanceDetailHeroCard extends StatelessWidget {
  const _PerformanceDetailHeroCard({
    required this.record,
    required this.statusLabel,
    required this.impactText,
  });

  final PerformanceRecord record;
  final String statusLabel;
  final String impactText;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final pct = record.dailyPercentage;
    final trendIcon = pct == 0
        ? Icons.remove_rounded
        : (pct > 0 ? Icons.north_east_rounded : Icons.south_east_rounded);
    final trendColor = pct == 0
        ? colors.heroTextMuted
        : (pct > 0 ? colors.heroAccent : colors.errorSurface);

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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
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
                              Icon(
                                Icons.calendar_today_outlined,
                                size: AppSpacing.iconXs,
                                color: colors.heroAccent,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  AppFormatters.formatDate(record.tradingDate),
                                  style: typography.captionStrong.copyWith(
                                    color: colors.onPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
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
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          statusLabel,
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Reported daily percentage',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppFormatters.formatPercentage(pct),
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
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          trendIcon,
                          size: AppSpacing.iconXs,
                          color: trendColor,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'Investment impact · $impactText',
                            style: typography.captionStrong.copyWith(
                              color: trendColor,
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
