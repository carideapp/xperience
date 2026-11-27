import '../models/models.dart';

abstract interface class AuthRepository {
  Stream<String?> watchAuthUserId();
  String? get currentUserId;

  Future<void> signInWithEmailOrPhone({
    required String identifier,
    required String password,
    required bool rememberDevice,
  });

  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String country,
    required String password,
  });

  Future<void> sendEmailVerification();
  Future<bool> checkEmailVerified();
  Future<void> sendPhoneOtp(String phoneNumber);
  Future<void> verifyPhoneOtp(String otpCode);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
  Future<void> signOutOtherDevices();
}

abstract interface class UserRepository {
  Stream<UserProfile?> watchProfile();
  Future<UserProfile?> getProfile();
  Future<void> updatePersonalInfo({
    required String firstName,
    required String lastName,
    required String country,
    String? address,
  });
  Future<void> updateNotificationPreferences(NotificationPreferences prefs);
  Future<void> updatePreferredLanguage(String languageCode);
  Future<void> requestEmailChange(String newEmail);
  Future<void> requestPhoneChange(String newPhone);
  Future<void> requestAccountClosure(String reason);
  Future<void> submitSupportRequest({
    required String subject,
    required String message,
  });
}

abstract interface class PackageSubscriptionRepository {
  Stream<List<PackageConfig>> watchPackages();
  Stream<SubscriptionRecord?> watchActiveSubscription();
  Stream<List<SubscriptionRecord>> watchSubscriptionHistory();
  Future<PlatformConfig?> getPlatformConfig();
  Future<({String paymentUrl, String reference})> initiateSubscriptionPayment({
    required String packageId,
    required AppCurrency currency,
    required String paymentMethod,
  });
  Future<SubscriptionRecord?> verifySubscriptionPayment(String reference);
}

abstract interface class WalletRepository {
  Stream<WalletSummary?> watchWalletSummary();
  Stream<List<WalletTransaction>> watchTransactions({
    AppCurrency? currency,
    TransactionType? type,
    TransactionStatus? status,
  });
  Future<WalletTransaction?> getTransactionById(String id);
  Future<({String paymentUrl, String reference})> initiateDeposit({
    required AppCurrency currency,
    required double amount,
    required String paymentMethod,
  });
  Future<WalletTransaction?> verifyDeposit(String reference);
}

abstract interface class InvestmentRepository {
  Stream<List<InvestmentRecord>> watchInvestments();
  Stream<InvestmentRecord?> watchInvestmentById(String investmentId);
  Future<InvestmentRecord> createInvestment({
    required String packageId,
    required AppCurrency currency,
    required double amount,
    required int durationMonths,
  });
}

abstract interface class PerformanceRepository {
  Stream<List<PerformanceRecord>> watchPerformanceHistory({
    String? packageId,
    String? investmentId,
  });
  Future<PerformanceRecord?> getPerformanceById(String id);
}

abstract interface class WithdrawalRepository {
  Future<WithdrawalWindowStatus> getWithdrawalWindowStatus();
  Stream<List<WithdrawalRecord>> watchWithdrawals();
  Future<WithdrawalRecord?> getWithdrawalById(String id);
  Future<WithdrawalRecord> requestProfitWithdrawal({
    required AppCurrency currency,
    required double amount,
    required String bankAccountId,
    required String transactionPin,
  });
  Future<WithdrawalRecord> requestCapitalWithdrawal({
    required String investmentId,
    required double amount,
    required String bankAccountId,
    required String transactionPin,
  });
  Stream<List<BankAccount>> watchBankAccounts();
  Future<String> verifyBankAccountName({
    required String bankCode,
    required String accountNumber,
  });
  Future<BankAccount> addBankAccount({
    required String bankCode,
    required String bankName,
    required String accountNumber,
    required String accountName,
    required AppCurrency currency,
    required bool setAsDefault,
  });
  Future<void> setDefaultBankAccount(String bankAccountId);
  Future<void> removeBankAccount({
    required String bankAccountId,
    required String transactionPin,
  });
}

abstract interface class NotificationsActivityRepository {
  Stream<List<NotificationItem>> watchNotifications();
  Stream<List<ActivityItem>> watchActivityFeed();
  Future<void> markNotificationRead(String notificationId);
  Future<void> markAllNotificationsRead();
}

abstract interface class SecurityKycRepository {
  Stream<SecurityOverview> watchSecurityOverview();
  Stream<List<ActiveSession>> watchActiveSessions();
  Stream<List<SecurityEvent>> watchSecurityEvents();
  Stream<KycRecord> watchKycStatus();
  Future<void> revokeSession(String sessionId);
  Future<void> setOrChangeTransactionPin({
    String? currentPin,
    required String newPin,
  });
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<({String secretKey, String otpAuthUri})> beginTotpEnrollment();
  Future<List<String>> confirmTotpEnrollment(String code);
  Future<void> disableTotp(String passwordOrCode);
  Future<List<String>> regenerateRecoveryCodes();
  Future<void> submitKyc({
    required String documentType,
    required String frontFilePath,
    String? backFilePath,
    String? selfiePath,
  });
}
