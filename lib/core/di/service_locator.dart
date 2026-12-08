import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../data/repositories/repositories_impl.dart';
import '../../domain/repositories/repositories.dart';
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

/// Centralised dependency injection container for XperienceFx.
class AppDependencies {
  AppDependencies({FirebaseService? firebaseService})
      : firebase = firebaseService ?? FirebaseService() {
    authRepository = FirebaseAuthRepository(firebase);
    userRepository = FirebaseUserRepository(firebase);
    packageSubscriptionRepository =
        FirebasePackageSubscriptionRepository(firebase);
    walletRepository = FirebaseWalletRepository(firebase);
    investmentRepository = FirebaseInvestmentRepository(firebase);
    performanceRepository = FirebasePerformanceRepository(firebase);
    withdrawalRepository = FirebaseWithdrawalRepository(firebase);
    notificationsActivityRepository =
        FirebaseNotificationsActivityRepository(firebase);
    securityKycRepository = FirebaseSecurityKycRepository(firebase);
    referralRepository = FirebaseReferralRepository(firebase);
    supportRepository = FirebaseSupportRepository(firebase);
  }

  final FirebaseService firebase;

  late final AuthRepository authRepository;
  late final UserRepository userRepository;
  late final PackageSubscriptionRepository packageSubscriptionRepository;
  late final WalletRepository walletRepository;
  late final InvestmentRepository investmentRepository;
  late final PerformanceRepository performanceRepository;
  late final WithdrawalRepository withdrawalRepository;
  late final NotificationsActivityRepository notificationsActivityRepository;
  late final SecurityKycRepository securityKycRepository;
  late final ReferralRepository referralRepository;
  late final SupportRepository supportRepository;

  List<SingleChildWidget> get providers => [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<UserRepository>.value(value: userRepository),
        Provider<PackageSubscriptionRepository>.value(
          value: packageSubscriptionRepository,
        ),
        Provider<WalletRepository>.value(value: walletRepository),
        Provider<InvestmentRepository>.value(value: investmentRepository),
        Provider<PerformanceRepository>.value(value: performanceRepository),
        Provider<WithdrawalRepository>.value(value: withdrawalRepository),
        Provider<NotificationsActivityRepository>.value(
          value: notificationsActivityRepository,
        ),
        Provider<SecurityKycRepository>.value(value: securityKycRepository),
        Provider<ReferralRepository>.value(value: referralRepository),
        Provider<SupportRepository>.value(value: supportRepository),
        ChangeNotifierProvider<OnboardingAuthViewModel>(
          create: (_) => OnboardingAuthViewModel(
            authRepository: authRepository,
            userRepository: userRepository,
            referralRepository: referralRepository,
          ),
        ),
        ChangeNotifierProvider<AuthSecuritySetupViewModel>(
          create: (_) => AuthSecuritySetupViewModel(
            securityKycRepository: securityKycRepository,
          ),
        ),
        ChangeNotifierProvider<DashboardViewModel>(
          create: (_) => DashboardViewModel(
            userRepository: userRepository,
            subscriptionRepository: packageSubscriptionRepository,
            walletRepository: walletRepository,
            investmentRepository: investmentRepository,
            performanceRepository: performanceRepository,
            notificationsActivityRepository: notificationsActivityRepository,
          ),
        ),
        ChangeNotifierProvider<PackagesSubscriptionsViewModel>(
          create: (_) => PackagesSubscriptionsViewModel(
            repository: packageSubscriptionRepository,
            walletRepository: walletRepository,
          ),
        ),
        ChangeNotifierProvider<WalletViewModel>(
          create: (_) => WalletViewModel(
            walletRepository: walletRepository,
            packageRepository: packageSubscriptionRepository,
          ),
        ),
        ChangeNotifierProvider<InvestmentsViewModel>(
          create: (_) => InvestmentsViewModel(
            investmentRepository: investmentRepository,
            packageSubscriptionRepository: packageSubscriptionRepository,
            walletRepository: walletRepository,
            performanceRepository: performanceRepository,
          ),
        ),
        ChangeNotifierProvider<PerformanceAnalyticsViewModel>(
          create: (_) => PerformanceAnalyticsViewModel(
            performanceRepository: performanceRepository,
            investmentRepository: investmentRepository,
            packageSubscriptionRepository: packageSubscriptionRepository,
          ),
        ),
        ChangeNotifierProvider<WithdrawalsViewModel>(
          create: (_) => WithdrawalsViewModel(
            withdrawalRepository: withdrawalRepository,
            walletRepository: walletRepository,
            investmentRepository: investmentRepository,
            securityKycRepository: securityKycRepository,
          ),
        ),
        ChangeNotifierProvider<NotificationsProfileViewModel>(
          create: (_) => NotificationsProfileViewModel(
            notificationsRepository: notificationsActivityRepository,
            userRepository: userRepository,
            authRepository: authRepository,
            investmentRepository: investmentRepository,
            withdrawalRepository: withdrawalRepository,
            supportRepository: supportRepository,
            packageSubscriptionRepository: packageSubscriptionRepository,
          ),
        ),
        ChangeNotifierProvider<SecurityAccountViewModel>(
          create: (_) => SecurityAccountViewModel(
            securityKycRepository: securityKycRepository,
            authRepository: authRepository,
            userRepository: userRepository,
          ),
        ),
        ChangeNotifierProvider<ReferralViewModel>(
          create: (_) => ReferralViewModel(
            referralRepository: referralRepository,
            withdrawalRepository: withdrawalRepository,
          ),
        ),
      ];
}
