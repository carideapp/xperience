import { setGlobalOptions } from 'firebase-functions/v2';

setGlobalOptions({
  region: 'us-central1',
  maxInstances: 20,
});

// Deferred until FLW_SECRET_KEY and FLW_WEBHOOK_HASH are set in Secret Manager:
// export {
//   initiateSubscriptionPayment,
//   initiateDepositPayment,
//   verifyPaymentStatus,
//   flutterwaveWebhook,
// } from './payments/flutterwave';

export {
  sendPhoneOtp,
  verifyPhoneOtp,
} from './notifications/termii';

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
  // Deferred until FLW_SECRET_KEY is set in Secret Manager:
  // manageBankAccount,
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
