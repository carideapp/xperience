import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'notifications_profile_view_model.dart';

class NotificationDetailsScreen extends StatelessWidget {
  const NotificationDetailsScreen({
    super.key,
    required this.viewModel,
    required this.notification,
    this.onNavigateToRelated,
  });

  final NotificationsProfileViewModel viewModel;
  final NotificationItem notification;
  final ValueChanged<NotificationItem>? onNavigateToRelated;

  String _categoryLabel(NotificationCategory category) {
    return switch (category) {
      NotificationCategory.financial => 'Financial update',
      NotificationCategory.investment => 'Investment update',
      NotificationCategory.security => 'Security alert',
      NotificationCategory.subscription => 'Subscription notice',
    };
  }

  IconData _categoryIcon(NotificationCategory category) {
    return switch (category) {
      NotificationCategory.financial => Icons.account_balance_wallet_outlined,
      NotificationCategory.investment => Icons.pie_chart_outline_rounded,
      NotificationCategory.security => Icons.shield_outlined,
      NotificationCategory.subscription => Icons.workspace_premium_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final current = viewModel.allNotifications.firstWhere(
          (n) => n.id == notification.id,
          orElse: () => notification,
        );

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _NotificationDetailHeroCard(
                categoryLabel: _categoryLabel(current.category),
                categoryIcon: _categoryIcon(current.category),
                title: current.title,
                timestamp: AppFormatters.formatDateTime(current.createdAt),
                isRead: current.isRead,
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
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.article_outlined,
                            size: AppSpacing.iconSm,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text('Summary', style: typography.cardTitle),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(current.body, style: typography.body),
                    if (current.relatedId != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Divider(
                        color: colors.border,
                        height: AppSpacing.borderHairline,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Reference: ${current.relatedId}',
                        style: typography.caption,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
                        color: colors.infoSurface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.info_outline_rounded,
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
                            'What happens next?',
                            style: typography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'We will notify you whenever there is a status update related to this record.',
                            style: typography.bodyMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (viewModel.actionError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  variant: XfxBannerVariant.error,
                  message: viewModel.actionError!.message,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (onNavigateToRelated != null &&
                  (current.relatedRoute != null ||
                      current.relatedId != null)) ...[
                XfxButton(
                  label: 'View details',
                  onPressed: () => onNavigateToRelated!(current),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (!current.isRead)
                XfxButton(
                  label: 'Mark as read',
                  variant: XfxButtonVariant.secondary,
                  isLoading: viewModel.isSubmitting,
                  onPressed: () async {
                    final ok = await viewModel.markNotificationRead(current.id);
                    if (ok && context.mounted) {
                      Navigator.of(context).maybePop();
                    }
                  },
                ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

class _NotificationDetailHeroCard extends StatelessWidget {
  const _NotificationDetailHeroCard({
    required this.categoryLabel,
    required this.categoryIcon,
    required this.title,
    required this.timestamp,
    required this.isRead,
  });

  final String categoryLabel;
  final IconData categoryIcon;
  final String title;
  final String timestamp;
  final bool isRead;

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
                  width: AppSpacing.huge * 2.1,
                  height: AppSpacing.huge * 2.1,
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
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              categoryIcon,
                              size: AppSpacing.iconXs,
                              color: colors.heroAccent,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              categoryLabel,
                              style: typography.captionStrong.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isRead)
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
                            'Unread',
                            style: typography.captionStrong.copyWith(
                              color: colors.onHeroAccent,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    style: typography.pageTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    timestamp,
                    style: typography.caption.copyWith(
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
