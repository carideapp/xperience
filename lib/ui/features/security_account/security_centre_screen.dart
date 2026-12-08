import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'kyc_screens.dart';
import 'mfa_recovery_screens.dart';
import 'passkeys_screens.dart';
import 'password_security_screens.dart';
import 'security_account_viewmodel.dart';
import 'security_activity_screens.dart';
import 'sessions_devices_screens.dart';
import 'transaction_pin_screens.dart';

/// Semantic tone for tinted icon badges used across Security & KYC screens.
enum SecurityBadgeTone { primary, success, warning, error, neutral }

/// Tinted rounded icon badge matching the Dashboard & Profile aesthetic.
class SecurityIconBadge extends StatelessWidget {
  const SecurityIconBadge({
    super.key,
    required this.icon,
    this.tone = SecurityBadgeTone.primary,
  });

  final IconData icon;
  final SecurityBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (bg, fg) = switch (tone) {
      SecurityBadgeTone.primary => (colors.accentTintSurface, colors.primary),
      SecurityBadgeTone.success => (colors.successSurface, colors.success),
      SecurityBadgeTone.warning => (colors.warningSurface, colors.warning),
      SecurityBadgeTone.error => (colors.errorSurface, colors.error),
      SecurityBadgeTone.neutral => (colors.surface, colors.textSecondary),
    };

    return Container(
      width: AppSpacing.iconBadgeSize,
      height: AppSpacing.iconBadgeSize,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: AppSpacing.iconSm,
        color: fg,
      ),
    );
  }
}

/// Metadata column item rendered inside [SecurityHeroMetaStrip].
class SecurityHeroMetaItem {
  const SecurityHeroMetaItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;
}

/// Frosted metadata strip displayed at the bottom of [SecurityHeroCard].
class SecurityHeroMetaStrip extends StatelessWidget {
  const SecurityHeroMetaStrip({
    super.key,
    required this.items,
  });

