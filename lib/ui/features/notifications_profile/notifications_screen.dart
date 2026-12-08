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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.viewModel.ensureNotificationsListening();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  (String title, String subtitle) _headerFor(NotificationsProfileViewModel vm) {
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
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: () async => vm.refreshNotifications(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                if (vm.notificationsLoading) ...[
                  const _NotificationsHeroCard(
                    title: 'Loading notifications',
                    subtitle: 'Checking for your latest updates.',
                    pillLabel: 'Syncing updates...',
                    pillIcon: Icons.sync_rounded,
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
                            color: colors.accentTintSurface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          alignment: Alignment.center,
                          child: SizedBox(
                            width: AppSpacing.iconSm,
                            height: AppSpacing.iconSm,
                            child: CircularProgressIndicator(
                              strokeWidth: AppSpacing.spinnerStrokeWidth,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                colors.primary,
                              ),
                            ),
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
                  const _NotificationsHeroCard(
                    title: 'You’re all caught up',
                    subtitle: 'New account updates will appear here.',
                    pillLabel: '0 unread',
                    pillIcon: Icons.notifications_none_rounded,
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
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.notifications_none_rounded,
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
                                'No notifications',
                                style: typography.cardTitle,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'We’ll let you know about important account, security and financial activity.',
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
                    label: 'Back to Home',
                    onPressed:
                        widget.onBackToHome ??
                        () => Navigator.of(context).maybePop(),
                  ),
                ] else if (vm.justMarkedAllRead ||
                    (vm.notificationFilter == NotificationFilter.unread &&
                        vm.unreadCount == 0 &&
                        vm.notificationSearchQuery.trim().isEmpty)) ...[
                  const _NotificationsHeroCard(
                    title: 'You are up to date',
                    subtitle:
                        'All notifications have been marked as read. Important financial and security notices remain available in your history.',
                    pillLabel: 'All caught up',
                    pillIcon: Icons.done_all_rounded,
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
                  _NotificationsHeroCard(
                    title: title,
                    subtitle: subtitle,
                    pillLabel: vm.unreadCount == 0
                        ? 'All caught up · ${vm.allNotifications.length} total'
                        : '${vm.unreadCount} unread · ${vm.allNotifications.length} total',
                    pillIcon: vm.unreadCount > 0
                        ? Icons.notifications_active_outlined
                        : Icons.done_all_rounded,
                    highlightPillDot: vm.unreadCount > 0,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _NotificationFilterPillBar(
                    selected: vm.notificationFilter,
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
                    XfxCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No matching notifications',
                            style: typography.sectionTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Clear category filters or adjust your search query.',
                            style: typography.bodyMuted,
                          ),
                        ],
                      ),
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
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _NotificationCard(
                          item: item,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => NotificationDetailsScreen(
                                  viewModel: vm,
                                  notification: item,
                                  onNavigateToRelated:
                                      widget.onNavigateToRelated,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    if (vm.unreadCount > 0) ...[
                      const SizedBox(height: AppSpacing.lg),
                      XfxButton(
                        label: 'Mark all as read',
                        isLoading: vm.isSubmitting,
                        onPressed: () => vm.markAllNotificationsRead(),
                      ),
                    ],
                  ],
                ],
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NotificationsHeroCard extends StatelessWidget {
  const _NotificationsHeroCard({
    required this.title,
    required this.subtitle,
    required this.pillLabel,
    required this.pillIcon,
    this.highlightPillDot = false,
  });

  final String title;
  final String subtitle;
  final String pillLabel;
  final IconData pillIcon;
  final bool highlightPillDot;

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
                  Text(
                    title,
                    style: typography.pageTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle,
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                        if (highlightPillDot) ...[
                          Container(
                            width: AppSpacing.sm,
                            height: AppSpacing.sm,
                            decoration: BoxDecoration(
                              color: colors.heroAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ] else ...[
                          Icon(
                            pillIcon,
                            size: AppSpacing.iconXs,
                            color: colors.heroAccent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Flexible(
                          child: Text(
                            pillLabel,
                            style: typography.captionStrong.copyWith(
                              color: colors.onPrimary,
                            ),
                            maxLines: 1,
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

class _NotificationFilterPillBar extends StatelessWidget {
  const _NotificationFilterPillBar({
    required this.selected,
    required this.onChanged,
  });

  final NotificationFilter selected;
  final ValueChanged<NotificationFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: colors.border,
          width: AppSpacing.borderHairline,
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: NotificationFilter.values.map((filter) {
            final isSelected = filter == selected;
            return Semantics(
              button: true,
              selected: isSelected,
              label: filter.label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(filter),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.surfaceElevated
                        : colors.transparent,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: colors.cardShadow,
                              blurRadius: AppSpacing.sm,
                              offset: const Offset(0, AppSpacing.xxs),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    filter.label,
                    style: isSelected
                        ? typography.tabLabelActive
                        : typography.tabLabel,
                    maxLines: 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  _NotificationBadgeStyle _badgeStyle(AppSemanticColors colors) {
    return switch (item.category) {
      NotificationCategory.financial => _NotificationBadgeStyle(
        icon: Icons.account_balance_wallet_outlined,
        backgroundColor: colors.successSurface,
        iconColor: colors.success,
      ),
      NotificationCategory.investment => _NotificationBadgeStyle(
        icon: Icons.pie_chart_outline_rounded,
        backgroundColor: colors.accentTintSurface,
        iconColor: colors.primary,
      ),
      NotificationCategory.security => _NotificationBadgeStyle(
        icon: Icons.shield_outlined,
        backgroundColor: colors.warningSurface,
        iconColor: colors.warning,
      ),
      NotificationCategory.subscription => _NotificationBadgeStyle(
        icon: Icons.workspace_premium_outlined,
        backgroundColor: colors.infoSurface,
        iconColor: colors.primary,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final badge = _badgeStyle(colors);

    return XfxCard(
      elevated: true,
      borderRadius: AppSpacing.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: badge.backgroundColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(
              badge.icon,
              size: AppSpacing.iconSm,
              color: badge.iconColor,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (!item.isRead) ...[
                      Container(
                        width: AppSpacing.sm,
                        height: AppSpacing.sm,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Expanded(
                      child: Text(
                        item.title,
                        style: typography.cardTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  item.body,
                  style: typography.bodyMuted,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppFormatters.formatDateTime(item.createdAt),
                  style: typography.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.iconSm,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationBadgeStyle {
  const _NotificationBadgeStyle({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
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
    final colors = context.colors;
    final typography = context.typography;

    if (error.kind == AppErrorKind.permissionDenied) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _NotificationsHeroCard(
            title: 'Notifications need permission',
            subtitle:
                'Review your account settings or contact support if this area is restricted.',
            pillLabel: 'Access restricted',
            pillIcon: Icons.lock_outline_rounded,
          ),
          const SizedBox(height: AppSpacing.lg),
          const XfxBanner(
            variant: XfxBannerVariant.neutral,
            message: 'No financial action is performed on this screen.',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (onOpenSettings != null) ...[
            XfxButton(label: 'Account settings', onPressed: onOpenSettings),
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
          const _NotificationsHeroCard(
            title: 'Couldn’t load updates',
            subtitle: 'Check your connection and try again.',
            pillLabel: 'Connection interrupted',
            pillIcon: Icons.wifi_off_rounded,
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
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.wifi_off_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.warning,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your account is unaffected',
                        style: typography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Notifications will be available once a connection is restored.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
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
        const _NotificationsHeroCard(
          title: 'Notifications unavailable',
          subtitle:
              'Your financial records are unaffected. Try loading your notifications again.',
          pillLabel: 'Temporarily unavailable',
          pillIcon: Icons.error_outline_rounded,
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
