import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/app_error.dart';
import '../../../../core/widgets/widgets.dart';

/// Full-screen / inline dashboard state views matching the Figma state screens:
/// - No investments (`Home · no investments.png`)
/// - Loading (`Home · loading.png`)
/// - Network error (`Home · network error.png`)
/// - Permission denied (`Home · permission denied.png`)
/// - Server error (`Home · server error.png`)
class DashboardStateScaffoldView extends StatelessWidget {
  const DashboardStateScaffoldView({
    super.key,
    required this.headline,
    required this.message,
    required this.primaryLabel,
    required this.onPrimaryPressed,
    this.secondaryLabel,
    this.onSecondaryPressed,
    this.isLoading = false,
  });

  factory DashboardStateScaffoldView.noInvestments({
    required VoidCallback onExplorePackages,
    required VoidCallback onReturnHome,
  }) {
    return DashboardStateScaffoldView(
      headline: 'Your investment journey starts here',
      message:
          'Your wallet and investment capital are separate. Choose a package and review its risks before investing.',
      primaryLabel: 'Explore packages',
      onPrimaryPressed: onExplorePackages,
      secondaryLabel: 'Return to home',
      onSecondaryPressed: onReturnHome,
    );
  }

  factory DashboardStateScaffoldView.loading({
    VoidCallback? onViewLastOverview,
    VoidCallback? onReturnHome,
  }) {
    return DashboardStateScaffoldView(
      headline: 'Updating your account',
      message:
          'Retrieving wallet balances, subscription validity and reported performance...',
      primaryLabel: 'View last overview',
      onPrimaryPressed: onViewLastOverview,
      secondaryLabel: onReturnHome != null ? 'Return to home' : null,
      onSecondaryPressed: onReturnHome,
      isLoading: true,
    );
  }

  factory DashboardStateScaffoldView.fromException({
    required AppException error,
    required VoidCallback onRetry,
    VoidCallback? onViewWallet,
    VoidCallback? onReturnHome,
  }) {
    return switch (error.kind) {
      AppErrorKind.network || AppErrorKind.timeout => DashboardStateScaffoldView(
          headline: 'You’re offline',
          message:
              'Your funds are unchanged. Connect to the internet to refresh your account.',
          primaryLabel: 'Try again',
          onPrimaryPressed: onRetry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondaryPressed: onReturnHome,
        ),
      AppErrorKind.permissionDenied => DashboardStateScaffoldView(
          headline: 'Account access restricted',
          message:
              'Contact support to review your account. Eligible withdrawal access is retained.',
          primaryLabel: 'View wallet',
          onPrimaryPressed: onViewWallet ?? onRetry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondaryPressed: onReturnHome,
        ),
      _ => DashboardStateScaffoldView(
          headline: 'We couldn’t load your overview',
          message:
              'This service is temporarily unavailable. Your financial records remain safe.',
          primaryLabel: 'Retry',
          onPrimaryPressed: onRetry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondaryPressed: onReturnHome,
        ),
    };
  }

  final String headline;
  final String message;
  final String primaryLabel;
  final VoidCallback? onPrimaryPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Home', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xl),
          Text(headline, style: typography.pageTitle),
          const SizedBox(height: AppSpacing.lg),
          XfxBanner(
            message: message,
            variant: XfxBannerVariant.neutral,
          ),
          if (isLoading) ...[
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: primaryLabel,
            onPressed: onPrimaryPressed,
          ),
          if (secondaryLabel != null && onSecondaryPressed != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: secondaryLabel!,
              onPressed: onSecondaryPressed,
              variant: XfxButtonVariant.secondary,
            ),
          ],
        ],
      ),
    );
  }
}
