export type CurrencyCode = 'NGN' | 'USD';

export type AdminRole =
  | 'super_admin'
  | 'finance_admin'
  | 'investment_manager'
  | 'support_admin'
  | 'compliance_officer'
  | 'developer';

export interface DailyCashflowPoint {
  date: string;
  depositsNgn: number;
  withdrawalsNgn: number;
  depositsUsd: number;
  withdrawalsUsd: number;
}

export interface DailyPerformancePoint {
  date: string;
  packageName: string;
  dailyPercentage: number;
}

export interface OverviewRecentTransaction {
  id: string;
  userId: string;
  reference: string;
  type: string;
  currency: CurrencyCode;
  amount: number;
  status: string;
  createdAt: string | null;
  description: string;
}

export interface OverviewActivityItem {
  id: string;
  userId: string;
  title: string;
  subtitle: string;
  category: string;
  amountLabel: string | null;
  createdAt: string | null;
}

export interface OverviewMetrics {
  totalInvestors: number;
  activeSubscribers: number;
  expiredSubscriptions: number;
  smartSubscribers: number;
  smartproSubscribers: number;
  verifiedDepositsNgn: number;
  verifiedDepositsUsd: number;
  activeCapitalNgn: number;
  activeCapitalUsd: number;
  pendingWithdrawalsCount: number;
  pendingWithdrawalsNgn: number;
  pendingWithdrawalsUsd: number;
  completedWithdrawalsNgn: number;
  completedWithdrawalsUsd: number;
  subscriptionRevenueNgn: number;
  subscriptionRevenueUsd: number;
  pendingCommissionNgn: number;
  pendingCommissionUsd: number;
  totalDirectReferralCommissionsNgn: number;
  totalDirectReferralCommissionsUsd: number;
  totalProfitShareCommissionsNgn: number;
  totalProfitShareCommissionsUsd: number;
  openSupportCount: number;
  pendingKycCount: number;
  pendingPerformanceCount: number;
  latestPerformance: {
    packageName: string;
    dailyPercentage: number;
    tradingDate: string;
  } | null;
  recentAuditLogs: AuditLogRecord[];
  recentTransactions: OverviewRecentTransaction[];
  recentActivities: OverviewActivityItem[];
  charts: {
    dailyCashflow: DailyCashflowPoint[];
    dailyPerformance: DailyPerformancePoint[];
  };
}

export interface AdminLoginRateLimitResult {
  allowed: boolean;
  remainingAttempts: number;
  retryAfterSeconds: number;
}

export type SupportStatus = 'open' | 'resolved';
export type SupportSenderRole = 'user' | 'admin';

export interface SupportConversationSummary {
  id: string;
  userId: string;
  userDisplayName: string;
  userEmail: string;
  subject: string;
  category: string | null;
  reference: string | null;
  status: SupportStatus;
  unreadByAdminCount: number;
  unreadByUserCount: number;
  lastMessagePreview: string;
  lastMessageAt: string | null;
  lastMessageSenderRole: SupportSenderRole;
  createdAt: string | null;
  updatedAt: string | null;
  resolvedAt: string | null;
  resolvedBy: string | null;
}

export interface SupportMessageRecord {
  id: string;
  senderId: string;
  senderRole: SupportSenderRole;
  senderName: string;
  body: string;
  createdAt: string | null;
}

export interface InvestorBankAccountRecord {
  id: string;
  bankCode: string;
  bankName: string;
  accountNumber: string;
  accountName: string;
  currency: CurrencyCode;
  isDefault: boolean;
  isVerified: boolean;
  createdAt: string | null;
}

export interface ReferralWalletBucket {
  availableNgn: number;
  availableUsd: number;
  pendingWithdrawalsNgn: number;
  pendingWithdrawalsUsd: number;
  lifetimeEarnedNgn: number;
  lifetimeEarnedUsd: number;
  totalWithdrawnNgn: number;
  totalWithdrawnUsd: number;
}

export interface AccountRequestRecord {
  id: string;
  userId: string;
  investorName?: string;
  investorEmail?: string;
  type: string;
  newEmail: string | null;
  reason: string | null;
  status: string;
  resolutionReason: string | null;
  resolvedBy: string | null;
  resolvedAt: string | null;
  createdAt: string | null;
}

export interface AdminInvestorSummary {
  uid: string;
  firstName: string;
  lastName: string;
  email: string;
  phoneNumber: string;
  country: string;
  kycStatus: string;
  accountStatus: string;
  activePackageName: string | null;
  subscriptionStatus: string | null;
  createdAt: string | null;
}

