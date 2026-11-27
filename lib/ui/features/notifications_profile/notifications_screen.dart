import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'notification_details_screen.dart';
import 'notifications_profile_view_model.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.viewModel,
    this.onOpenAccountSettings,
    this.onOpenHelpAndSupport,
    this.onBackToHome,
    this.onNavigateToRelated,
  });

  final NotificationsProfileViewModel viewModel;
  final VoidCallback? onOpenAccountSettings;
  final VoidCallback? onOpenHelpAndSupport;
  final VoidCallback? onBackToHome;
  final ValueChanged<NotificationItem>? onNavigateToRelated;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  (String title, String subtitle) _headerFor(
    NotificationsProfileViewModel vm,
  ) {
    return switch (vm.notificationFilter) {
      NotificationFilter.all => (
          'Notifications',
          'Important updates, kept in one place.',
        ),
      NotificationFilter.unread => (
          'Unread notifications',
          vm.unreadCount == 1
              ? '1 update needs your attention.'
              : '${vm.unreadCount} updates need your attention.',
        ),
      NotificationFilter.financial => (
          'Financial notifications',
          'Deposits, withdrawals and account payments.',
        ),
      NotificationFilter.investment => (
          'Investment notifications',
          'Performance and maturity updates.',
        ),
      NotificationFilter.security => (
          'Security notifications',
          'Sign-ins and account protection updates.',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final items = vm.filteredNotifications;
        final (title, subtitle) = _headerFor(vm);

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: () async => vm.refreshNotifications(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                if (vm.notificationsLoading) ...[
                  Text('Loading notifications', style: typography.pageTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Checking for your latest updates.',
                    style: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxCard(
                    child: Row(
                      children: [
                        SizedBox(
                          width: AppSpacing.iconMd,
                          height: AppSpacing.iconMd,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(colors.primary),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Retrieving updates...',
                                style: typography.cardTitle,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                'This should only take a moment.',
                                style: typography.bodyMuted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxButton(
                    label: 'Refresh',
                    onPressed: vm.refreshNotifications,
                  ),
                ] else if (vm.notificationsError != null) ...[
                  _NotificationsErrorBody(
                    error: vm.notificationsError!,
                    onRetry: vm.refreshNotifications,
                    onOpenSettings: widget.onOpenAccountSettings,
                    onOpenSupport: widget.onOpenHelpAndSupport,
                  ),
                ] else if (vm.allNotifications.isEmpty) ...[
                  Text('You’re all caught up', style: typography.pageTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'New account updates will appear here.',
                    style: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('No notifications', style: typography.cardTitle),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'We’ll let you know about important account, security and financial activity.',
                          style: typography.bodyMuted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxButton(
                    label: 'Back to Home',
                    onPressed: widget.onBackToHome ??
                        () => Navigator.of(context).maybePop(),
                  ),
                ] else if (vm.justMarkedAllRead ||
                    (vm.notificationFilter == NotificationFilter.unread &&
                        vm.unreadCount == 0 &&
                        vm.notificationSearchQuery.trim().isEmpty)) ...[
                  Text('You are up to date', style: typography.pageTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'All notifications have been marked as read. Important financial and security notices remain available in your history.',
                    style: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const XfxBanner(
                    variant: XfxBannerVariant.neutral,
                    message: 'No financial action is performed on this screen.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxButton(
                    label: 'View all notifications',
                    onPressed: () =>
                        vm.setNotificationFilter(NotificationFilter.all),
                  ),
                  if (widget.onOpenHelpAndSupport != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    XfxButton(
                      label: 'Help and support',
                      variant: XfxButtonVariant.secondary,
                      onPressed: widget.onOpenHelpAndSupport,
                    ),
                  ],
                ] else ...[
                  Text(title, style: typography.pageTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(subtitle, style: typography.bodyMuted),
                  const SizedBox(height: AppSpacing.lg),
                  XfxSegmentedTabs<NotificationFilter>(
                    items: NotificationFilter.values,
                    selected: vm.notificationFilter,
                    labelBuilder: (f) => f.label,
                    onChanged: vm.setNotificationFilter,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxTextField(
                    label: 'Search notifications',
                    hint: 'Search by title or message',
                    controller: _searchController,
                    onChanged: vm.setNotificationSearchQuery,
                    suffix: vm.notificationSearchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              vm.setNotificationSearchQuery('');
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              size: AppSpacing.iconSm,
                              color: colors.textSecondary,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (vm.actionError != null) ...[
                    XfxBanner(
                      variant: XfxBannerVariant.error,
                      message: vm.actionError!.message,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (items.isEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'No matching notifications',
                      style: typography.sectionTitle,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Clear category filters or adjust your search query.',
                      style: typography.bodyMuted,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const XfxBanner(
                      variant: XfxBannerVariant.neutral,
                      message:
                          'No financial action is performed on this screen.',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxButton(
                      label: 'Clear filters',
                      onPressed: () {
                        _searchController.clear();
                        vm.clearNotificationFilters();
                      },
                    ),
                    if (widget.onOpenHelpAndSupport != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      XfxButton(
                        label: 'Help and support',
                        variant: XfxButtonVariant.secondary,
                        onPressed: widget.onOpenHelpAndSupport,
                      ),
                    ],
                  ] else ...[
                    ...items.map(
                      (item) => _NotificationRow(
                        item: item,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => NotificationDetailsScreen(
                                viewModel: vm,
                                notification: item,
                                onNavigateToRelated: widget.onNavigateToRelated,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (vm.unreadCount > 0) ...[
                      const SizedBox(height: AppSpacing.xl),
                      XfxButton(
                        label: 'Mark all as read',
                        isLoading: vm.isSubmitting,
                        onPressed: () => vm.markAllNotificationsRead(),
                      ),
                    ],
                  ],
                ],
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.item,
    required this.onTap,
  });

  final NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.listItemPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!item.isRead) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.xs + AppSpacing.xxs,
                      right: AppSpacing.sm,
                    ),
                    child: Container(
                      width: AppSpacing.sm,
                      height: AppSpacing.sm,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: typography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        item.body,
                        style: typography.bodyMuted,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        AppFormatters.formatDateTime(item.createdAt),
                        style: typography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppSpacing.iconSm,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        Divider(color: colors.border, height: 1),
      ],
    );
  }
}

class _NotificationsErrorBody extends StatelessWidget {
  const _NotificationsErrorBody({
    required this.error,
    required this.onRetry,
    this.onOpenSettings,
    this.onOpenSupport,
  });

  final AppException error;
  final VoidCallback onRetry;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenSupport;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    if (error.kind == AppErrorKind.permissionDenied) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Notifications need permission', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Review your account settings or contact support if this area is restricted.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          const XfxBanner(
            variant: XfxBannerVariant.neutral,
            message: 'No financial action is performed on this screen.',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (onOpenSettings != null) ...[
            XfxButton(
              label: 'Account settings',
              onPressed: onOpenSettings,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (onOpenSupport != null)
            XfxButton(
              label: 'Help and support',
              variant: XfxButtonVariant.secondary,
              onPressed: onOpenSupport,
            ),
        ],
      );
    }

    if (error.kind == AppErrorKind.network ||
        error.kind == AppErrorKind.timeout) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Couldn’t load updates', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Check your connection and try again.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your account is unaffected', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Notifications will be available once a connection is restored.',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(label: 'Try again', onPressed: onRetry),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Notifications unavailable', style: typography.pageTitle),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Your financial records are unaffected. Try loading your notifications again.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.lg),
        const XfxBanner(
          variant: XfxBannerVariant.neutral,
          message: 'No financial action is performed on this screen.',
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(label: 'Retry', onPressed: onRetry),
        if (onOpenSupport != null) ...[
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'Help and support',
            variant: XfxButtonVariant.secondary,
            onPressed: onOpenSupport,
          ),
        ],
      ],
    );
  }
}