  final List<SecurityHeroMetaItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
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
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: AppSpacing.borderHairline,
                height: AppSpacing.xl,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                color: colors.heroBorder,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    items[i].label,
                    style: typography.caption.copyWith(
                      color: colors.heroTextMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    items[i].value,
                    style: typography.captionStrong.copyWith(
                      color: colors.onPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Emerald gradient hero header card shared across Security & KYC screens.
class SecurityHeroCard extends StatelessWidget {
  const SecurityHeroCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.statusLabel,
    this.statusTone = XfxBadgeTone.success,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? statusLabel;
  final XfxBadgeTone statusTone;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final statusDotColor = switch (statusTone) {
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
                        width: AppSpacing.avatarMd,
                        height: AppSpacing.avatarMd,
                        decoration: BoxDecoration(
                          color: colors.heroSurface,
                          shape: BoxShape.circle,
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
                      if (statusLabel != null) ...[
                        const Spacer(),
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
                              Container(
                                width: AppSpacing.sm,
                                height: AppSpacing.sm,
                                decoration: BoxDecoration(
                                  color: statusDotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                statusLabel!,
                                style: typography.captionStrong.copyWith(
                                  color: colors.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    title,
                    style: typography.sectionTitle.copyWith(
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
                    const SizedBox(height: AppSpacing.lg),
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

/// Row descriptor for [SecuritySectionGroup].
class SecurityMenuItem {
  const SecurityMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.tone = SecurityBadgeTone.primary,
    this.trailing,
    this.onTap,
    this.showChevron,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final SecurityBadgeTone tone;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool? showChevron;
}

/// Elevated grouped list card matching `_ProfileSectionGroup`.
class SecuritySectionGroup extends StatelessWidget {
  const SecuritySectionGroup({
    super.key,
    this.title,
    required this.items,
  });

  final String? title;
  final List<SecurityMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              title!,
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
                  _SecurityMenuRow(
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

class _SecurityMenuRow extends StatelessWidget {
  const _SecurityMenuRow({
    required this.item,
    required this.showDivider,
  });

  final SecurityMenuItem item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final displayChevron = item.showChevron ?? (item.onTap != null);

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          SecurityIconBadge(icon: item.icon, tone: item.tone),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.title,
                  style: typography.cardTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  item.subtitle,
                  style: typography.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (item.trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            item.trailing!,
          ],
          if (displayChevron) ...[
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.onTap != null)
          Material(
            color: colors.transparent,
            child: InkWell(
              onTap: item.onTap,
              child: rowContent,
            ),
          )
        else
          rowContent,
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

/// Elevated information/status card with a tinted leading icon badge.
class SecurityInfoCard extends StatelessWidget {
  const SecurityInfoCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.tone = SecurityBadgeTone.primary,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? body;
  final SecurityBadgeTone tone;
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
          SecurityIconBadge(icon: icon, tone: tone),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: typography.cardTitle),
                if (body != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(body!, style: typography.bodyMuted),
                ],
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

/// Main Security Centre overview screen.
class SecurityCentreScreen extends StatelessWidget {
  const SecurityCentreScreen({
    super.key,
    this.onContactSupport,
  });

  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(context, vm, colors, typography),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SecurityAccountViewModel vm,
    AppSemanticColors colors,
    AppTypographyExtension typography,
  ) {
    if (vm.isLoadingOverview && vm.overview == null) {
      return const Padding(
        padding: AppSpacing.screenPadding,
        child: Center(
          child: XfxCard(
            elevated: true,
            padding: EdgeInsets.all(AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading security details...',
            ),
          ),
        ),
      );
    }

    if (vm.overviewError != null && vm.overview == null) {
      return SecurityErrorScreen(
        error: vm.overviewError!,
        onRetry: vm.retryAll,
        onContactSupport: onContactSupport,
      );
    }

    final overview = vm.overview;
    if (overview == null) {
      return Padding(
        padding: AppSpacing.screenPadding,
        child: Center(
          child: XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.unavailable,
              title: 'Security details unavailable',
              message:
                  'Unable to retrieve your security configuration right now.',
              actionLabel: 'Try again',
              onAction: vm.retryAll,
            ),
          ),
        ),
      );
    }

    final protectionParts = <String>[
      if (overview.passkeyCount > 0) 'Passkey enabled',
      if (overview.mfaEnabled) 'Authenticator enabled',
    ];
    final protectionSummary = protectionParts.isEmpty
        ? 'Add an authenticator or passkey to strengthen sign-in protection.'
        : protectionParts.join(' · ');

    final hasStrongProtection =
        overview.mfaEnabled || overview.passkeyCount > 0;

    final kycStatus = vm.kycRecord?.status ?? vm.profile?.kycStatus;
    final (kycSubtitle, kycBadgeLabel, kycBadgeTone, kycIconTone) =
        switch (kycStatus) {
      'verified' => (
          'Verified',
          'Verified',
          XfxBadgeTone.success,
          SecurityBadgeTone.success,
        ),
      'pending' || 'under_review' => (
          'Verification in progress',
          'In review',
          XfxBadgeTone.warning,
          SecurityBadgeTone.warning,
        ),
      'rejected' || 'expired' => (
          'Action required · Resubmit document',
          'Action needed',
          XfxBadgeTone.error,
          SecurityBadgeTone.error,
        ),
      'not_started' => (
          'Not started · Verify your identity',
          'Not started',
          XfxBadgeTone.neutral,
          SecurityBadgeTone.primary,
        ),
      _ => (
          'Status unavailable',
          'Unavailable',
          XfxBadgeTone.neutral,
          SecurityBadgeTone.neutral,
        ),
    };

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () async => vm.retryAll(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          SecurityHeroCard(
            icon: Icons.shield_outlined,
            title: 'Security Centre',
            subtitle: protectionSummary,
            statusLabel:
                hasStrongProtection ? 'Protection active' : 'Action suggested',
            statusTone: hasStrongProtection
                ? XfxBadgeTone.success
                : XfxBadgeTone.warning,
            footer: SecurityHeroMetaStrip(
              items: [
                SecurityHeroMetaItem(
                  label: 'Active sessions',
                  value:
                      '${overview.activeSessionsCount} ${overview.activeSessionsCount == 1 ? 'device' : 'devices'}',
                ),
                SecurityHeroMetaItem(
                  label: 'Identity (KYC)',
                  value: kycBadgeLabel,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SecuritySectionGroup(
            title: 'Sign-in & authentication',
            items: [
              SecurityMenuItem(
                icon: Icons.lock_outline_rounded,
                title: 'Password',
                subtitle: overview.lastPasswordChangedAt != null
                    ? 'Last changed ${AppFormatters.formatDate(overview.lastPasswordChangedAt)}'
                    : 'Change your account password',
                onTap: () => _push(context, vm, const ChangePasswordScreen()),
              ),
              SecurityMenuItem(
                icon: Icons.verified_user_outlined,
                tone: overview.mfaEnabled
                    ? SecurityBadgeTone.success
                    : SecurityBadgeTone.warning,
                title: 'Authenticator MFA',
                subtitle: overview.mfaEnabled
                    ? 'Enabled · Manage verification'
                    : 'Not enabled · Set up authenticator',
                trailing: XfxStatusBadge(
                  label: overview.mfaEnabled ? 'Enabled' : 'Off',
                  tone: overview.mfaEnabled
                      ? XfxBadgeTone.success
                      : XfxBadgeTone.warning,
                ),
                onTap: () => _push(context, vm, const MfaManagementScreen()),
              ),
              SecurityMenuItem(
                icon: Icons.fingerprint_rounded,
                tone: overview.passkeyCount > 0
                    ? SecurityBadgeTone.success
                    : SecurityBadgeTone.primary,
                title: 'Passkeys',
                subtitle: overview.passkeyCount == 0
                    ? 'No passkeys saved'
                    : '${overview.passkeyCount} saved ${overview.passkeyCount == 1 ? 'passkey' : 'passkeys'}',
                onTap: () => _push(context, vm, const PasskeysScreen()),
              ),
              SecurityMenuItem(
                icon: Icons.key_outlined,
                tone: overview.unusedRecoveryCodesCount > 0
                    ? SecurityBadgeTone.primary
                    : SecurityBadgeTone.warning,
                title: 'Recovery codes',
                subtitle: overview.unusedRecoveryCodesCount > 0
                    ? '${overview.unusedRecoveryCodesCount} unused one-time codes'
                    : 'No unused recovery codes',
                onTap: () =>
                    _push(context, vm, const RecoveryCodeManagementScreen()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SecuritySectionGroup(
            title: 'Transactions & identity',
            items: [
              SecurityMenuItem(
                icon: Icons.pin_outlined,
                tone: overview.transactionPinEnabled
                    ? SecurityBadgeTone.success
                    : SecurityBadgeTone.warning,
                title: 'Transaction PIN',
                subtitle: overview.transactionPinEnabled
                    ? 'Enabled · Change or recover'
                    : 'Not set · Create a 6-digit PIN',
                trailing: XfxStatusBadge(
                  label: overview.transactionPinEnabled ? 'Active' : 'Not set',
                  tone: overview.transactionPinEnabled
                      ? XfxBadgeTone.success
                      : XfxBadgeTone.warning,
                ),
                onTap: () =>
                    _push(context, vm, const TransactionPinSettingsScreen()),
              ),
              SecurityMenuItem(
                icon: Icons.badge_outlined,
                tone: kycIconTone,
                title: 'Identity verification (KYC)',
                subtitle: kycSubtitle,
                trailing: XfxStatusBadge(
                  label: kycBadgeLabel,
                  tone: kycBadgeTone,
                ),
                onTap: () => _push(context, vm, const KycEntryScreen()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SecuritySectionGroup(
            title: 'Devices & activity',
            items: [
              SecurityMenuItem(
                icon: Icons.devices_outlined,
                title: 'Active sessions',
                subtitle:
                    '${overview.activeSessionsCount} ${overview.activeSessionsCount == 1 ? 'session' : 'sessions'} · Review access',
                onTap: () => _push(context, vm, const ActiveSessionsScreen()),
              ),
              SecurityMenuItem(
                icon: Icons.phonelink_lock_outlined,
                title: 'Trusted devices',
                subtitle: overview.trustedDevicesCount <= 1
                    ? 'Only this device is trusted'
                    : '${overview.trustedDevicesCount} recognised devices',
                onTap: () => _push(
                  context,
                  vm,
                  TrustedDevicesScreen(onContactSupport: onContactSupport),
                ),
              ),
              SecurityMenuItem(
                icon: Icons.history_rounded,
                title: 'Recent security activity',
                subtitle: 'View sign-ins and changes',
                onTap: () => _push(context, vm, const SecurityActivityScreen()),
              ),
              SecurityMenuItem(
                icon: Icons.tune_rounded,
                title: 'Account protection settings',
                subtitle: 'Additional authentication preferences',
                onTap: () =>
                    _push(context, vm, const AccountProtectionScreen()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Sign out other devices',
            icon: Icons.logout_rounded,
            isLoading: vm.isSubmitting,
            onPressed: overview.activeSessionsCount > 1
                ? () => _push(
                      context,
                      vm,
                      const SignOutVerificationScreen(),
                    )
                : null,
          ),
          if (overview.activeSessionsCount <= 1) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'No other active sessions to sign out.',
              style: typography.caption,
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  void _push(
    BuildContext context,
    SecurityAccountViewModel vm,
    Widget screen,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: screen,
        ),
      ),
    );
  }
}

/// Account protection settings screen.
class AccountProtectionScreen extends StatefulWidget {
  const AccountProtectionScreen({super.key});

  @override
  State<AccountProtectionScreen> createState() =>
      _AccountProtectionScreenState();
}

class _AccountProtectionScreenState extends State<AccountProtectionScreen> {
  String? _statusMessage;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    final biometricSubtitle = switch (vm.biometricSupported) {
      null => 'Checking device capability...',
      false => 'Not available on this device',
      true => vm.biometricUnlockEnabled
          ? 'Enabled · This device'
          : 'Available · Tap to enable',
    };

    final hasSensitiveVerification = vm.overview?.mfaEnabled == true ||
        vm.overview?.transactionPinEnabled == true;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.gpp_good_outlined,
              title: 'Account protection settings',
              subtitle: 'Additional safeguards for account access.',
              statusLabel: vm.biometricUnlockEnabled
                  ? 'Biometrics on'
                  : 'Safeguards active',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Protection controls',
              items: [
                SecurityMenuItem(
                  icon: Icons.fingerprint_rounded,
                  tone: vm.biometricUnlockEnabled
                      ? SecurityBadgeTone.success
                      : SecurityBadgeTone.primary,
                  title: 'Biometric unlock',
                  subtitle: biometricSubtitle,
                  showChevron: false,
                  trailing: Switch.adaptive(
                    value: vm.biometricUnlockEnabled,
                    activeTrackColor: colors.primary,
                    onChanged: vm.biometricSupported == true
                        ? (val) async {
                            if (val) {
                              final ok =
                                  await vm.authenticateWithDeviceBiometrics(
                                reason:
                                    'Authenticate to enable biometric unlock on this device.',
                              );
                              if (ok && mounted) {
                                setState(() {
                                  _statusMessage =
                                      'Biometric unlock enabled on this device.';
                                });
                              }
                            } else {
                              vm.setBiometricUnlockEnabled(false);
                              setState(() {
                                _statusMessage =
                                    'Biometric unlock disabled on this device.';
                              });
                            }
                          }
                        : null,
                  ),
                ),
                const SecurityMenuItem(
                  icon: Icons.devices_other_rounded,
                  tone: SecurityBadgeTone.success,
                  title: 'New device verification',
                  subtitle: 'Always required',
                  showChevron: false,
                  trailing: XfxStatusBadge(
                    label: 'Always on',
                    tone: XfxBadgeTone.success,
                  ),
                ),
                SecurityMenuItem(
                  icon: Icons.verified_user_outlined,
                  tone: hasSensitiveVerification
                      ? SecurityBadgeTone.success
                      : SecurityBadgeTone.warning,
                  title: 'Sensitive-action verification',
                  subtitle: hasSensitiveVerification
                      ? 'Enabled'
                      : 'Requires MFA or Transaction PIN',
                  showChevron: false,
                  trailing: XfxStatusBadge(
                    label: hasSensitiveVerification ? 'Enabled' : 'Setup needed',
                    tone: hasSensitiveVerification
                        ? XfxBadgeTone.success
                        : XfxBadgeTone.warning,
                  ),
                ),
                const SecurityMenuItem(
                  icon: Icons.notifications_active_outlined,
                  tone: SecurityBadgeTone.success,
                  title: 'Security alerts',
                  subtitle: 'Always on',
                  showChevron: false,
                  trailing: XfxStatusBadge(
                    label: 'Always on',
                    tone: XfxBadgeTone.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Essential protections cannot be turned off for financial actions.',
              style: typography.bodyMuted,
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                message: _statusMessage!,
                variant: XfxBannerVariant.success,
              ),
            ],
            if (vm.actionError != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                message: vm.actionError!.message,
                variant: XfxBannerVariant.error,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Reusable security error view matching network, permission denied, server,
/// and validation error designs.
class SecurityErrorScreen extends StatelessWidget {
  const SecurityErrorScreen({
    super.key,
    required this.error,
    this.onRetry,
    this.onContactSupport,
    this.onVerifyIdentity,
  });

  final AppException error;
  final VoidCallback? onRetry;
  final VoidCallback? onContactSupport;
  final VoidCallback? onVerifyIdentity;

  @override
  Widget build(BuildContext context) {
    final (
      icon,
      tone,
      title,
      subtitle,
      cardTitle,
      cardBody,
      primaryLabel,
      primaryAction,
    ) = switch (error.kind) {
      AppErrorKind.network || AppErrorKind.timeout => (
          Icons.wifi_off_rounded,
          SecurityBadgeTone.warning,
          'Couldn\'t load security details',
          'Your current protection settings remain unchanged.',
          'Connection unavailable',
          'Reconnect before making sensitive account changes.',
          'Try again',
          onRetry,
        ),
      AppErrorKind.permissionDenied || AppErrorKind.unauthenticated => (
          Icons.lock_person_outlined,
          SecurityBadgeTone.warning,
          'Additional verification required',
          'This action cannot continue until identity is confirmed.',
          'Account protection',
          'Complete authentication or contact support if you cannot access your verification methods.',
          'Verify identity',
          onVerifyIdentity ?? onRetry,
        ),
      AppErrorKind.validation => (
          Icons.error_outline_rounded,
          SecurityBadgeTone.error,
          'Check your verification code',
          error.message,
          'No financial action is performed on this screen.',
          null,
          'Try again',
          onRetry,
        ),
      _ => (
          Icons.shield_outlined,
          SecurityBadgeTone.error,
          'Security records unavailable',
          'Try again shortly. No security setting or financial record has changed.',
          'No financial action is performed on this screen.',
          null,
          'Retry',
          onRetry,
        ),
    };

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SecurityHeroCard(
            icon: icon,
            title: title,
            subtitle: subtitle,
            statusLabel: 'Protected',
            statusTone: XfxBadgeTone.warning,
          ),
          const SizedBox(height: AppSpacing.lg),
          SecurityInfoCard(
            icon: icon,
            tone: tone,
            title: cardTitle,
            body: cardBody,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (primaryAction != null)
            XfxButton(
              label: primaryLabel,
              onPressed: primaryAction,
            ),
          if (onContactSupport != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Help and support',
              variant: XfxButtonVariant.secondary,
              onPressed: onContactSupport,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
