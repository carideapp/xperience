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
      return const XfxStateView(
        kind: XfxStateKind.loading,
        message: 'Loading security details...',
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
      return XfxStateView(
        kind: XfxStateKind.unavailable,
        title: 'Security details unavailable',
        message: 'Unable to retrieve your security configuration right now.',
        actionLabel: 'Try again',
        onAction: vm.retryAll,
      );
    }

    final protectionParts = <String>[
      if (overview.passkeyCount > 0) 'Passkey enabled',
      if (overview.mfaEnabled) 'Authenticator enabled',
    ];
    final protectionSummary = protectionParts.isEmpty
        ? 'Add an authenticator or passkey to strengthen sign-in protection'
        : protectionParts.join(' · ');

    final kycStatus = vm.kycRecord?.status ?? vm.profile?.kycStatus;
    final kycSubtitle = switch (kycStatus) {
      'verified' => 'Verified',
      'pending' || 'under_review' => 'Verification in progress',
      'rejected' || 'expired' => 'Action required · Resubmit document',
      'not_started' => 'Not started · Verify your identity',
      _ => 'Status unavailable',
    };

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Security Centre', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Keep your account protected and review access.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account protection', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(protectionSummary, style: typography.bodyMuted),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxNavRow(
            title: 'Password',
            subtitle: overview.lastPasswordChangedAt != null
                ? 'Last changed ${AppFormatters.formatDate(overview.lastPasswordChangedAt)}'
                : 'Change your account password',
            onTap: () => _push(context, vm, const ChangePasswordScreen()),
          ),
          XfxNavRow(
            title: 'Authenticator MFA',
            subtitle: overview.mfaEnabled
                ? 'Enabled · Manage verification'
                : 'Not enabled · Set up authenticator',
            onTap: () => _push(context, vm, const MfaManagementScreen()),
          ),
          XfxNavRow(
            title: 'Passkeys',
            subtitle: overview.passkeyCount == 0
                ? 'No passkeys saved'
                : '${overview.passkeyCount} saved ${overview.passkeyCount == 1 ? 'passkey' : 'passkeys'}',
            onTap: () => _push(context, vm, const PasskeysScreen()),
          ),
          XfxNavRow(
            title: 'Recovery codes',
            subtitle: overview.unusedRecoveryCodesCount > 0
                ? '${overview.unusedRecoveryCodesCount} unused one-time codes'
                : 'No unused recovery codes',
            onTap: () =>
                _push(context, vm, const RecoveryCodeManagementScreen()),
          ),
          XfxNavRow(
            title: 'Transaction PIN',
            subtitle: overview.transactionPinEnabled
                ? 'Enabled · Change or recover'
                : 'Not set · Create a 6-digit PIN',
            onTap: () =>
                _push(context, vm, const TransactionPinSettingsScreen()),
          ),
          XfxNavRow(
            title: 'Active sessions',
            subtitle:
                '${overview.activeSessionsCount} ${overview.activeSessionsCount == 1 ? 'session' : 'sessions'} · Review access',
            onTap: () => _push(context, vm, const ActiveSessionsScreen()),
          ),
          XfxNavRow(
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
          XfxNavRow(
            title: 'Recent security activity',
            subtitle: 'View sign-ins and changes',
            onTap: () => _push(context, vm, const SecurityActivityScreen()),
          ),
          XfxNavRow(
            title: 'Identity verification (KYC)',
            subtitle: kycSubtitle,
            onTap: () => _push(context, vm, const KycEntryScreen()),
          ),
          XfxNavRow(
            title: 'Account protection settings',
            subtitle: 'Additional authentication preferences',
            showDivider: false,
            onTap: () => _push(context, vm, const AccountProtectionScreen()),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Sign out other devices',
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
          const SizedBox(height: AppSpacing.lg),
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Account protection settings', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Additional safeguards for account access.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'Biometric unlock',
              subtitle: biometricSubtitle,
              trailing: Switch.adaptive(
                value: vm.biometricUnlockEnabled,
                activeTrackColor: colors.primary,
                onChanged: vm.biometricSupported == true
                    ? (val) async {
                        if (val) {
                          final ok = await vm.authenticateWithDeviceBiometrics(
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
            const XfxNavRow(
              title: 'New device verification',
              subtitle: 'Always required',
            ),
            XfxNavRow(
              title: 'Sensitive-action verification',
              subtitle: vm.overview?.mfaEnabled == true ||
                      vm.overview?.transactionPinEnabled == true
                  ? 'Enabled'
                  : 'Requires MFA or Transaction PIN',
            ),
            const XfxNavRow(
              title: 'Security alerts',
              subtitle: 'Always on',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.lg),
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
    final typography = context.typography;

    final (title, subtitle, cardTitle, cardBody, primaryLabel, primaryAction) =
        switch (error.kind) {
      AppErrorKind.network || AppErrorKind.timeout => (
          'Couldn\'t load security details',
          'Your current protection settings remain unchanged.',
          'Connection unavailable',
          'Reconnect before making sensitive account changes.',
          'Try again',
          onRetry,
        ),
      AppErrorKind.permissionDenied || AppErrorKind.unauthenticated => (
          'Additional verification required',
          'This action cannot continue until identity is confirmed.',
          'Account protection',
          'Complete authentication or contact support if you cannot access your verification methods.',
          'Verify identity',
          onVerifyIdentity ?? onRetry,
        ),
      AppErrorKind.validation => (
          'Check your verification code',
          error.message,
          'No financial action is performed on this screen.',
          null,
          'Try again',
          onRetry,
        ),
      _ => (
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
          Text(title, style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle, style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cardTitle,
                  style: cardBody != null
                      ? typography.cardTitle
                      : typography.bodyMuted,
                ),
                if (cardBody != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(cardBody, style: typography.bodyMuted),
                ],
              ],
            ),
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
        ],
      ),
    );
  }
}
