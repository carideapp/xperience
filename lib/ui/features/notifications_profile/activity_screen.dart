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
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final items = vm.filteredActivities;

        return XfxScaffold(
          appBar: XfxAppBar(
            showBrandTitle: true,
            actions: [
              if (widget.onOpenNotifications != null)
                IconButton(
                  onPressed: widget.onOpenNotifications,
                  tooltip: 'Notifications',
                  icon: Badge(
                    isLabelVisible: vm.unreadCount > 0,
                    backgroundColor: colors.primary,
                    label: Text(
                      vm.unreadCount > 99 ? '99+' : '${vm.unreadCount}',
                      style: typography.caption.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      color: colors.textPrimary,
                      size: AppSpacing.iconMd,
                    ),
                  ),
                ),
            ],
          ),
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: () async => vm.refreshActivity(),
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                Text('Account activity', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'A chronological record of your account.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxSegmentedTabs<ActivityFilter>(
                  items: ActivityFilter.values,
                  selected: vm.activityFilter,
                  labelBuilder: (item) => item.label,
                  onChanged: vm.setActivityFilter,
                ),
                const SizedBox(height: AppSpacing.md),
                if (vm.activityLoading)
                  const XfxStateView(
                    kind: XfxStateKind.loading,
                    message: 'Loading account activity...',
                  )
                else if (vm.activityError != null)
                  XfxStateView.fromException(
                    vm.activityError!,
                    onRetry: vm.refreshActivity,
                  )
                else if (vm.allActivities.isEmpty)
                  const XfxStateView(
                    kind: XfxStateKind.empty,
                    title: 'No account activity yet',
                    message:
                        'Deposits, investments, withdrawals, and security events will appear here.',
                  )
                else if (items.isEmpty)
                  XfxStateView(
                    kind: XfxStateKind.noResults,
                    title: 'No matching activity',
                    message:
                        'There are no records in this category yet.',
                    actionLabel: 'Show all activity',
                    onAction: () => vm.setActivityFilter(ActivityFilter.all),
                  )
                else ...[
                  ...items.map(
                    (item) => _ActivityRow(
                      item: item,
                      onTap: widget.onActivityTap != null
                          ? () => widget.onActivityTap!(item)
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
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
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.item,
    this.onTap,
  });

  final ActivityItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final timestamp = AppFormatters.formatDateTime(item.createdAt);
    final parts = <String>[
      timestamp,
      if (item.amountLabel != null && item.amountLabel!.isNotEmpty)
        item.amountLabel!,
      if (item.subtitle.isNotEmpty) item.subtitle,
    ];

    return XfxNavRow(
      title: item.title,
      subtitle: parts.join(' · '),
      onTap: onTap,
    );
  }
}