export interface AdminInvestorDetail {
  profile: AdminInvestorSummary & {
    address: string | null;
    emailVerified: boolean;
    phoneVerified: boolean;
  };
  wallet: {
    availableNgn: number;
    availableUsd: number;
    allocatedCapitalNgn: number;
    allocatedCapitalUsd: number;
    currentEquityNgn: number;
    currentEquityUsd: number;
    reportedProfitLossNgn: number;
    reportedProfitLossUsd: number;
    eligibleProfitNgn: number;
    eligibleProfitUsd: number;
    pendingDepositsNgn: number;
    pendingDepositsUsd: number;
    pendingWithdrawalsNgn: number;
    pendingWithdrawalsUsd: number;
  } | null;
  subscriptions: SubscriptionAdminRecord[];
  investments: InvestmentAdminRecord[];
  transactions: TransactionAdminRecord[];
  withdrawals: WithdrawalAdminRecord[];
  kyc: KycAdminRecord | null;
  securityEvents: Array<{
    id: string;
    eventType: string;
    description: string;
    createdAt: string | null;
  }>;
  bankAccounts: InvestorBankAccountRecord[];
  referralWallets: {
    directReferral: ReferralWalletBucket;
    profitShare: ReferralWalletBucket;
  } | null;
  referralStats: {
    totalReferrals: number;
    activeReferrals: number;
    referralCode: string | null;
    referredBy: string | null;
    referredByCode: string | null;
  };
  accountRequests: AccountRequestRecord[];
}

export interface KycAdminRecord {
  uid: string;
  investorName: string;
  investorEmail: string;
  status: string;
  documentType: string | null;
  submittedAt: string | null;
  reviewedAt: string | null;
  rejectionReason: string | null;
  frontUrl: string | null;
  backUrl: string | null;
  selfieUrl: string | null;
}

export interface PackageAdminConfig {
  id: string;
  name: string;
  description: string;
  subscriptionPriceNgn: number | null;
  subscriptionPriceUsd: number | null;
  validityMonths: number | null;
  indicativeMonthlyReturnMin: number | null;
  indicativeMonthlyReturnMax: number | null;
  riskClassification: string;
  tradingApproach: string;
  availableDurationsMonths: number[];
  isAvailable: boolean;
  minInvestmentNgn: number | null;
  maxInvestmentNgn: number | null;
  minInvestmentUsd: number | null;
  maxInvestmentUsd: number | null;
  benefits: string[];
  updatedAt: string | null;
  updatedBy: string | null;
}

export interface SubscriptionAdminRecord {
  id: string;
  userId: string;
  investorName?: string;
  packageId: string;
  packageName: string;
  pricePaid: number;
  currency: CurrencyCode;
  validityMonths: number;
  startDate: string | null;
  expiryDate: string | null;
  status: string;
  paymentReference: string | null;
}

export interface InvestmentAdminRecord {
  id: string;
  reference: string;
  userId: string;
  investorName?: string;
  packageId: string;
  packageName: string;
  currency: CurrencyCode;
  initialCapital: number;
  currentEquity: number;
  reportedProfitLoss: number;
  eligibleCapitalRemaining: number;
  durationMonths: number;
  startDate: string | null;
  maturityDate: string | null;
  status: string;
}

export interface TransactionAdminRecord {
  id: string;
  userId: string;
  reference: string;
  type: string;
  currency: CurrencyCode;
  amount: number;
  status: string;
  createdAt: string | null;
  description: string;
  paymentProvider: string | null;
  paymentMethod: string | null;
}

export type WithdrawalType = 'profit' | 'capital' | 'direct_referral' | 'profit_share';

export interface WithdrawalBankDetails {
  bankName: string;
  accountNumber: string;
  accountName: string;
  bankCode: string;
}

export interface WithdrawalAdminRecord {
  id: string;
  reference: string;
  userId: string;
  investorName?: string;
  type: WithdrawalType;
  currency: CurrencyCode;
  amount: number;
  status: string;
  destinationSummary: string;
  bankDetails?: WithdrawalBankDetails | null;
  requestedAt: string | null;
  paidAt: string | null;
  rejectionReason: string | null;
  investmentId: string | null;
}

export interface PerformanceAdminRecord {
  id: string;
  tradingDate: string | null;
  packageId: string;
  packageName: string;
  dailyPercentage: number;
  status: string;
  notes: string | null;
  submittedBy: string | null;
  approvedBy: string | null;
  revisionOf: string | null;
  createdAt: string | null;
}

