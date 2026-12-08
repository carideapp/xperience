import { httpsCallable } from 'firebase/functions';
import { functions } from './firebase';
import type {
  AccountRequestRecord,
  AdminInvestorDetail,
  AdminInvestorSummary,
  AdminLoginRateLimitResult,
  AdminReferralCommission,
  AdminReferralRecord,
  AdminRole,
  AdminUserRecord,
  AuditLogRecord,
  CommissionPayoutRecord,
  CommissionRecord,
  CommissionSettings,
  InvestmentAdminRecord,
  KycAdminRecord,
  OverviewMetrics,
  PackageAdminConfig,
  PerformanceAdminRecord,
  PlatformSettingsRecord,
  ProviderStatusOverview,
  ReferralConfig,
  ReferralOverview,
  ReverseReferralCommissionInput,
  SubscriptionAdminRecord,
  SupportConversationSummary,
  SupportMessageRecord,
  SupportStatus,
  TransactionAdminRecord,
  UpdateReferralConfigInput,
  WithdrawalAdminRecord,
} from '../types/admin';

async function call<TReq, TRes>(name: string, payload?: TReq): Promise<TRes> {
  const fn = httpsCallable<TReq, TRes>(functions, name);
  const res = await fn(payload as TReq);
  return res.data;
}

