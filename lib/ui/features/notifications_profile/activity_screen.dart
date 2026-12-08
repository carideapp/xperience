import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'notifications_profile_view_model.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({
    super.key,
    required this.viewModel,
    this.onOpenNotifications,
    this.onActivityTap,
  });

  final NotificationsProfileViewModel viewModel;
  final VoidCallback? onOpenNotifications;
  final ValueChanged<ActivityItem>? onActivityTap;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.viewModel.ensureActivityListening();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final items = vm.filteredActivities;

        return XfxScaffold(
          backgroundColor: colors.surface,
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: () async => vm.refreshActivity(),
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                _ActivityHeroCard(
                  totalCount: vm.allActivities.length,
                  filteredCount: items.length,
                  isFiltered: vm.activityFilter != ActivityFilter.all,
                  isLoading: vm.activityLoading,
                  hasError: vm.activityError != null,
                  unreadCount: vm.unreadCount,
                  onOpenNotifications: widget.onOpenNotifications,
                ),
                const SizedBox(height: AppSpacing.lg),
                _ActivityFilterPillBar(
                  selected: vm.activityFilter,
                  onChanged: vm.setActivityFilter,
                ),
                const SizedBox(height: AppSpacing.md),
                if (vm.activityLoading)
                  const XfxCard(
                    elevated: true,
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: XfxStateView(
                      kind: XfxStateKind.loading,
                      message: 'Loading account activity...',
                    ),
                  )
                else if (vm.activityError != null)
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: XfxStateView.fromException(
                      vm.activityError!,
                      onRetry: vm.refreshActivity,
                    ),
                  )
                else if (vm.allActivities.isEmpty)
                  const XfxCard(
                    elevated: true,
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: XfxStateView(
                      kind: XfxStateKind.empty,
                      title: 'No account activity yet',
                      message:
                          'Deposits, investments, withdrawals, and security events will appear here.',
                    ),
                  )
                else if (items.isEmpty)
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: XfxStateView(
                      kind: XfxStateKind.noResults,
                      title: 'No matching activity',
                      message: 'There are no records in this category yet.',
                      actionLabel: 'Show all activity',
                      onAction: () => vm.setActivityFilter(ActivityFilter.all),
                    ),
                  )
                else ...[
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _ActivityItemCard(
                        item: item,
                        onTap: widget.onActivityTap != null
                            ? () => widget.onActivityTap!(item)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxButton(
                    label: 'View latest activity',
                    onPressed: () {
                      vm.refreshActivity();
                      if (_scrollController.hasClients) {
                        _scrollController.animateTo(
                          0,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        );
                      }
                    },
                  ),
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

class _ActivityHeroCard extends StatelessWidget {
  const _ActivityHeroCard({
    required this.totalCount,
    required this.filteredCount,
    required this.isFiltered,
    required this.isLoading,
    required this.hasError,
    required this.unreadCount,
    this.onOpenNotifications,
  });

  final int totalCount;
  final int filteredCount;
  final bool isFiltered;
  final bool isLoading;
  final bool hasError;
  final int unreadCount;
  final VoidCallback? onOpenNotifications;

  String _countLabel() {
    if (isLoading) return 'Loading activity...';
    if (hasError) return 'Activity unavailable';
    if (isFiltered) {
      return '$filteredCount of $totalCount '
          '${totalCount == 1 ? 'record' : 'records'}';
    }
    return '$totalCount ${totalCount == 1 ? 'record' : 'records'}';
  }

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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Account activity',
                              style: typography.pageTitle.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'A chronological record of your account.',
                              style: typography.bodyMuted.copyWith(
                                color: colors.heroTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onOpenNotifications != null) ...[
                        const SizedBox(width: AppSpacing.md),
                        _HeroNotificationsButton(
                          unreadCount: unreadCount,
                          onTap: onOpenNotifications!,
                        ),
                      ],
                    ],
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
                        Icon(
                          Icons.receipt_long_rounded,
                          size: AppSpacing.iconXs,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          _countLabel(),
                          style: typography.captionStrong.copyWith(
                            color: colors.onPrimary,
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

class _HeroNotificationsButton extends StatelessWidget {
  const _HeroNotificationsButton({
    required this.unreadCount,
    required this.onTap,
  });

  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      label: unreadCount > 0
          ? 'Notifications, $unreadCount unread'
          : 'Notifications',
      child: Tooltip(
        message: 'Notifications',
        child: Material(
          color: colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: AppSpacing.iconBadgeSize,
              height: AppSpacing.iconBadgeSize,
              decoration: BoxDecoration(
                color: colors.heroSurface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.heroBorder,
                  width: AppSpacing.borderHairline,
                ),
              ),
              alignment: Alignment.center,
              child: Badge(
                isLabelVisible: unreadCount > 0,
                backgroundColor: colors.heroAccent,
                textColor: colors.onHeroAccent,
                label: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  style: typography.captionStrong.copyWith(
                    color: colors.onHeroAccent,
                  ),
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: AppSpacing.iconMd,
                  color: colors.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityFilterPillBar extends StatelessWidget {
  const _ActivityFilterPillBar({
    required this.selected,
    required this.onChanged,
  });

  final ActivityFilter selected;
  final ValueChanged<ActivityFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: colors.border,
          width: AppSpacing.borderHairline,
        ),
      ),
      child: Row(
        children: ActivityFilter.values.map((filter) {
          final isSelected = filter == selected;
          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label: filter.label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(filter),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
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
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      filter.label,
                      style: isSelected
                          ? typography.tabLabelActive
                          : typography.tabLabel,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ActivityItemCard extends StatelessWidget {
  const _ActivityItemCard({required this.item, this.onTap});

  final ActivityItem item;
  final VoidCallback? onTap;

  _CategoryBadgeStyle _badgeStyle(AppSemanticColors colors) {
    return switch (item.category) {
      'deposit' => _CategoryBadgeStyle(
        icon: Icons.arrow_downward_rounded,
        backgroundColor: colors.successSurface,
        iconColor: colors.success,
      ),
      'withdrawal' => _CategoryBadgeStyle(
        icon: Icons.arrow_upward_rounded,
        backgroundColor: colors.warningSurface,
        iconColor: colors.warning,
      ),
      'subscription' => _CategoryBadgeStyle(
        icon: Icons.workspace_premium_outlined,
        backgroundColor: colors.accentTintSurface,
        iconColor: colors.primary,
      ),
      'investment' => _CategoryBadgeStyle(
        icon: Icons.pie_chart_outline_rounded,
        backgroundColor: colors.accentTintSurface,
        iconColor: colors.primary,
      ),
      'performance' => _CategoryBadgeStyle(
        icon: Icons.insights_rounded,
        backgroundColor: colors.infoSurface,
        iconColor: colors.primary,
      ),
      'security' => _CategoryBadgeStyle(
        icon: Icons.shield_outlined,
        backgroundColor: colors.warningSurface,
        iconColor: colors.warning,
      ),
      _ => _CategoryBadgeStyle(
        icon: Icons.receipt_long_rounded,
        backgroundColor: colors.accentTintSurface,
        iconColor: colors.primary,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final badge = _badgeStyle(colors);
    final timestamp = AppFormatters.formatDateTime(item.createdAt);
    final hasAmount = item.amountLabel != null && item.amountLabel!.isNotEmpty;
    final amountColor = hasAmount && item.amountLabel!.trim().startsWith('+')
        ? colors.success
        : colors.textPrimary;

    return XfxCard(
      elevated: true,
      borderRadius: AppSpacing.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: typography.cardTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasAmount) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        item.amountLabel!,
                        style: typography.financialRow.copyWith(
                          color: amountColor,
                        ),
                        textAlign: TextAlign.end,
                      ),
                    ],
                  ],
                ),
                if (item.subtitle.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    item.subtitle,
                    style: typography.bodyMuted,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  timestamp,
                  style: typography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.iconSm,
              color: colors.textMuted,
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBadgeStyle {
  const _CategoryBadgeStyle({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
}
