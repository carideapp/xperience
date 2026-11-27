import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../domain/repositories/repositories.dart';
import '../../ui/features/dashboard/dashboard.dart';
import '../../ui/features/investments/investments.dart';
import '../../ui/features/notifications_profile/notifications_profile.dart';
import '../../ui/features/onboarding_auth/onboarding_auth.dart';
import '../../ui/features/packages_subscriptions/packages_subscriptions.dart';
import '../../ui/features/performance_analytics/performance_analytics.dart';
import '../../ui/features/security_account/security_account.dart';
import '../../ui/features/wallet_payments/wallet_payments.dart';
import '../../ui/features/withdrawals/withdrawals.dart';
import '../widgets/widgets.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const createAccount = '/create-account';
  static const emailVerification = '/verify-email';
  static const phoneVerification = '/verify-phone';
  static const forgotPassword = '/forgot-password';
  static const passkeySignIn = '/passkey-sign-in';

  static const home = '/home';
  static const investments = '/investments';
  static const wallet = '/wallet';
  static const activity = '/activity';
  static const profile = '/profile';

  static const packages = '/packages';
  static const subscription = '/subscription';
  static const performance = '/performance';
  static const withdrawals = '/withdrawals';
  static const bankAccounts = '/bank-accounts';
  static const notifications = '/notifications';
  static const securityCentre = '/security';
  static const kyc = '/kyc';
  static const createInvestment = '/investments/create';
  static const investmentDetails = '/investments/details';
  static const helpSupport = '/support';
}

