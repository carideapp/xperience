import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../auth_security_setup_view_model.dart';
import '../widgets/auth_shared_widgets.dart';

/// Passkey setup screen matching `Passkey setup.png`.
class PasskeySetupScreen extends StatelessWidget {
  const PasskeySetupScreen({
    super.key,
    required this.securityViewModel,
    required this.onPasskeyEnabled,
    required this.onSkip,
    this.onManagePasskeys,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final VoidCallback onPasskeyEnabled;
  final VoidCallback onSkip;
  final VoidCallback? onManagePasskeys;
  final VoidCallback? onBack;

  Future<void> _enable(BuildContext context) async {
    securityViewModel.clearError();
    final ok = await securityViewModel.authenticateWithBiometrics(
      reason: 'Confirm your device lock to enable passkey sign-in',
    );
    if (ok && context.mounted) {
      onPasskeyEnabled();
    }
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return AnimatedBuilder(
      animation: securityViewModel,
      builder: (context, _) {
        return XfxScaffold(
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('A simpler, safer sign-in', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Use Face ID, Touch ID or your device screen lock. Your biometric data never leaves your device.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (securityViewModel.error != null)
                  AuthErrorBanner(error: securityViewModel.error!),
                XfxCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Protected by your device',
                        style: typography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Passkeys offer fast, phishing-resistant sign-in.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxNavRow(
                  title: 'Securely saved',
                  subtitle: 'Managed by your device or password manager',
                  showDivider: false,
                  onTap: () {},
                ),
                XfxNavRow(
                  title: 'Always your choice',
                  subtitle: 'Manage passkeys in Security Centre',
                  showDivider: false,
                  onTap: onManagePasskeys,
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Enable passkey',
                  isLoading: securityViewModel.isLoading,
                  onPressed: () => _enable(context),
                ),
                const SizedBox(height: AppSpacing.md),
                XfxButton(
                  label: 'Skip for now',
                  variant: XfxButtonVariant.secondary,
                  onPressed: securityViewModel.isLoading ? null : onSkip,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Sign in with passkey screen matching `Sign in with passkey.png`.
class SignInWithPasskeyScreen extends StatelessWidget {
  const SignInWithPasskeyScreen({
    super.key,
    required this.securityViewModel,
    required this.onVerified,
    required this.onUsePasswordInstead,
    this.onNoPasskeysFound,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final VoidCallback onVerified;
  final VoidCallback onUsePasswordInstead;
  final VoidCallback? onNoPasskeysFound;
  final VoidCallback? onBack;

  Future<void> _verifyPasskey(BuildContext context) async {
    securityViewModel.clearError();
    final supported = await securityViewModel.checkBiometricSupport();
    if (!supported && onNoPasskeysFound != null && context.mounted) {
      onNoPasskeysFound!();
      return;
    }
    final ok = await securityViewModel.authenticateWithBiometrics(
      reason: 'Verify your passkey to sign in to XperienceFx',
    );
    if (ok && context.mounted) {
      onVerified();
    }
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return AnimatedBuilder(
      animation: securityViewModel,
      builder: (context, _) {
        return XfxScaffold(
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Unlock with your passkey', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Use secure device authentication to unlock your saved passkey.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (securityViewModel.error != null)
                  AuthErrorBanner(error: securityViewModel.error!),
                XfxCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Verify your passkey', style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Continue with Face ID, Touch ID or your device screen lock.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Financial actions may still require additional verification.',
                  style: typography.caption,
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Verify with passkey',
                  isLoading: securityViewModel.isLoading,
                  onPressed: () => _verifyPasskey(context),
                ),
                const SizedBox(height: AppSpacing.md),
                XfxButton(
                  label: 'Use password instead',
                  variant: XfxButtonVariant.secondary,
                  onPressed:
                      securityViewModel.isLoading ? null : onUsePasswordInstead,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Passkey ready confirmation screen matching `Passkey success.png`.
class PasskeySuccessScreen extends StatelessWidget {
  const PasskeySuccessScreen({
    super.key,
    required this.onContinue,
    this.onManagePasskeys,
    this.deviceLabel,
    this.onBack,
  });

  final VoidCallback onContinue;
  final VoidCallback? onManagePasskeys;
  final String? deviceLabel;
  final VoidCallback? onBack;

  String _resolveDeviceLabel() {
    if (deviceLabel != null && deviceLabel!.trim().isNotEmpty) {
      return deviceLabel!;
    }
    if (kIsWeb) return 'Web browser';
    if (Platform.isIOS) return 'iOS device';
    if (Platform.isAndroid) return 'Android device';
    return 'This device';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      appBar: XfxAppBar(
        showBrandTitle: true,
        showBack: onBack != null,
        onBack: onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your passkey is ready', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'You can now sign in with device authentication.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: AppSpacing.iconMd,
                    color: colors.success,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Passkey enabled', style: typography.cardTitle),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${_resolveDeviceLabel()} · Added just now',
                          style: typography.bodyMuted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'Manage passkeys',
              subtitle: 'Find this in Security Centre',
              showDivider: false,
              onTap: onManagePasskeys,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Continue',
              onPressed: onContinue,
            ),
          ],
        ),
      ),
    );
  }
}

/// No saved passkeys fallback screen matching `No saved passkeys.png`.
class NoSavedPasskeysScreen extends StatelessWidget {
  const NoSavedPasskeysScreen({
    super.key,
    required this.onUsePassword,
    required this.onHelpAndSupport,
    this.onBack,
  });

  final VoidCallback onUsePassword;
  final VoidCallback onHelpAndSupport;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return XfxScaffold(
      appBar: XfxAppBar(
        showBrandTitle: true,
        onBack: onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No passkey on this device', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'You can still sign in with your password and complete account verification.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Text(
                'No financial action is performed on this screen.',
                style: typography.bodyMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Use password',
              onPressed: onUsePassword,
            ),
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Help and support',
              variant: XfxButtonVariant.secondary,
              onPressed: onHelpAndSupport,
            ),
          ],
        ),
      ),
    );
  }
}
