"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminGetProviderStatus = exports.adminSavePlatformSettings = exports.adminGetPlatformSettings = exports.adminListAuditLogs = exports.adminRevokeAdminRole = exports.adminAssignAdminRole = exports.adminListAdminUsers = exports.adminRecordCommissionPayout = exports.adminUpdateCommissionSettings = exports.adminGetCommissionsOverview = exports.adminListPerformanceRecords = exports.adminProcessWithdrawal = exports.adminListWithdrawals = exports.adminListDeposits = exports.adminListTransactions = exports.adminListInvestments = exports.adminListSubscriptions = exports.adminSavePackageConfig = exports.adminListPackages = exports.adminReviewKyc = exports.adminListKycQueue = exports.adminUpdateInvestorStatus = exports.adminGetInvestorDetail = exports.adminListInvestors = exports.adminGetOverviewMetrics = exports.submitKyc = exports.revokeSession = exports.regenerateRecoveryCodes = exports.disableTotp = exports.enrollTotp = exports.manageTransactionPin = exports.reviseDailyPerformance = exports.approveDailyPerformance = exports.submitDailyPerformance = exports.requestWithdrawal = exports.getWithdrawalWindowStatus = exports.createInvestment = exports.submitSupportRequest = exports.requestAccountClosure = exports.requestPhoneChange = exports.requestEmailChange = exports.bootstrapUserProfile = exports.verifyPhoneOtp = exports.sendPhoneOtp = void 0;
const v2_1 = require("firebase-functions/v2");
(0, v2_1.setGlobalOptions)({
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
var termii_1 = require("./notifications/termii");
Object.defineProperty(exports, "sendPhoneOtp", { enumerable: true, get: function () { return termii_1.sendPhoneOtp; } });
Object.defineProperty(exports, "verifyPhoneOtp", { enumerable: true, get: function () { return termii_1.verifyPhoneOtp; } });
var user_1 = require("./functions/user");
Object.defineProperty(exports, "bootstrapUserProfile", { enumerable: true, get: function () { return user_1.bootstrapUserProfile; } });
Object.defineProperty(exports, "requestEmailChange", { enumerable: true, get: function () { return user_1.requestEmailChange; } });
Object.defineProperty(exports, "requestPhoneChange", { enumerable: true, get: function () { return user_1.requestPhoneChange; } });
Object.defineProperty(exports, "requestAccountClosure", { enumerable: true, get: function () { return user_1.requestAccountClosure; } });
Object.defineProperty(exports, "submitSupportRequest", { enumerable: true, get: function () { return user_1.submitSupportRequest; } });
var investments_1 = require("./functions/investments");
Object.defineProperty(exports, "createInvestment", { enumerable: true, get: function () { return investments_1.createInvestment; } });
var withdrawals_1 = require("./functions/withdrawals");
Object.defineProperty(exports, "getWithdrawalWindowStatus", { enumerable: true, get: function () { return withdrawals_1.getWithdrawalWindowStatus; } });
Object.defineProperty(exports, "requestWithdrawal", { enumerable: true, get: function () { return withdrawals_1.requestWithdrawal; } });
var performance_1 = require("./functions/performance");
Object.defineProperty(exports, "submitDailyPerformance", { enumerable: true, get: function () { return performance_1.submitDailyPerformance; } });
Object.defineProperty(exports, "approveDailyPerformance", { enumerable: true, get: function () { return performance_1.approveDailyPerformance; } });
Object.defineProperty(exports, "reviseDailyPerformance", { enumerable: true, get: function () { return performance_1.reviseDailyPerformance; } });
var security_1 = require("./functions/security");
Object.defineProperty(exports, "manageTransactionPin", { enumerable: true, get: function () { return security_1.manageTransactionPin; } });
Object.defineProperty(exports, "enrollTotp", { enumerable: true, get: function () { return security_1.enrollTotp; } });
Object.defineProperty(exports, "disableTotp", { enumerable: true, get: function () { return security_1.disableTotp; } });
Object.defineProperty(exports, "regenerateRecoveryCodes", { enumerable: true, get: function () { return security_1.regenerateRecoveryCodes; } });
Object.defineProperty(exports, "revokeSession", { enumerable: true, get: function () { return security_1.revokeSession; } });
Object.defineProperty(exports, "submitKyc", { enumerable: true, get: function () { return security_1.submitKyc; } });
var overview_1 = require("./admin/overview");
Object.defineProperty(exports, "adminGetOverviewMetrics", { enumerable: true, get: function () { return overview_1.adminGetOverviewMetrics; } });
var investors_1 = require("./admin/investors");
Object.defineProperty(exports, "adminListInvestors", { enumerable: true, get: function () { return investors_1.adminListInvestors; } });
Object.defineProperty(exports, "adminGetInvestorDetail", { enumerable: true, get: function () { return investors_1.adminGetInvestorDetail; } });
Object.defineProperty(exports, "adminUpdateInvestorStatus", { enumerable: true, get: function () { return investors_1.adminUpdateInvestorStatus; } });
Object.defineProperty(exports, "adminListKycQueue", { enumerable: true, get: function () { return investors_1.adminListKycQueue; } });
Object.defineProperty(exports, "adminReviewKyc", { enumerable: true, get: function () { return investors_1.adminReviewKyc; } });
var packages_1 = require("./admin/packages");
Object.defineProperty(exports, "adminListPackages", { enumerable: true, get: function () { return packages_1.adminListPackages; } });
Object.defineProperty(exports, "adminSavePackageConfig", { enumerable: true, get: function () { return packages_1.adminSavePackageConfig; } });
Object.defineProperty(exports, "adminListSubscriptions", { enumerable: true, get: function () { return packages_1.adminListSubscriptions; } });
var finance_1 = require("./admin/finance");
Object.defineProperty(exports, "adminListInvestments", { enumerable: true, get: function () { return finance_1.adminListInvestments; } });
Object.defineProperty(exports, "adminListTransactions", { enumerable: true, get: function () { return finance_1.adminListTransactions; } });
Object.defineProperty(exports, "adminListDeposits", { enumerable: true, get: function () { return finance_1.adminListDeposits; } });
Object.defineProperty(exports, "adminListWithdrawals", { enumerable: true, get: function () { return finance_1.adminListWithdrawals; } });
Object.defineProperty(exports, "adminProcessWithdrawal", { enumerable: true, get: function () { return finance_1.adminProcessWithdrawal; } });
Object.defineProperty(exports, "adminListPerformanceRecords", { enumerable: true, get: function () { return finance_1.adminListPerformanceRecords; } });
var commissions_1 = require("./admin/commissions");
Object.defineProperty(exports, "adminGetCommissionsOverview", { enumerable: true, get: function () { return commissions_1.adminGetCommissionsOverview; } });
Object.defineProperty(exports, "adminUpdateCommissionSettings", { enumerable: true, get: function () { return commissions_1.adminUpdateCommissionSettings; } });
Object.defineProperty(exports, "adminRecordCommissionPayout", { enumerable: true, get: function () { return commissions_1.adminRecordCommissionPayout; } });
var adminUsers_1 = require("./admin/adminUsers");
Object.defineProperty(exports, "adminListAdminUsers", { enumerable: true, get: function () { return adminUsers_1.adminListAdminUsers; } });
Object.defineProperty(exports, "adminAssignAdminRole", { enumerable: true, get: function () { return adminUsers_1.adminAssignAdminRole; } });
Object.defineProperty(exports, "adminRevokeAdminRole", { enumerable: true, get: function () { return adminUsers_1.adminRevokeAdminRole; } });
Object.defineProperty(exports, "adminListAuditLogs", { enumerable: true, get: function () { return adminUsers_1.adminListAuditLogs; } });
var settings_1 = require("./admin/settings");
Object.defineProperty(exports, "adminGetPlatformSettings", { enumerable: true, get: function () { return settings_1.adminGetPlatformSettings; } });
Object.defineProperty(exports, "adminSavePlatformSettings", { enumerable: true, get: function () { return settings_1.adminSavePlatformSettings; } });
Object.defineProperty(exports, "adminGetProviderStatus", { enumerable: true, get: function () { return settings_1.adminGetProviderStatus; } });
//# sourceMappingURL=index.js.map