export interface CommissionSettings {
  smartPercentage: number | null;
  smartproPercentage: number | null;
  basis: string | null;
  updatedAt: string | null;
  updatedBy: string | null;
}

export interface CommissionRecord {
  id: string;
  subscriptionId: string;
  packageId: string;
  packageName: string;
  currency: CurrencyCode;
  subscriptionAmount: number;
  commissionPercentage: number;
  commissionAmount: number;
  status: string;
  createdAt: string | null;
}

export interface CommissionPayoutRecord {
  id: string;
  currency: CurrencyCode;
  amount: number;
  status: string;
  reference: string;
  notes: string | null;
  createdAt: string | null;
  paidAt: string | null;
}

export interface AdminUserRecord {
  uid: string;
  email: string;
  displayName: string;
  adminRole: AdminRole;
  disabled: boolean;
  lastSignInTime: string | null;
}

export interface AuditLogRecord {
  id: string;
  actorId: string;
  actorRole: string;
  action: string;
  targetCollection: string;
  targetId: string;
  reason: string | null;
  metadata: Record<string, unknown>;
  createdAt: string | null;
}

export interface PlatformSettingsRecord {
  paymentProviderConfigured: boolean;
  ngnEnabled: boolean;
  usdEnabled: boolean;
  enabledPaymentMethods: string[];
  businessTimezone: string;
  saturdayWindowStartHour: number | null;
  saturdayWindowStartMinute: number | null;
  saturdayWindowEndHour: number | null;
  saturdayWindowEndMinute: number | null;
  minWithdrawalNgn: number | null;
  minWithdrawalUsd: number | null;
  maintenanceMode: boolean;
  maintenanceMessage: string | null;
  supportEmail: string | null;
  supportPhone: string | null;
  updatedAt: string | null;
  updatedBy: string | null;
}

export interface ProviderStatusOverview {
  flutterwaveConfigured: boolean;
  flutterwaveWebhookConfigured: boolean;
  resendConfigured: boolean;
  resendFromEmail: string | null;
  termiiConfigured: boolean;
  termiiSenderId: string | null;
}

export interface ReferralConfig {
  configured: boolean;
  enabled: boolean;
  directCommissionPercent: number | null;
  profitSharePercent: number | null;
  referralBaseUrl: string | null;
}

export interface ReferralOverview {
  config: ReferralConfig;
  totalReferrals: number;
  activeReferrals: number;
  totalDirectCommissionsNgn: number;
  totalDirectCommissionsUsd: number;
  totalProfitShareCommissionsNgn: number;
  totalProfitShareCommissionsUsd: number;
  outstandingDirectLiabilityNgn: number;
  outstandingDirectLiabilityUsd: number;
  outstandingProfitShareLiabilityNgn: number;
  outstandingProfitShareLiabilityUsd: number;
  totalPendingWithdrawalsNgn: number;
  totalPendingWithdrawalsUsd: number;
  totalWithdrawnNgn: number;
  totalWithdrawnUsd: number;
}

export interface AdminReferralRecord {
  id: string;
  referrerId: string;
  referrerName: string;
  referrerEmail: string;
  referredUserId: string;
  referredName: string;
  referredEmail: string;
  referralCodeUsed: string;
  registeredAt: string | null;
  subscriptionStatus: string;
  selectedPackageId: string | null;
  selectedPackageName: string | null;
  investmentStatus: string;
  totalEligibleProfitNgn: number;
  totalEligibleProfitUsd: number;
  totalDirectCommissionNgn: number;
  totalDirectCommissionUsd: number;
  totalProfitShareCommissionNgn: number;
  totalProfitShareCommissionUsd: number;
}

export interface AdminReferralCommission {
  id: string;
  referrerId: string;
  referrerName: string;
  referrerEmail: string;
  referredUserId: string;
  referredName: string;
  referredEmail: string;
  type: 'direct_referral' | 'profit_share' | string;
  entryKind: 'credit' | 'reversal' | 'adjustment' | string;
  status: 'credited' | 'reversed' | 'adjusted' | string;
  currency: CurrencyCode;
  baseAmount: number;
  ratePercent: number;
  commissionAmount: number;
  shortfall: number;
  sourceCollection: string;
  sourceId: string;
  packageId: string | null;
  packageName: string | null;
  originalCommissionId: string | null;
  reversalReason: string | null;
  createdAt: string | null;
}

export interface UpdateReferralConfigInput {
  enabled: boolean;
  directCommissionPercent: number;
  profitSharePercent: number;
  referralBaseUrl: string | null;
  reason: string;
}

export interface ReverseReferralCommissionInput {
  commissionId: string;
  reason: string;
}
