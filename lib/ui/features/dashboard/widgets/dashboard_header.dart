import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

/// Top dashboard header displaying the time-of-day greeting, notification bell
/// with unread indicator, and investor initials avatar.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.greeting,
    required this.initials,
    required this.unreadNotificationsCount,
    this.onNotificationsTap,
    this.onProfileTap,
  });

  final String greeting;
  final String initials;
  final int unreadNotificationsCount;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Expanded(
          child: Text(
            greeting,
            style: typography.pageTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        InkWell(
          onTap: onNotificationsTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  size: AppSpacing.iconLg,
                  color: colors.textPrimary,
                ),
                if (unreadNotificationsCount > 0)
                  Positioned(
                    right: AppSpacing.xxs,
                    top: AppSpacing.xxs,
                    child: Container(
                      width: AppSpacing.sm,
                      height: AppSpacing.sm,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.background,
                          width: AppSpacing.borderHairline,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        InkWell(
          onTap: onProfileTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: Container(
            width: AppSpacing.avatarSm,
            height: AppSpacing.avatarSm,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initials.isEmpty ? '?' : initials,
              style: typography.buttonCompact.copyWith(
                color: colors.onPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
