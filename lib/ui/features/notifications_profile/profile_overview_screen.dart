import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'account_settings_screens.dart';
import 'notifications_profile_view_model.dart';
import 'personal_info_screens.dart';
import 'support_and_closure_screens.dart';

class ProfileOverviewScreen extends StatefulWidget {
  const ProfileOverviewScreen({
    super.key,
    required this.viewModel,
    this.onOpenSecurityCentre,
    this.onOpenKyc,
    this.onOpenBankAccounts,
    this.onOpenReferrals,
    this.onSignedOut,
  });

  final NotificationsProfileViewModel viewModel;
  final VoidCallback? onOpenSecurityCentre;
  final VoidCallback? onOpenKyc;
  final VoidCallback? onOpenBankAccounts;
  final VoidCallback? onOpenReferrals;
  final VoidCallback? onSignedOut;

  @override
  State<ProfileOverviewScreen> createState() => _ProfileOverviewScreenState();
}

class _ProfileOverviewScreenState extends State<ProfileOverviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.viewModel.startListening();
      }
    });
  }

  (String label, XfxBadgeTone tone) _kycBadge(String status) {
    return switch (status.toLowerCase()) {
      'verified' => ('Verified', XfxBadgeTone.success),
      'pending' || 'under_review' => ('Under review', XfxBadgeTone.warning),
      'rejected' || 'expired' => ('Action needed', XfxBadgeTone.error),
      _ => ('Not started', XfxBadgeTone.neutral),
    };
  }

  Future<void> _signOut() async {
    final ok = await widget.viewModel.signOut();
    if (ok && mounted) {
      widget.onSignedOut?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final profile = vm.profile;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: RefreshIndicator(
            color: colors.primary,
            onRefresh: () async => vm.refreshProfile(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                if (vm.profileLoading)
                  const XfxCard(
                    elevated: true,
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: XfxStateView(
                      kind: XfxStateKind.loading,
                      message: 'Loading your profile...',
                    ),
                  )
                else if (vm.profileError != null)
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: XfxStateView.fromException(
                      vm.profileError!,
                      onRetry: vm.refreshProfile,
                    ),
                  )
                else if (profile == null)
                  const XfxCard(
                    elevated: true,
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: XfxStateView(
                      kind: XfxStateKind.unavailable,
                      title: 'Profile unavailable',
                      message:
                          'Unable to retrieve your account information. Please try again.',
                    ),
                  )
                else
                  _ProfileBody(
                    profile: profile,
                    kycBadge: _kycBadge(profile.kycStatus),
                    viewModel: vm,
                    onOpenSecurityCentre: widget.onOpenSecurityCentre,
                    onOpenKyc: widget.onOpenKyc,
                    onOpenBankAccounts: widget.onOpenBankAccounts,
                    onOpenReferrals: widget.onOpenReferrals,
                    onSignedOut: widget.onSignedOut,
                  ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                XfxButton(
                  label: 'Sign out',
                  variant: XfxButtonVariant.outline,
                  icon: Icons.logout_rounded,
                  isLoading: vm.isSubmitting,
                  onPressed: _signOut,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.profile,
    required this.kycBadge,
    required this.viewModel,
    this.onOpenSecurityCentre,
    this.onOpenKyc,
    this.onOpenBankAccounts,
    this.onOpenReferrals,
    this.onSignedOut,
  });

  final UserProfile profile;
  final (String, XfxBadgeTone) kycBadge;
  final NotificationsProfileViewModel viewModel;
  final VoidCallback? onOpenSecurityCentre;
  final VoidCallback? onOpenKyc;
  final VoidCallback? onOpenBankAccounts;
  final VoidCallback? onOpenReferrals;
  final VoidCallback? onSignedOut;

  @override
  Widget build(BuildContext context) {
    final accountItems = <_ProfileMenuItemData>[
      _ProfileMenuItemData(
        icon: Icons.person_outline_rounded,
        title: 'Personal information',
        subtitle: 'Contact details and address',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PersonalInformationScreen(viewModel: viewModel),
          ),
        ),
      ),
      _ProfileMenuItemData(
        icon: Icons.verified_user_outlined,
        title: 'Identity verification',
        subtitle: kycBadge.$1,
        trailing: XfxStatusBadge(label: kycBadge.$1, tone: kycBadge.$2),
        onTap: onOpenKyc,
      ),
      if (onOpenSecurityCentre != null)
        _ProfileMenuItemData(
          icon: Icons.shield_outlined,
          title: 'Security Centre',
          subtitle: 'Passkeys, MFA and trusted devices',
          onTap: onOpenSecurityCentre,
        ),
    ];

    final financeItems = <_ProfileMenuItemData>[
      if (onOpenBankAccounts != null)
        _ProfileMenuItemData(
          icon: Icons.account_balance_outlined,
          title: 'Bank accounts',
          subtitle: 'Linked payout accounts',
          onTap: onOpenBankAccounts,
        ),
      if (onOpenReferrals != null)
        _ProfileMenuItemData(
          icon: Icons.card_giftcard_outlined,
          title: 'Referrals',
          subtitle: 'Invite friends and track referral rewards',
          onTap: onOpenReferrals,
        ),
    ];

    final preferencesItems = <_ProfileMenuItemData>[
      _ProfileMenuItemData(
        icon: Icons.tune_rounded,
        title: 'Account settings',
        subtitle: 'Preferences, privacy and legal',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AccountSettingsScreen(
              viewModel: viewModel,
              onSignedOut: onSignedOut,
            ),
          ),
        ),
      ),
      _ProfileMenuItemData(
        icon: Icons.help_outline_rounded,
        title: 'Help and support',
        subtitle: 'Find answers or contact the team',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HelpAndSupportScreen(viewModel: viewModel),
          ),
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroProfileCard(
          profile: profile,
          kycBadge: kycBadge,
          onOpenKyc: onOpenKyc,
          onEditProfile: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EditProfileScreen(viewModel: viewModel),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ProfileSectionGroup(
          title: 'Account & security',
          items: accountItems,
        ),
        if (financeItems.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _ProfileSectionGroup(
            title: 'Banking & rewards',
            items: financeItems,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _ProfileSectionGroup(
          title: 'Preferences & support',
          items: preferencesItems,
        ),
      ],
    );
  }
}

