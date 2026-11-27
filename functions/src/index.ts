import { setGlobalOptions } from 'firebase-functions/v2';

setGlobalOptions({
  region: 'us-central1',
  maxInstances: 20,
});

export {
  initiateSubscriptionPayment,
  initiateDepositPayment,
  verifyPaymentStatus,
  flutterwaveWebhook,
} from './payments/flutterwave';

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
