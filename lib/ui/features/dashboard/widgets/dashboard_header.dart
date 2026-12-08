import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

/// Top dashboard header displaying the investor initials avatar, time-of-day
/// greeting, and notification bell with unread indicator.
///
/// Supports [onHero] styling when rendered inside the emerald hero balance card.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.greeting,
    required this.initials,
    required this.unreadNotificationsCount,
    this.onNotificationsTap,
    this.onProfileTap,
    this.onHero = false,
  });

  final String greeting;
  final String initials;
  final int unreadNotificationsCount;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onProfileTap;
  final bool onHero;

  /// Splits `"Good morning, Alex"` into `("Good morning", "Alex")` so the hero
  /// header can render a friendly two-line greeting without changing ViewModel
  /// contracts.
  (String, String?) _splitGreeting(String raw) {
    final idx = raw.indexOf(',');
    if (idx <= 0 || idx >= raw.length - 1) return (raw, null);
    final prefix = raw.substring(0, idx).trim();
    final name = raw.substring(idx + 1).trim();
    if (name.isEmpty) return (prefix, null);
    return (prefix, name);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final (greetingPrefix, firstName) = _splitGreeting(greeting);

    final avatarBg = onHero ? colors.heroSurface : colors.primary;
    final avatarFg = onHero ? colors.heroAccent : colors.onPrimary;
    final avatarBorder = onHero
        ? Border.all(color: colors.heroBorder, width: AppSpacing.borderHairline)
        : null;

    final actionBg = onHero ? colors.heroSurface : colors.surface;
    final actionIconColor = onHero ? colors.onPrimary : colors.textPrimary;
    final actionBorder = onHero
        ? Border.all(color: colors.heroBorder, width: AppSpacing.borderHairline)
        : Border.all(color: colors.border, width: AppSpacing.borderHairline);

    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Open profile',
          child: InkWell(
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: Container(
              width: AppSpacing.avatarMd,
              height: AppSpacing.avatarMd,
              decoration: BoxDecoration(
                color: avatarBg,
                shape: BoxShape.circle,
                border: avatarBorder,
              ),
              alignment: Alignment.center,
              child: Text(
                initials.isEmpty ? '?' : initials,
                style: typography.buttonCompact.copyWith(color: avatarFg),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: firstName != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$greetingPrefix!',
                      style: typography.caption.copyWith(
                        color: onHero
                            ? colors.heroTextMuted
                            : colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      firstName,
                      style: typography.sectionTitle.copyWith(
                        color: onHero ? colors.onPrimary : colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                )
              : Text(
                  greetingPrefix,
                  style: typography.sectionTitle.copyWith(
                    color: onHero ? colors.onPrimary : colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: unreadNotificationsCount > 0
              ? 'Notifications, $unreadNotificationsCount unread'
              : 'Notifications',
          child: InkWell(
            onTap: onNotificationsTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: Container(
              width: AppSpacing.iconBadgeSize,
              height: AppSpacing.iconBadgeSize,
              decoration: BoxDecoration(
                color: actionBg,
                shape: BoxShape.circle,
                border: actionBorder,
              ),
              alignment: Alignment.center,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: AppSpacing.iconMd,
                    color: actionIconColor,
                  ),
                  if (unreadNotificationsCount > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: AppSpacing.sm,
                        height: AppSpacing.sm,
                        decoration: BoxDecoration(
                          color: onHero ? colors.heroAccent : colors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: onHero
                                ? colors.heroGradientStart
                                : colors.background,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
