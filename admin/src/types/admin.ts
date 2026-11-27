export type CurrencyCode = 'NGN' | 'USD';

export type AdminRole =
  | 'super_admin'
  | 'finance_admin'
  | 'investment_manager'
  | 'support_admin'
  | 'compliance_officer'
  | 'developer';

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
  pendingKycCount: number;
  pendingPerformanceCount: number;
  latestPerformance: {
    packageName: string;
    dailyPercentage: number;
    tradingDate: string;
  } | null;
  recentAuditLogs: AuditLogRecord[];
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

export interface WithdrawalAdminRecord {
  id: string;
  reference: string;
  userId: string;
  investorName?: string;
  type: 'profit' | 'capital';
  currency: CurrencyCode;
  amount: number;
  status: string;
  destinationSummary: string;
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
