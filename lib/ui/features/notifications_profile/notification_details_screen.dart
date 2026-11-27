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

  XfxBadgeTone _categoryTone(NotificationCategory category) {
    return switch (category) {
      NotificationCategory.financial => XfxBadgeTone.primary,
      NotificationCategory.investment => XfxBadgeTone.success,
      NotificationCategory.security => XfxBadgeTone.warning,
      NotificationCategory.subscription => XfxBadgeTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final current = viewModel.allNotifications.firstWhere(
          (n) => n.id == notification.id,
          orElse: () => notification,
        );

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              XfxStatusBadge(
                label: _categoryLabel(current.category),
                tone: _categoryTone(current.category),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(current.title, style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppFormatters.formatDateTime(current.createdAt),
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Summary', style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text(current.body, style: typography.body),
                    if (current.relatedId != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Reference: ${current.relatedId}',
                        style: typography.caption,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('What happens next?', style: typography.cardTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'We will notify you whenever there is a status update related to this record.',
                style: typography.bodyMuted,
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
            ],
          ),
        );
      },
    );
  }
}
