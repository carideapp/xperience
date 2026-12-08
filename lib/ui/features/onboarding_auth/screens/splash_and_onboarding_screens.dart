// ignore_for_file: unnecessary_underscores

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../widgets/auth_shared_widgets.dart';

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
      backgroundColor: colors.heroGradientEnd,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.heroGradientStart,
              colors.heroGradientEnd,
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -AppSpacing.huge,
              top: -AppSpacing.huge,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 4.2,
                  height: AppSpacing.huge * 4.2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Positioned(
              left: -AppSpacing.huge * 1.4,
              bottom: -AppSpacing.huge * 1.2,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 3.8,
                  height: AppSpacing.huge * 3.8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: Column(
                  children: [
                    const Spacer(),
                    Container(
                      width: AppSpacing.huge * 1.5,
                      height: AppSpacing.huge * 1.5,
                      decoration: BoxDecoration(
                        color: colors.heroSurface,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusXl,
                        ),
                        border: Border.all(
                          color: colors.heroBorder,
                          width: AppSpacing.borderHairline,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors.cardShadow,
                            blurRadius: AppSpacing.cardShadowBlur,
                            offset: const Offset(0, AppSpacing.cardShadowOffsetY),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.shield_outlined,
                        size: AppSpacing.iconXl,
                        color: colors.heroAccent,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'XperienceFx',
                      style: typography.pageTitle.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AuthHeroPill(
                      label: widget.statusMessage,
                      icon: Icons.verified_user_outlined,
                    ),
                    const Spacer(),
                    SizedBox(
                      width: AppSpacing.iconLg,
                      height: AppSpacing.iconLg,
                      child: CircularProgressIndicator(
                        strokeWidth: AppSpacing.spinnerStrokeWidth,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.heroAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxxl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.imageAsset,
    required this.icon,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.cardTitle,
    required this.cardBody,
  });

  final String imageAsset;
  final IconData icon;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String cardTitle;
  final String cardBody;
}

const List<_OnboardingSlideData> _kOnboardingSlides = [
  _OnboardingSlideData(
    imageAsset: 'assets/images/onboarding_clarity.jpg',
    icon: Icons.show_chart_rounded,
    badgeLabel: 'Transparent investing',
    title: 'Invest with clarity.',
    subtitle:
        'A secure place to manage subscriptions, investments and eligible withdrawals.',
    cardTitle: 'Clarity at every step',
    cardBody: 'Know where your funds are and review reported performance.',
  ),
  _OnboardingSlideData(
    imageAsset: 'assets/images/onboarding_wallets.jpg',
    icon: Icons.account_balance_wallet_outlined,
    badgeLabel: 'Multi-currency ledger',
    title: 'Separate NGN & USD wallets.',
    subtitle:
        'Track deposits, active capital, and withdrawal requests in each currency clearly.',
    cardTitle: 'Auditable ledger records',
    cardBody:
        'Every deposit, investment, and withdrawal carries a traceable reference.',
  ),
  _OnboardingSlideData(
    imageAsset: 'assets/images/onboarding_security.jpg',
    icon: Icons.verified_user_outlined,
    badgeLabel: 'Account protection',
    title: 'Protected account access.',
    subtitle:
        'Use verified email, SMS OTP, passkeys, and authenticator security controls.',
    cardTitle: 'Security built in',
    cardBody:
        'Financial actions require verified credentials and transaction PIN protection.',
  ),
];

class _OnboardingHeroCard extends StatelessWidget {
  const _OnboardingHeroCard({
    required this.assetPath,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    this.stepLabel,
  });

  final String assetPath;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String? stepLabel;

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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: AuthHeroPill(
                          label: badgeLabel,
                          emphasized: true,
                        ),
                      ),
                      if (stepLabel != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        AuthHeroPill(label: stepLabel!),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(
                        color: colors.heroBorder,
                        width: AppSpacing.borderHairline,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Image.asset(
                        assetPath,
                        fit: BoxFit.cover,
                        errorBuilder: (context, _, __) => Container(
                          color: colors.heroSurface,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.image_outlined,
                            size: AppSpacing.iconXl,
                            color: colors.heroAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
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
      backgroundColor: colors.surface,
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
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppSpacing.xs),
                        _OnboardingHeroCard(
                          assetPath: slide.imageAsset,
                          badgeLabel: slide.badgeLabel,
                          stepLabel: '${index + 1} / ${_kOnboardingSlides.length}',
                          title: slide.title,
                          subtitle: slide.subtitle,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AuthInfoCard(
                          icon: slide.icon,
                          title: slide.cardTitle,
                          body: slide.cardBody,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: AppSpacing.iconXs,
                              color: colors.textMuted,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                'Investments involve risk. Returns are not guaranteed.',
                                style: typography.caption,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_kOnboardingSlides.length, (index) {
                final active = index == _currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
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
            const SizedBox(height: AppSpacing.lg),
            XfxButton(
              label: isLast ? 'Get Started' : 'Continue',
              onPressed: _handleNext,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

/// Welcome / Get Started screen shown after onboarding or when skipping.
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
            const SizedBox(height: AppSpacing.xs),
            const _OnboardingHeroCard(
              assetPath: 'assets/images/onboarding_welcome.jpg',
              badgeLabel: 'Welcome to XperienceFx',
              title: 'Start investing with clarity.',
              subtitle:
                  'Create your account to explore packages, fund separate NGN and USD wallets, and track verified performance.',
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What you get', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.md),
                  _WelcomeHighlightRow(
                    icon: Icons.account_balance_wallet_outlined,
                    text:
                        'Separate NGN and USD wallets with full ledger history',
                    textStyle: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _WelcomeHighlightRow(
                    icon: Icons.show_chart_rounded,
                    text:
                        'Transparent reported daily performance and maturity tracking',
                    textStyle: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _WelcomeHighlightRow(
                    icon: Icons.verified_user_outlined,
                    text: 'Email OTP, SMS OTP, and transaction PIN security',
                    textStyle: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: AppSpacing.iconXs,
                  color: colors.textMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Investments involve risk. Returns are not guaranteed.',
                    style: typography.caption,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(label: 'Create Account', onPressed: onCreateAccount),
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Sign In',
              variant: XfxButtonVariant.secondary,
              onPressed: onSignIn,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _WelcomeHighlightRow extends StatelessWidget {
  const _WelcomeHighlightRow({
    required this.icon,
    required this.text,
    required this.textStyle,
  });

  final IconData icon;
  final String text;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AuthIconBadge(icon: icon),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(text, style: textStyle)),
      ],
    );
  }
}
