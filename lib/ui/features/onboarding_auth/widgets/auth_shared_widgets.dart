import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/app_error.dart';
import '../../../../core/widgets/widgets.dart';

/// Masks an email address for display (e.g. `a***@example.com`).
String maskEmailAddress(String email) {
  final parts = email.split('@');
  if (parts.length != 2 || parts[0].isEmpty) return email;
  final local = parts[0];
  final visible = local.substring(0, 1);
  return '$visible***@${parts[1]}';
}

/// Masks a phone number for display (e.g. `+234 *** *** 5678`).
String maskPhoneNumber(String phone) {
  final trimmed = phone.trim();
  if (trimmed.length <= 4) return trimmed;
  final tail = trimmed.substring(trimmed.length - 4);
  final prefix = trimmed.startsWith('+')
      ? trimmed.substring(0, trimmed.length >= 4 ? 4 : 1)
      : '';
  return '$prefix *** *** $tail'.trim();
}

/// Formats remaining seconds as `MM:SS`.
String formatCountdownMmSs(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final minutes = (clamped ~/ 60).toString().padLeft(2, '0');
  final seconds = (clamped % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// Emerald gradient hero banner shared across onboarding and auth screens.
class AuthHeroHeader extends StatelessWidget {
  const AuthHeroHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.leading,
    this.badgeLabel,
    this.emphasizedBadge = false,
    this.footer,
  });

  final String title;
  final String subtitle;
  final IconData? icon;
  final Widget? leading;
  final String? badgeLabel;
  final bool emphasizedBadge;
  final Widget? footer;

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
                  if (leading != null || icon != null || badgeLabel != null) ...[
                    Row(
                      children: [
                        if (leading != null)
                          leading!
                        else if (icon != null)
                          Container(
                            width: AppSpacing.avatarMd,
                            height: AppSpacing.avatarMd,
                            decoration: BoxDecoration(
                              color: colors.heroSurface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                              border: Border.all(
                                color: colors.heroBorder,
                                width: AppSpacing.borderHairline,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              icon,
                              size: AppSpacing.iconMd,
                              color: colors.heroAccent,
                            ),
                          ),
                        if ((leading != null || icon != null) &&
                            badgeLabel != null)
                          const SizedBox(width: AppSpacing.sm),
                        if (badgeLabel != null)
                          Flexible(
                            child: AuthHeroPill(
                              label: badgeLabel!,
                              emphasized: emphasizedBadge,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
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
                  if (footer != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    footer!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact pill displayed inside an emerald hero card.
class AuthHeroPill extends StatelessWidget {
  const AuthHeroPill({
    super.key,
    required this.label,
    this.icon,
    this.emphasized = false,
  });

  final String label;
  final IconData? icon;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final fg = emphasized ? colors.onHeroAccent : colors.onPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: emphasized ? colors.heroAccent : colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: emphasized
            ? null
            : Border.all(
                color: colors.heroBorder,
                width: AppSpacing.borderHairline,
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: AppSpacing.iconXs,
              color: emphasized ? colors.onHeroAccent : colors.heroAccent,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              style: typography.captionStrong.copyWith(color: fg),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded icon badge styled with centralised accent tint tokens.
class AuthIconBadge extends StatelessWidget {
  const AuthIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.iconColor,
  });

  final IconData icon;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: AppSpacing.iconBadgeSize,
      height: AppSpacing.iconBadgeSize,
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.accentTintSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: AppSpacing.iconSm,
        color: iconColor ?? colors.primary,
      ),
    );
  }
}

/// Elevated fintech info card with a leading icon badge.
class AuthInfoCard extends StatelessWidget {
  const AuthInfoCard({
    super.key,
    required this.icon,
    this.title,
    required this.body,
    this.badgeBackground,
    this.badgeIconColor,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String? title;
  final String body;
  final Color? badgeBackground;
  final Color? badgeIconColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthIconBadge(
            icon: icon,
            backgroundColor: badgeBackground,
            iconColor: badgeIconColor,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(title!, style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(body, style: typography.bodyMuted),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Data model for a row inside [AuthActionListCard].
class AuthActionRowItem {
  const AuthActionRowItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool showChevron;
}

/// Elevated grouped action/list card matching the Profile screen list styling.
class AuthActionListCard extends StatelessWidget {
  const AuthActionListCard({
    super.key,
    required this.items,
  });

  final List<AuthActionRowItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              Material(
                color: colors.transparent,
                child: InkWell(
                  onTap: items[i].onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        AuthIconBadge(
                          icon: items[i].icon,
                          backgroundColor: items[i].onTap == null
                              ? colors.surface
                              : colors.accentTintSurface,
                          iconColor: items[i].onTap == null
                              ? colors.textMuted
                              : colors.primary,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                items[i].title,
                                style: typography.cardTitle.copyWith(
                                  color: items[i].onTap == null
                                      ? colors.textMuted
                                      : colors.textPrimary,
                                ),
                              ),
                              if (items[i].subtitle != null) ...[
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  items[i].subtitle!,
                                  style: typography.caption,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (items[i].showChevron) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: AppSpacing.iconSm,
                            color: colors.textMuted,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (i < items.length - 1)
                Divider(
                  color: colors.border,
                  height: AppSpacing.borderHairline,
                  indent:
                      AppSpacing.lg + AppSpacing.iconBadgeSize + AppSpacing.md,
                  endIndent: AppSpacing.lg,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Reusable checkbox row styled strictly with centralised theme tokens.
class AuthCheckboxRow extends StatelessWidget {
  const AuthCheckboxRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.onLabelTap,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final VoidCallback? onLabelTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: AppSpacing.iconLg,
          height: AppSpacing.iconLg,
          child: Checkbox(
            value: value,
            onChanged: (checked) => onChanged(checked ?? false),
            activeColor: colors.primary,
            checkColor: colors.onPrimary,
            side: BorderSide(
              color: colors.border,
              width: AppSpacing.borderFocused,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.xs),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: GestureDetector(
            onTap: onLabelTap ?? () => onChanged(!value),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(label, style: typography.bodyMuted),
            ),
          ),
        ),
      ],
    );
  }
}

/// Inline error banner shown when an auth operation fails.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({
    super.key,
    required this.error,
  });

  final AppException error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: XfxBanner(
        message: error.message,
        variant: error.kind == AppErrorKind.network ||
                error.kind == AppErrorKind.timeout
            ? XfxBannerVariant.warning
            : XfxBannerVariant.error,
        icon: error.kind == AppErrorKind.network ||
                error.kind == AppErrorKind.timeout
            ? Icons.wifi_off_rounded
            : Icons.error_outline_rounded,
      ),
    );
  }
}

/// Shows a neutral confirmation snackbar using centralised theme tokens.
void showAuthSnackBar(BuildContext context, String message) {
  final colors = context.colors;
  final typography = context.typography;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: typography.body.copyWith(color: colors.onPrimary),
      ),
      backgroundColor: colors.textPrimary,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
