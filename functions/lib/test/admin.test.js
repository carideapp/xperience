"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
const assert = __importStar(require("node:assert/strict"));
const node_test_1 = require("node:test");
const https_1 = require("firebase-functions/v2/https");
const rbac_1 = require("../src/admin/rbac");
const finance_1 = require("../src/admin/finance");
const commissions_1 = require("../src/admin/commissions");
const settings_1 = require("../src/admin/settings");
(0, node_test_1.describe)('Admin RBAC Permission Enforcement', () => {
    (0, node_test_1.it)('denies unauthenticated or non-admin role claims', () => {
        assert.throws(() => (0, rbac_1.assertAdminPermission)(undefined, 'view_overview'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('investor', 'view_overview'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
    });
    (0, node_test_1.it)('allows super_admin all permissions and enforces scoped permissions for other roles', () => {
        assert.equal((0, rbac_1.assertAdminPermission)('super_admin', 'manage_admins'), 'super_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('finance_admin', 'manage_withdrawals'), 'finance_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('developer', 'view_commissions'), 'developer');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('finance_admin', 'manage_admins'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('developer', 'manage_commissions'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('support_admin', 'review_kyc'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('compliance_officer', 'manage_packages'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
    });
});
(0, node_test_1.describe)('Withdrawal State Machine & Rejection Refund Math', () => {
    (0, node_test_1.it)('allows valid state transitions and rejects invalid transitions', () => {
        assert.equal((0, finance_1.resolveWithdrawalTransition)('requested', 'under_review'), 'under_review');
        assert.equal((0, finance_1.resolveWithdrawalTransition)('under_review', 'approve'), 'approved');
        assert.equal((0, finance_1.resolveWithdrawalTransition)('approved', 'processing'), 'processing');
        assert.equal((0, finance_1.resolveWithdrawalTransition)('processing', 'paid'), 'paid');
        assert.equal((0, finance_1.resolveWithdrawalTransition)('approved', 'reject'), 'rejected');
        assert.throws(() => (0, finance_1.resolveWithdrawalTransition)('paid', 'reject'), (err) => err instanceof https_1.HttpsError && err.code === 'failed-precondition');
        assert.throws(() => (0, finance_1.resolveWithdrawalTransition)('rejected', 'approve'), (err) => err instanceof https_1.HttpsError && err.code === 'failed-precondition');
        assert.throws(() => (0, finance_1.resolveWithdrawalTransition)('requested', 'paid'), (err) => err instanceof https_1.HttpsError && err.code === 'failed-precondition');
    });
    (0, node_test_1.it)('refunds rejected profit withdrawals from pendingWithdrawals back to eligibleProfit', () => {
        const refund = (0, finance_1.computeWithdrawalRejectionRefund)({
            type: 'profit',
            currency: 'NGN',
            amount: 25000,
            pendingWithdrawals: 40000,
            eligibleProfit: 10000,
            allocatedCapital: 500000,
        });
        assert.equal(refund.nextPendingWithdrawals, 15000);
        assert.equal(refund.nextEligibleProfit, 35000);
        assert.equal(refund.nextAllocatedCapital, 500000);
        assert.equal(refund.nextInvestmentStatus, null);
    });
    (0, node_test_1.it)('refunds rejected capital withdrawals back to allocatedCapital and eligibleCapitalRemaining', () => {
        const fullRefund = (0, finance_1.computeWithdrawalRejectionRefund)({
            type: 'capital',
            currency: 'USD',
            amount: 1000,
            pendingWithdrawals: 1000,
            eligibleProfit: 200,
            allocatedCapital: 0,
            eligibleCapitalRemaining: 0,
            initialCapital: 1000,
        });
        assert.equal(fullRefund.nextPendingWithdrawals, 0);
        assert.equal(fullRefund.nextAllocatedCapital, 1000);
        assert.equal(fullRefund.nextEligibleCapitalRemaining, 1000);
        assert.equal(fullRefund.nextInvestmentStatus, 'active');
        const partialRefund = (0, finance_1.computeWithdrawalRejectionRefund)({
            type: 'capital',
            currency: 'USD',
            amount: 300,
            pendingWithdrawals: 300,
            eligibleProfit: 200,
            allocatedCapital: 200,
            eligibleCapitalRemaining: 200,
            initialCapital: 1000,
        });
        assert.equal(partialRefund.nextEligibleCapitalRemaining, 500);
        assert.equal(partialRefund.nextInvestmentStatus, 'partiallyWithdrawn');
    });
});
(0, node_test_1.describe)('Commission Calculation & Non-Secret Provider Status', () => {
    (0, node_test_1.it)('computes commission amounts accurately without mutating historical rates', () => {
        assert.equal((0, commissions_1.calculateCommissionAmount)(25000, 10), 2500);
        assert.equal((0, commissions_1.calculateCommissionAmount)(199.99, 7.5), 15);
    });
    (0, node_test_1.it)('returns only boolean flags and non-secret sender metadata for providers', () => {
        const status = (0, settings_1.buildNonSecretProviderStatus)({
            flwClientId: 'cb9033c3-7cfd-4cad-97e3-47e908750ab2',
            flwClientSecret: 'live-prod-client-secret-value',
            flwEncryptionKey: 'live-prod-encryption-key-value',
            flwHash: 'live-webhook-hash',
            resendKey: 're_live_secret_key',
            resendFrom: 'noreply@xperiencefx.com',
            termiiKey: null,
            termiiSender: 'N-Alert',
        });
        assert.deepEqual(status, {
            flutterwaveConfigured: true,
            flutterwaveWebhookConfigured: true,
            resendConfigured: true,
            resendFromEmail: 'noreply@xperiencefx.com',
            termiiConfigured: false,
            termiiSenderId: 'N-Alert',
        });
        const serialized = JSON.stringify(status);
        assert.equal(serialized.includes('live-prod-client-secret-value'), false);
        assert.equal(serialized.includes('live-prod-encryption-key-value'), false);
        assert.equal(serialized.includes('live-webhook-hash'), false);
        assert.equal(serialized.includes('re_live_secret_key'), false);
        // Rejects Flutterwave sandbox/test keys
        const testFlw = (0, settings_1.buildNonSecretProviderStatus)({
            flwClientId: 'sandbox-client-id',
            flwClientSecret: 'FLWSECK_TEST-sandbox',
            flwEncryptionKey: 'enc',
            flwHash: 'hash',
            resendKey: null,
            resendFrom: null,
            termiiKey: null,
            termiiSender: null,
        });
        assert.equal(testFlw.flutterwaveConfigured, false);
    });
});
//# sourceMappingURL=admin.test.js.map