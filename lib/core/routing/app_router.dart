import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../theme/theme.dart';
import '../../ui/features/dashboard/dashboard.dart';
import '../../ui/features/investments/investments.dart';
import '../../ui/features/notifications_profile/notifications_profile.dart';
import '../../ui/features/onboarding_auth/onboarding_auth.dart';
import '../../ui/features/packages_subscriptions/packages_subscriptions.dart';
import '../../ui/features/performance_analytics/performance_analytics.dart';
import '../../ui/features/referrals/referrals.dart';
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
  static const phoneCode = '/verify-phone-code';
  static const accountCreated = '/account-created';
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
  static const supportConversations = '/support/conversations';
  static const supportChat = '/support/conversations/:id';
  static String supportChatPath(String id) => '/support/conversations/$id';
  static const referrals = '/referrals';
  static const referralLink = '/r/:code';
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
          initialReferralCode: state.uri.queryParameters['ref'],
          onAccountCreated: () => context.go(AppRoutes.emailVerification),
          onSignIn: () => context.go(AppRoutes.signIn),
        ),
      ),
      GoRoute(
        path: AppRoutes.referralLink,
        redirect: (context, state) {
          final code = state.pathParameters['code']?.trim().toUpperCase() ?? '';
          if (authRepository.currentUserId != null) {
            return AppRoutes.referrals;
          }
          if (code.isEmpty) {
            return AppRoutes.createAccount;
          }
          return '${AppRoutes.createAccount}?ref=${Uri.encodeQueryComponent(code)}';
        },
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
          onCodeSent: (phone) => context.push(
            AppRoutes.phoneCode,
            extra: phone,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.phoneCode,
        builder: (context, state) => PhoneCodeScreen(
          viewModel: context.read<OnboardingAuthViewModel>(),
          phoneNumber: state.extra is String ? state.extra as String : null,
          onVerified: () => context.go(AppRoutes.accountCreated),
          onChangeNumber: () => context.pop(),
          onBack: () => context.pop(),
        ),
      ),
      GoRoute(
        path: AppRoutes.accountCreated,
        builder: (context, state) => AccountCreatedScreen(
          onContinueToHome: () => context.go('${AppRoutes.home}?welcome=1'),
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
          return _MaintenanceShellWrapper(
            packageRepository: context.read<PackageSubscriptionRepository>(),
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
                  packagesViewModel:
                      context.read<PackagesSubscriptionsViewModel>(),
                  showWelcomePackagesSheet:
                      state.uri.queryParameters['welcome'] == '1',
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
                  onOpenReferrals: () => context.push(AppRoutes.referrals),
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
          onViewWallet: () => context.go(AppRoutes.wallet),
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
          supportRepository: context.read<SupportRepository>(),
          onOpenConversations: () =>
              context.push(AppRoutes.supportConversations),
        ),
      ),
      GoRoute(
        path: AppRoutes.supportConversations,
        builder: (context, state) => SupportConversationsScreen(
          supportRepository: context.read<SupportRepository>(),
          viewModel: context.read<NotificationsProfileViewModel>(),
          onOpenConversation: (conversation) => context.push(
            AppRoutes.supportChatPath(conversation.id),
            extra: conversation,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.supportChat,
        builder: (context, state) => SupportChatScreen(
          conversationId: state.pathParameters['id'] ?? '',
          initialConversation: state.extra is SupportConversation
              ? state.extra as SupportConversation
              : null,
          supportRepository: context.read<SupportRepository>(),
        ),
      ),
      GoRoute(
        path: AppRoutes.referrals,
        builder: (context, state) => ReferralDashboardScreen(
          viewModel: context.read<ReferralViewModel>(),
          onManageBankAccounts: () => context.push(AppRoutes.bankAccounts),
        ),
      ),
    ],
  );
}

class _MaintenanceShellWrapper extends StatefulWidget {
  const _MaintenanceShellWrapper({
    required this.packageRepository,
    required this.currentIndex,
    required this.onTap,
    required this.child,
  });

  final PackageSubscriptionRepository packageRepository;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Widget child;

  @override
  State<_MaintenanceShellWrapper> createState() =>
      _MaintenanceShellWrapperState();
}

class _MaintenanceShellWrapperState extends State<_MaintenanceShellWrapper> {
  static const _defaultMaintenanceMessage =
      'The platform is currently undergoing scheduled maintenance. Some actions may be temporarily unavailable.';

  late Stream<PlatformConfig?> _configStream;

  @override
  void initState() {
    super.initState();
    _configStream = widget.packageRepository.watchPlatformConfig();
  }

  @override
  void didUpdateWidget(covariant _MaintenanceShellWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.packageRepository != widget.packageRepository) {
      _configStream = widget.packageRepository.watchPlatformConfig();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlatformConfig?>(
      stream: _configStream,
      builder: (context, snapshot) {
        final config = snapshot.data;
        final maintenanceBanner = config?.maintenanceMode == true
            ? Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xs,
                ),
                child: XfxBanner(
                  variant: XfxBannerVariant.warning,
                  icon: Icons.construction_rounded,
                  title: 'Scheduled maintenance',
                  message:
                      config?.maintenanceMessage ?? _defaultMaintenanceMessage,
                ),
              )
            : null;

        return XfxBottomNavShell(
          currentIndex: widget.currentIndex,
          onTap: widget.onTap,
          topBanner: maintenanceBanner,
          child: widget.child,
        );
      },
    );
  }
}
