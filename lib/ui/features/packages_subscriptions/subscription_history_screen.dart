import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'active_subscription_screen.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';

/// Displays past and current subscription payment records (`Subscription history`).
class SubscriptionHistoryScreen extends StatelessWidget {
  const SubscriptionHistoryScreen({
    super.key,
    required this.viewModel,
    this.onReturnHome,
    this.onCreateInvestment,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final VoidCallback? onReturnHome;
  final VoidCallback? onCreateInvestment;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final colors = context.colors;
        final history = viewModel.history;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(title: 'Subscription history'),
          body: viewModel.isLoadingHistory && history.isEmpty
              ? const XfxStateView(
                  kind: XfxStateKind.loading,
                  message: 'Loading subscription history...',
                )
              : history.isEmpty
              ? XfxStateView(
                  kind: XfxStateKind.empty,
                  title: 'No subscription history',
                  message:
                      'Your completed and pending subscription records will appear here.',
                  actionLabel: 'Current subscription',
                  onAction: () => _openCurrentSubscription(context),
                )
              : ListView(
                  padding: AppSpacing.screenPadding,
                  children: [
                    _HistoryHeroCard(
                      totalCount: history.length,
                      latestRecord: history.first,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ...history.map(
                      (record) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _SubscriptionHistoryCard(record: record),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    XfxButton(
                      label: 'Current subscription',
                      variant: XfxButtonVariant.secondary,
                      onPressed: () => _openCurrentSubscription(context),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
        );
      },
    );
  }

  void _openCurrentSubscription(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ActiveSubscriptionScreen(
          viewModel: viewModel,
          onReturnHome: onReturnHome,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }
}

class _HistoryHeroCard extends StatelessWidget {
  const _HistoryHeroCard({
    required this.totalCount,
    required this.latestRecord,
  });

  final int totalCount;
  final SubscriptionRecord latestRecord;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final latestStatus = PackageDisplayFormatters.statusLabel(
      latestRecord.status,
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
                    children: [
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
                          border: Border.all(
                            color: colors.heroBorder,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: AppSpacing.iconXs,
                              color: colors.heroAccent,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '$totalCount ${totalCount == 1 ? 'record' : 'records'}',
                              style: typography.captionStrong.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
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
                        child: Text(
                          latestStatus,
                          style: typography.captionStrong.copyWith(
                            color: colors.heroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    latestRecord.packageName,
                    style: typography.pageTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Latest record · ${AppFormatters.formatDate(latestRecord.startDate)}',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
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

class _SubscriptionHistoryCard extends StatelessWidget {
  const _SubscriptionHistoryCard({required this.record});

  final SubscriptionRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final statusLabel = PackageDisplayFormatters.statusLabel(record.status);
    final refSuffix =
        record.paymentReference != null && record.paymentReference!.isNotEmpty
        ? ' · ${record.paymentReference}'
        : '';
    final amount = AppFormatters.formatCurrency(
      record.pricePaid,
      currency: record.currency,
      decimalDigits: 0,
    );

    final badgeTone = switch (record.status) {
      SubscriptionStatus.active => XfxBadgeTone.success,
      SubscriptionStatus.expiringSoon ||
      SubscriptionStatus.pendingPayment =>
        XfxBadgeTone.warning,
      SubscriptionStatus.expired ||
      SubscriptionStatus.cancelled =>
        XfxBadgeTone.error,
    };

    return XfxCard(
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
              Icons.workspace_premium_outlined,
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
                  AppFormatters.formatDate(record.startDate),
                  style: typography.cardTitle,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${record.packageName} · $statusLabel$refSuffix',
                  style: typography.caption,
                ),
                const SizedBox(height: AppSpacing.sm),
                XfxStatusBadge(label: statusLabel, tone: badgeTone),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(amount, style: typography.financialRow),
        ],
      ),
    );
  }
}
