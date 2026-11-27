import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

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
            Text('Sign in to continue', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your session ended to keep your account protected.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your records are safe', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Sign in again to continue. Your funds and financial records are unchanged.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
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
            Text(
              'Additional verification needed',
              style: typography.pageTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Contact support if access to your account requires review. This does not remove your financial records or existing funds.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Text(
                'Use a trusted authentication method and never share one-time codes.',
                style: typography.bodyMuted,
              ),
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
            Text('Securing your session', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text('Please keep this screen open.', style: typography.bodyMuted),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: AppSpacing.iconMd,
                    height: AppSpacing.iconMd,
                    child: CircularProgressIndicator(
                      strokeWidth: AppSpacing.borderFocused,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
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
            Text(
              'Sign-in temporarily unavailable',
              style: typography.pageTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'We could not reach the authentication service. Your account and existing financial records are unchanged.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Text(
                'Use a trusted authentication method and never share one-time codes.',
                style: typography.bodyMuted,
              ),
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
            Text('You’re offline', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Reconnect to continue securely.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No connection', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Your account and funds are unchanged. Check your connection and try again.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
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
