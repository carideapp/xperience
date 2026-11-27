"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.submitKyc = exports.revokeSession = exports.regenerateRecoveryCodes = exports.disableTotp = exports.enrollTotp = exports.manageTransactionPin = exports.reviseDailyPerformance = exports.approveDailyPerformance = exports.submitDailyPerformance = exports.manageBankAccount = exports.requestWithdrawal = exports.getWithdrawalWindowStatus = exports.createInvestment = exports.submitSupportRequest = exports.requestAccountClosure = exports.requestPhoneChange = exports.requestEmailChange = exports.bootstrapUserProfile = exports.verifyPhoneOtp = exports.sendPhoneOtp = exports.flutterwaveWebhook = exports.verifyPaymentStatus = exports.initiateDepositPayment = exports.initiateSubscriptionPayment = void 0;
const v2_1 = require("firebase-functions/v2");
(0, v2_1.setGlobalOptions)({
    region: 'us-central1',
    maxInstances: 20,
});
var flutterwave_1 = require("./payments/flutterwave");
Object.defineProperty(exports, "initiateSubscriptionPayment", { enumerable: true, get: function () { return flutterwave_1.initiateSubscriptionPayment; } });
Object.defineProperty(exports, "initiateDepositPayment", { enumerable: true, get: function () { return flutterwave_1.initiateDepositPayment; } });
Object.defineProperty(exports, "verifyPaymentStatus", { enumerable: true, get: function () { return flutterwave_1.verifyPaymentStatus; } });
Object.defineProperty(exports, "flutterwaveWebhook", { enumerable: true, get: function () { return flutterwave_1.flutterwaveWebhook; } });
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
Object.defineProperty(exports, "manageBankAccount", { enumerable: true, get: function () { return withdrawals_1.manageBankAccount; } });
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
//# sourceMappingURL=index.js.map