export const adminApi = {
  // Auth security
  checkAdminLoginRateLimit: (email: string) =>
    call<{ email: string }, AdminLoginRateLimitResult>('checkAdminLoginRateLimit', { email }),
  recordAdminLoginAttempt: (email: string, success: boolean) =>
    call<{ email: string; success: boolean }, AdminLoginRateLimitResult>('recordAdminLoginAttempt', {
      email,
      success,
    }),

  // Overview
  getOverviewMetrics: () => call<void, OverviewMetrics>('adminGetOverviewMetrics'),

  // Investors, KYC & Account Requests
  listInvestors: (params?: { search?: string; status?: string; kycStatus?: string }) =>
    call<typeof params, { items: AdminInvestorSummary[] }>('adminListInvestors', params),
  getInvestorDetail: (uid: string) =>
    call<{ uid: string }, AdminInvestorDetail>('adminGetInvestorDetail', { uid }),
  updateInvestorStatus: (params: { uid: string; accountStatus: 'active' | 'suspended'; reason: string }) =>
    call<typeof params, { ok: true }>('adminUpdateInvestorStatus', params),
  listKycQueue: (params?: { status?: string }) =>
    call<typeof params, { items: KycAdminRecord[] }>('adminListKycQueue', params),
  reviewKycSubmission: (params: { uid: string; decision: 'verified' | 'rejected'; rejectionReason?: string }) =>
    call<typeof params, { ok: true }>('adminReviewKyc', params),
  listAccountRequests: (params?: { status?: string; type?: string }) =>
    call<typeof params, { items: AccountRequestRecord[] }>('adminListAccountRequests', params),
  resolveAccountRequest: (params: {
    requestId: string;
    decision: 'approved' | 'rejected';
    reason: string;
  }) => call<typeof params, { ok: true; status: string }>('adminResolveAccountRequest', params),

  // Support Messaging
  listSupportConversations: (params?: { status?: string; search?: string }) =>
    call<
      typeof params,
      {
        items: SupportConversationSummary[];
        openCount: number;
        totalUnreadByAdmin: number;
      }
    >('adminListSupportConversations', params),
  getSupportConversation: (conversationId: string) =>
    call<
      { conversationId: string },
      {
        conversation: SupportConversationSummary;
        messages: SupportMessageRecord[];
      }
    >('adminGetSupportConversation', { conversationId }),
  replySupportConversation: (params: { conversationId: string; message: string }) =>
    call<typeof params, { messageId: string; ok: true }>('adminReplySupportConversation', params),
  updateSupportStatus: (params: {
    conversationId: string;
    status: SupportStatus;
    reason?: string;
  }) => call<typeof params, { ok: true; status: SupportStatus }>('adminUpdateSupportStatus', params),

  // Packages & Subscriptions
  listPackages: () => call<void, { items: PackageAdminConfig[] }>('adminListPackages'),
  savePackageConfig: (payload: Omit<PackageAdminConfig, 'updatedAt' | 'updatedBy'>) =>
    call<typeof payload, { ok: true }>('adminSavePackageConfig', payload),
  listSubscriptions: (params?: { packageId?: string; status?: string; currency?: string }) =>
    call<typeof params, { items: SubscriptionAdminRecord[] }>('adminListSubscriptions', params),

  // Investments & Finance
  listInvestments: (params?: { status?: string; packageId?: string; currency?: string }) =>
    call<typeof params, { items: InvestmentAdminRecord[] }>('adminListInvestments', params),
  listTransactions: (params?: { currency?: string; type?: string; status?: string }) =>
    call<typeof params, { items: TransactionAdminRecord[] }>('adminListTransactions', params),
  listDeposits: (params?: { status?: string; currency?: string }) =>
    call<typeof params, { items: TransactionAdminRecord[] }>('adminListDeposits', params),
  reconcilePayment: (reference: string) =>
    call<{ reference: string }, { status: string; message: string }>('verifyPaymentStatus', { reference }),

  // Withdrawals
  listWithdrawals: (params?: {
    status?: string;
    type?: string;
    currency?: string;
    fromDate?: string;
    toDate?: string;
  }) => call<typeof params, { items: WithdrawalAdminRecord[] }>('adminListWithdrawals', params),
  processWithdrawalAction: (params: {
    withdrawalId: string;
    action: 'under_review' | 'approve' | 'reject' | 'processing' | 'paid';
    reason?: string;
    payoutReference?: string;
  }) => call<typeof params, { ok: true; status: string }>('adminProcessWithdrawal', params),

  // Daily Performance (reuses existing performance functions + admin list)
  listPerformanceRecords: (params?: { packageId?: string; status?: string }) =>
    call<typeof params, { items: PerformanceAdminRecord[] }>('adminListPerformanceRecords', params),
  submitDailyPerformance: (params: {
    packageId: string;
    tradingDate: string;
    dailyPercentage: number;
    notes?: string;
  }) => call<typeof params, { id: string; status: string }>('submitDailyPerformance', params),
  approveDailyPerformance: (recordId: string) =>
    call<{ recordId: string }, { approved: boolean; investmentsUpdated: number }>(
      'approveDailyPerformance',
      { recordId }
    ),
  reviseDailyPerformance: (params: { recordId: string; newDailyPercentage: number; notes: string }) =>
    call<typeof params, { revisionId: string }>('reviseDailyPerformance', params),

  // Developer Commissions
  getCommissionOverview: () =>
    call<void, {
      settings: CommissionSettings;
      records: CommissionRecord[];
      payouts: CommissionPayoutRecord[];
    }>('adminGetCommissionsOverview'),
  updateCommissionSettings: (params: {
    smartPercentage: number;
    smartproPercentage: number;
    basis: string;
    reason: string;
  }) => call<typeof params, { ok: true }>('adminUpdateCommissionSettings', params),
  recordCommissionPayout: (params: {
    currency: 'NGN' | 'USD';
    amount: number;
    reference: string;
    notes?: string;
  }) => call<typeof params, { id: string }>('adminRecordCommissionPayout', params),

  // Referral Program
  getReferralOverview: () => call<void, ReferralOverview>('adminGetReferralOverview'),
  listReferrals: (params?: { search?: string; status?: string }) =>
    call<typeof params, { items: AdminReferralRecord[] }>('adminListReferrals', params),
  listReferralCommissions: (params?: {
    type?: string;
    currency?: string;
    status?: string;
    userId?: string;
    fromDate?: string;
    toDate?: string;
  }) =>
    call<typeof params, { items: AdminReferralCommission[] }>(
      'adminListReferralCommissions',
      params
    ),
  updateReferralConfig: (payload: UpdateReferralConfigInput) =>
    call<UpdateReferralConfigInput, { ok: true; config: ReferralConfig }>(
      'adminUpdateReferralConfig',
      payload
    ),
  reverseReferralCommission: (payload: ReverseReferralCommissionInput) =>
    call<ReverseReferralCommissionInput, { ok: true; reversalId: string; shortfall: number }>(
      'adminReverseReferralCommission',
      payload
    ),

  // Administration, Audit, Providers & Settings
  listAdminUsers: () => call<void, { items: AdminUserRecord[] }>('adminListAdminUsers'),
  assignAdminRole: (params: {
    email: string;
    password?: string;
    displayName?: string;
    adminRole: AdminRole;
    reason: string;
  }) => call<typeof params, { uid: string; created?: boolean }>('adminAssignAdminRole', params),
  revokeAdminRole: (params: { uid: string; reason: string }) =>
    call<typeof params, { ok: true }>('adminRevokeAdminRole', params),
  listAuditLogs: (params?: { action?: string; limit?: number }) =>
    call<typeof params, { items: AuditLogRecord[] }>('adminListAuditLogs', params),
  getPlatformSettings: () =>
    call<void, { settings: PlatformSettingsRecord | null }>('adminGetPlatformSettings'),
  savePlatformSettings: (params: Omit<PlatformSettingsRecord, 'updatedAt' | 'updatedBy'> & { reason: string }) =>
    call<typeof params, { ok: true }>('adminSavePlatformSettings', params),
  getProviderStatusOverview: () =>
    call<void, ProviderStatusOverview>('adminGetProviderStatus'),
};
