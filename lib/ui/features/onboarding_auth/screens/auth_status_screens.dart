import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../widgets/auth_shared_widgets.dart';

/// Session expired screen matching `Session expired.png`.
class SessionExpiredScreen extends StatelessWidget {
  const SessionExpiredScreen({
    super.key,
    required this.onSignIn,
    this.onBack,
  });

  final VoidCallback onSignIn;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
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
            const AuthHeroHeader(
              icon: Icons.schedule_rounded,
              badgeLabel: 'Session ended',
              title: 'Sign in to continue',
              subtitle: 'Your session ended to keep your account protected.',
            ),
            const SizedBox(height: AppSpacing.lg),
            const AuthInfoCard(
              icon: Icons.verified_user_outlined,
              title: 'Your records are safe',
              body:
                  'Sign in again to continue. Your funds and financial records are unchanged.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Sign In',
              onPressed: onSignIn,
            ),
          ],
        ),
      ),
    );
  }
}

/// Access restricted screen matching `Authentication access restricted.png`.
class AccessRestrictedScreen extends StatelessWidget {
  const AccessRestrictedScreen({
    super.key,
    required this.onContactSupport,
    required this.onHelpAndSupport,
    this.onBack,
  });

  final VoidCallback onContactSupport;
  final VoidCallback onHelpAndSupport;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        onBack: onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthHeroHeader(
              icon: Icons.gpp_maybe_outlined,
              badgeLabel: 'Security review',
              title: 'Additional verification needed',
              subtitle:
                  'Contact support if access to your account requires review. This does not remove your financial records or existing funds.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthInfoCard(
              icon: Icons.shield_outlined,
              badgeBackground: colors.warningSurface,
              badgeIconColor: colors.warning,
              body:
                  'Use a trusted authentication method and never share one-time codes.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Contact support',
              onPressed: onContactSupport,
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

/// Authentication loading screen matching `Authentication loading.png`.
class AuthLoadingScreen extends StatelessWidget {
  const AuthLoadingScreen({
    super.key,
    this.onContinue,
    this.onBack,
  });

  final VoidCallback? onContinue;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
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
            AuthHeroHeader(
              leading: Container(
                width: AppSpacing.avatarMd,
                height: AppSpacing.avatarMd,
                decoration: BoxDecoration(
                  color: colors.heroSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: colors.heroBorder,
                    width: AppSpacing.borderHairline,
                  ),
                ),
                alignment: Alignment.center,
                child: SizedBox(
                  width: AppSpacing.iconMd,
                  height: AppSpacing.iconMd,
                  child: CircularProgressIndicator(
                    strokeWidth: AppSpacing.spinnerStrokeWidthCompact,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      colors.heroAccent,
                    ),
                  ),
                ),
              ),
              badgeLabel: 'Authenticating',
              emphasizedBadge: true,
              title: 'Securing your session',
              subtitle: 'Please keep this screen open.',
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
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: AppSpacing.iconSm,
                      height: AppSpacing.iconSm,
                      child: CircularProgressIndicator(
                        strokeWidth: AppSpacing.spinnerStrokeWidthCompact,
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
                        Text('Signing you in...', style: typography.cardTitle),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Verifying access and loading your secure account.',
                          style: typography.bodyMuted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (onContinue != null) ...[
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Continue to account',
                onPressed: onContinue,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Authentication server error screen matching `Authentication server error.png`.
class AuthServerErrorScreen extends StatelessWidget {
  const AuthServerErrorScreen({
    super.key,
    required this.onTryAgain,
    required this.onHelpAndSupport,
    this.onBack,
  });

  final VoidCallback onTryAgain;
  final VoidCallback onHelpAndSupport;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        onBack: onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthHeroHeader(
              icon: Icons.cloud_off_rounded,
              badgeLabel: 'Service unavailable',
              title: 'Sign-in temporarily unavailable',
              subtitle:
                  'We could not reach the authentication service. Your account and existing financial records are unchanged.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthInfoCard(
              icon: Icons.shield_outlined,
              badgeBackground: colors.errorSurface,
              badgeIconColor: colors.error,
              body:
                  'Use a trusted authentication method and never share one-time codes.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Try again',
              onPressed: onTryAgain,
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

/// Network offline screen matching `Network error.png`.
class AuthNetworkErrorScreen extends StatelessWidget {
  const AuthNetworkErrorScreen({
    super.key,
    required this.onTryAgain,
    this.onBack,
  });

  final VoidCallback onTryAgain;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        onBack: onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthHeroHeader(
              icon: Icons.wifi_off_rounded,
              badgeLabel: 'Connection lost',
              title: 'You’re offline',
              subtitle: 'Reconnect to continue securely.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthInfoCard(
              icon: Icons.signal_wifi_off_rounded,
              badgeBackground: colors.warningSurface,
              badgeIconColor: colors.warning,
              title: 'No connection',
              body:
                  'Your account and funds are unchanged. Check your connection and try again.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Try again',
              onPressed: onTryAgain,
            ),
          ],
        ),
      ),
    );
  }
}