class _HeroProfileCard extends StatelessWidget {
  const _HeroProfileCard({
    required this.profile,
    required this.kycBadge,
    this.onOpenKyc,
    this.onEditProfile,
  });

  final UserProfile profile;
  final (String, XfxBadgeTone) kycBadge;
  final VoidCallback? onOpenKyc;
  final VoidCallback? onEditProfile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final displayName =
        profile.fullName.isEmpty ? 'Account holder' : profile.fullName;

    final statusDotColor = switch (kycBadge.$2) {
      XfxBadgeTone.success => colors.heroAccent,
      XfxBadgeTone.warning => colors.warning,
      XfxBadgeTone.error => colors.error,
      _ => colors.heroTextMuted,
    };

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
                  width: AppSpacing.huge * 3.0,
                  height: AppSpacing.huge * 3.0,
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
                  width: AppSpacing.huge * 2.4,
                  height: AppSpacing.huge * 2.4,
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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: AppSpacing.quickActionTileSize,
                        height: AppSpacing.quickActionTileSize,
                        decoration: BoxDecoration(
                          color: colors.heroSurface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.heroBorder,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          profile.initials,
                          style: typography.sectionTitle.copyWith(
                            color: colors.heroAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              displayName,
                              style: typography.sectionTitle.copyWith(
                                color: colors.onPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (profile.email.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                profile.email,
                                style: typography.bodyMuted.copyWith(
                                  color: colors.heroTextMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (profile.phoneNumber.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                profile.phoneNumber,
                                style: typography.caption.copyWith(
                                  color: colors.heroTextMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Flexible(
                        child: Material(
                          color: colors.transparent,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          child: InkWell(
                            onTap: onOpenKyc,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                            child: Container(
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
                                  Container(
                                    width: AppSpacing.sm,
                                    height: AppSpacing.sm,
                                    decoration: BoxDecoration(
                                      color: statusDotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Flexible(
                                    child: Text(
                                      'KYC · ${kycBadge.$1}',
                                      style: typography.captionStrong.copyWith(
                                        color: colors.onPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (onOpenKyc != null) ...[
                                    const SizedBox(width: AppSpacing.xxs),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: AppSpacing.iconXs,
                                      color: colors.heroTextMuted,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Material(
                        color: colors.transparent,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        child: InkWell(
                          onTap: onEditProfile,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: colors.heroAccent,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusPill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: AppSpacing.iconXs,
                                  color: colors.onHeroAccent,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  'Edit profile',
                                  style: typography.captionStrong.copyWith(
                                    color: colors.onHeroAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(
                        color: colors.heroBorder,
                        width: AppSpacing.borderHairline,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _HeroMetaColumn(
                            label: 'Account ID',
                            value: profile.uid,
                          ),
                        ),
                        Container(
                          width: AppSpacing.borderHairline,
                          height: AppSpacing.xl,
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          color: colors.heroBorder,
                        ),
                        Expanded(
                          child: _HeroMetaColumn(
                            label: 'Member since',
                            value: AppFormatters.formatDate(profile.createdAt),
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

class _HeroMetaColumn extends StatelessWidget {
  const _HeroMetaColumn({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(color: colors.heroTextMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value,
          style: typography.captionStrong.copyWith(color: colors.onPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ProfileMenuItemData {
  const _ProfileMenuItemData({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
}

class _ProfileSectionGroup extends StatelessWidget {
  const _ProfileSectionGroup({
    required this.title,
    required this.items,
  });

  final String title;
  final List<_ProfileMenuItemData> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Text(
            title,
            style: typography.captionStrong.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
        XfxCard(
          elevated: true,
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < items.length; i++)
                  _ProfileMenuRow(
                    item: items[i],
                    showDivider: i < items.length - 1,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.item,
    required this.showDivider,
  });

  final _ProfileMenuItemData item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: colors.transparent,
          child: InkWell(
            onTap: item.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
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
                      item.icon,
                      size: AppSpacing.iconSm,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.title,
                          style: typography.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          item.subtitle,
                          style: typography.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (item.trailing != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    item.trailing!,
                  ],
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            color: colors.border,
            height: AppSpacing.borderHairline,
            indent: AppSpacing.lg + AppSpacing.iconBadgeSize + AppSpacing.md,
            endIndent: AppSpacing.lg,
          ),
      ],
    );
  }
}
