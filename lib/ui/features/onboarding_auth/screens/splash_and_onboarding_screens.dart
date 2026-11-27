import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Branded launch screen shown while initial authentication state resolves.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.onInitialize,
    this.statusMessage = 'Securing your session...',
  });

  final VoidCallback? onInitialize;
  final String statusMessage;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.onInitialize != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onInitialize?.call();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: AppSpacing.huge,
              height: AppSpacing.huge,
              decoration: BoxDecoration(
                color: colors.infoSurface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              child: Icon(
                Icons.shield_outlined,
                size: AppSpacing.iconXl,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'XperienceFx',
              style: typography.pageTitle.copyWith(color: colors.primary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.statusMessage,
              style: typography.bodyMuted,
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            CircularProgressIndicator(
              strokeWidth: AppSpacing.borderFocused,
              valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
            ),
            const SizedBox(height: AppSpacing.xxxl),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.cardTitle,
    required this.cardBody,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String cardTitle;
  final String cardBody;
}

const List<_OnboardingSlideData> _kOnboardingSlides = [
  _OnboardingSlideData(
    icon: Icons.verified_user_outlined,
    title: 'Invest with clarity.',
    subtitle:
        'A secure place to manage subscriptions, investments and eligible withdrawals.',
    cardTitle: 'Clarity at every step',
    cardBody: 'Know where your funds are and review reported performance.',
  ),
  _OnboardingSlideData(
    icon: Icons.account_balance_wallet_outlined,
    title: 'Separate NGN & USD wallets.',
    subtitle:
        'Track deposits, active capital, and withdrawal requests in each currency clearly.',
    cardTitle: 'Auditable ledger records',
    cardBody:
        'Every deposit, investment, and withdrawal carries a traceable reference.',
  ),
  _OnboardingSlideData(
    icon: Icons.lock_outline_rounded,
    title: 'Protected account access.',
    subtitle:
        'Use verified email, SMS OTP, passkeys, and authenticator security controls.',
    cardTitle: 'Security built in',
    cardBody:
        'Financial actions require verified credentials and transaction PIN protection.',
  ),
];

/// Three-step onboarding carousel introducing XperienceFx before Welcome.
class OnboardingFlowScreen extends StatefulWidget {
  const OnboardingFlowScreen({
    super.key,
    required this.onComplete,
    this.onSkip,
  });

  final VoidCallback onComplete;
  final VoidCallback? onSkip;

  @override
  State<OnboardingFlowScreen> createState() => _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends State<OnboardingFlowScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (_currentIndex < _kOnboardingSlides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isLast = _currentIndex == _kOnboardingSlides.length - 1;

    return XfxScaffold(
      appBar: XfxAppBar(
        showBrandTitle: true,
        showBack: false,
        actions: [
          if (!isLast)
            TextButton(
              onPressed: widget.onSkip ?? widget.onComplete,
              child: Text(
                'Skip',
                style: typography.buttonCompact.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
        ],
      ),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _kOnboardingSlides.length,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) {
                  final slide = _kOnboardingSlides[index];
                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          width: AppSpacing.huge,
                          height: AppSpacing.huge,
                          decoration: BoxDecoration(
                            color: colors.infoSurface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMd,
                            ),
                          ),
                          child: Icon(
                            slide.icon,
                            size: AppSpacing.iconLg,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(slide.title, style: typography.pageTitle),
                        const SizedBox(height: AppSpacing.md),
                        Text(slide.subtitle, style: typography.bodyMuted),
                        const SizedBox(height: AppSpacing.xxl),
                        XfxCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(slide.cardTitle, style: typography.cardTitle),
                              const SizedBox(height: AppSpacing.xs),
                              Text(slide.cardBody, style: typography.bodyMuted),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Investments involve risk. Returns are not guaranteed.',
                          style: typography.caption,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_kOnboardingSlides.length, (index) {
                final active = index == _currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  width: active ? AppSpacing.xxl : AppSpacing.sm,
                  height: AppSpacing.sm,
                  decoration: BoxDecoration(
                    color: active ? colors.primary : colors.border,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                );
              }),
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: isLast ? 'Get Started' : 'Continue',
              onPressed: _handleNext,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

/// Welcome screen matching `Welcome.png`.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onCreateAccount,
    required this.onSignIn,
    this.onBack,
  });

  final VoidCallback onCreateAccount;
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
            Text('Invest with clarity.', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.md),
            Text(
              'A secure place to manage subscriptions, investments and eligible withdrawals.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xxl),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Clarity at every step', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Know where your funds are and review reported performance.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Investments involve risk. Returns are not guaranteed.',
              style: typography.caption,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Create Account',
              onPressed: onCreateAccount,
            ),
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Sign In',
              variant: XfxButtonVariant.secondary,
              onPressed: onSignIn,
            ),
          ],
        ),
      ),
    );
  }
}
