import { setGlobalOptions } from 'firebase-functions/v2';

setGlobalOptions({
  region: 'us-central1',
  maxInstances: 20,
});

export {
  initiateSubscriptionPayment,
  initiateDepositPayment,
  generateVirtualAccount,
  verifyPaymentStatus,
  flutterwaveWebhook,
} from './payments/flutterwave';

export {
  sendPhoneOtp,
  verifyPhoneOtp,
} from './notifications/termii';

export {
  sendEmailOtp,
  verifyEmailOtp,
} from './notifications/resend';

export {
  bootstrapUserProfile,
  requestEmailChange,
  requestPhoneChange,
  requestAccountClosure,
  submitSupportRequest,
} from './functions/user';

export { createInvestment } from './functions/investments';

export {
  getWithdrawalWindowStatus,
  requestWithdrawal,
  manageBankAccount,
} from './functions/withdrawals';

export {
  submitDailyPerformance,
  approveDailyPerformance,
  reviseDailyPerformance,
} from './functions/performance';

export {
  manageTransactionPin,
  enrollTotp,
  disableTotp,
  regenerateRecoveryCodes,
  revokeSession,
  submitKyc,
} from './functions/security';

export { adminGetOverviewMetrics } from './admin/overview';

export {
  adminListInvestors,
  adminGetInvestorDetail,
  adminUpdateInvestorStatus,
  adminListKycQueue,
  adminReviewKyc,
  adminListAccountRequests,
  adminResolveAccountRequest,
} from './admin/investors';

export {
  adminListPackages,
  adminSavePackageConfig,
  adminListSubscriptions,
} from './admin/packages';

export {
  adminListInvestments,
  adminListTransactions,
  adminListDeposits,
  adminListWithdrawals,
  adminProcessWithdrawal,
  adminListPerformanceRecords,
} from './admin/finance';

export {
  adminGetCommissionsOverview,
  adminUpdateCommissionSettings,
  adminRecordCommissionPayout,
} from './admin/commissions';

export {
  adminListAdminUsers,
  adminAssignAdminRole,
  adminRevokeAdminRole,
  adminListAuditLogs,
} from './admin/adminUsers';

export {
  adminGetPlatformSettings,
  adminSavePlatformSettings,
  adminGetProviderStatus,
} from './admin/settings';

export {
  validateReferralCode,
  getReferralDashboard,
} from './referrals/referralService';

export {
  adminGetReferralOverview,
  adminListReferrals,
  adminListReferralCommissions,
  adminUpdateReferralConfig,
  adminReverseReferralCommission,
} from './admin/referrals';

export {
  createSupportConversation,
  sendSupportMessage,
  markSupportConversationRead,
} from './functions/support';

export {
  adminListSupportConversations,
  adminGetSupportConversation,
  adminReplySupportConversation,
  adminUpdateSupportStatus,
} from './admin/support';

export {
  checkAdminLoginRateLimit,
  recordAdminLoginAttempt,
} from './admin/authSecurity';