GoRouter createAppRouter(AuthRepository authRepository) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => SplashScreen(
          onInitialize: () {
            final uid = authRepository.currentUserId;
            if (uid != null && context.mounted) {
              context.go(AppRoutes.home);
            } else if (context.mounted) {
              context.go(AppRoutes.onboarding);
            }
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => OnboardingFlowScreen(
          onComplete: () => context.go(AppRoutes.welcome),
          onSkip: () => context.go(AppRoutes.welcome),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => WelcomeScreen(
          onCreateAccount: () => context.push(AppRoutes.createAccount),
          onSignIn: () => context.push(AppRoutes.signIn),
        ),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => SignInScreen(
          viewModel: context.read<OnboardingAuthViewModel>(),
          onSignedIn: () => context.go(AppRoutes.home),
          onForgotPassword: () => context.push(AppRoutes.forgotPassword),
          onContinueWithPasskey: () => context.push(AppRoutes.passkeySignIn),
        ),
      ),
      GoRoute(
        path: AppRoutes.createAccount,
        builder: (context, state) => CreateAccountScreen(
          viewModel: context.read<OnboardingAuthViewModel>(),
          onAccountCreated: () => context.go(AppRoutes.emailVerification),
          onSignIn: () => context.go(AppRoutes.signIn),
        ),
      ),
      GoRoute(
        path: AppRoutes.emailVerification,
        builder: (context, state) => EmailVerificationScreen(
          viewModel: context.read<OnboardingAuthViewModel>(),
          onVerified: () => context.go(AppRoutes.phoneVerification),
        ),
      ),
      GoRoute(
        path: AppRoutes.phoneVerification,
        builder: (context, state) => PhoneVerificationScreen(
          viewModel: context.read<OnboardingAuthViewModel>(),
          onCodeSent: (_) => context.go(AppRoutes.home),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => ForgotPasswordScreen(
          viewModel: context.read<OnboardingAuthViewModel>(),
          onInstructionsSent: () => context.go(AppRoutes.signIn),
        ),
      ),
      GoRoute(
        path: AppRoutes.passkeySignIn,
        builder: (context, state) => SignInWithPasskeyScreen(
          securityViewModel: context.read<AuthSecuritySetupViewModel>(),
          onVerified: () => context.go(AppRoutes.home),
          onUsePasswordInstead: () => context.go(AppRoutes.signIn),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return XfxBottomNavShell(
            currentIndex: navigationShell.currentIndex,
            onTap: (index) => navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            ),
            child: navigationShell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => DashboardScreen(
                  viewModel: context.read<DashboardViewModel>(),
                  onNavigateToRenew: () => context.push(AppRoutes.subscription),
                  onNavigateToPackages: () => context.push(AppRoutes.packages),
                  onNavigateToDeposit: () => context.go(AppRoutes.wallet),
                  onNavigateToInvest: () =>
                      context.push(AppRoutes.createInvestment),
                  onNavigateToWithdraw: () =>
                      context.push(AppRoutes.withdrawals),
                  onNavigateToPerformance: () =>
                      context.push(AppRoutes.performance),
                  onNavigateToInvestments: () =>
                      context.go(AppRoutes.investments),
                  onNavigateToWallet: () => context.go(AppRoutes.wallet),
                  onNavigateToActivity: () => context.go(AppRoutes.activity),
                  onNavigateToNotifications: () =>
                      context.push(AppRoutes.notifications),
                  onNavigateToProfile: () => context.go(AppRoutes.profile),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.investments,
                builder: (context, state) => InvestmentsOverviewScreen(
                  onNavigateToSubscription: () =>
                      context.push(AppRoutes.packages),
                  onNavigateToWalletDeposit: () => context.go(AppRoutes.wallet),
                  onNavigateToCapitalWithdrawal: (_) =>
                      context.push(AppRoutes.withdrawals),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.wallet,
                builder: (context, state) => WalletOverviewScreen(
                  viewModel: context.read<WalletViewModel>(),
                  onWithdrawTap: (_) => context.push(AppRoutes.withdrawals),
                  onViewInvestment: (_) => context.go(AppRoutes.investments),
                  onContactSupport: () => context.push(AppRoutes.helpSupport),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.activity,
                builder: (context, state) => ActivityScreen(
                  viewModel: context.read<NotificationsProfileViewModel>(),
                  onOpenNotifications: () =>
                      context.push(AppRoutes.notifications),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => ProfileOverviewScreen(
                  viewModel: context.read<NotificationsProfileViewModel>(),
                  onOpenSecurityCentre: () =>
                      context.push(AppRoutes.securityCentre),
                  onOpenKyc: () => context.push(AppRoutes.kyc),
                  onOpenBankAccounts: () =>
                      context.push(AppRoutes.bankAccounts),
                  onSignedOut: () => context.go(AppRoutes.welcome),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.packages,
        builder: (context, state) => PackagesScreen(
          viewModel: context.read<PackagesSubscriptionsViewModel>(),
          onReturnHome: () => context.go(AppRoutes.home),
          onViewMySubscription: () => context.push(AppRoutes.subscription),
          onViewWallet: () => context.go(AppRoutes.wallet),
          onCreateInvestment: () => context.push(AppRoutes.createInvestment),
        ),
      ),
      GoRoute(
        path: AppRoutes.subscription,
        builder: (context, state) => ActiveSubscriptionScreen(
          viewModel: context.read<PackagesSubscriptionsViewModel>(),
          onReturnHome: () => context.go(AppRoutes.home),
          onCreateInvestment: () => context.push(AppRoutes.createInvestment),
          onExplorePackages: () => context.push(AppRoutes.packages),
        ),
      ),
      GoRoute(
        path: AppRoutes.performance,
        builder: (context, state) => PerformanceOverviewScreen(
          viewModel: context.read<PerformanceAnalyticsViewModel>(),
          onViewInvestment: (_) => context.go(AppRoutes.investments),
          onViewInvestments: () => context.go(AppRoutes.investments),
          onReturnHome: () => context.go(AppRoutes.home),
        ),
      ),
      GoRoute(
        path: AppRoutes.withdrawals,
        builder: (context, state) => WithdrawalsOverviewScreen(
          onContactSupport: () => context.push(AppRoutes.helpSupport),
          onForgotPin: () => context.push(AppRoutes.securityCentre),
        ),
      ),
      GoRoute(
        path: AppRoutes.bankAccounts,
        builder: (context, state) => const BankAccountsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => NotificationsScreen(
          viewModel: context.read<NotificationsProfileViewModel>(),
          onBackToHome: () => context.go(AppRoutes.home),
          onOpenHelpAndSupport: () => context.push(AppRoutes.helpSupport),
        ),
      ),
      GoRoute(
        path: AppRoutes.securityCentre,
        builder: (context, state) => SecurityCentreScreen(
          onContactSupport: () => context.push(AppRoutes.helpSupport),
        ),
      ),
      GoRoute(
        path: AppRoutes.kyc,
        builder: (context, state) => const KycEntryScreen(),
      ),
      GoRoute(
        path: AppRoutes.createInvestment,
        builder: (context, state) => CreateInvestmentFlowScreen(
          onNavigateToSubscription: () => context.push(AppRoutes.packages),
          onNavigateToWalletDeposit: () => context.go(AppRoutes.wallet),
        ),
      ),
      GoRoute(
        path: AppRoutes.helpSupport,
        builder: (context, state) => HelpAndSupportScreen(
          viewModel: context.read<NotificationsProfileViewModel>(),
        ),
      ),
    ],
  );
}
