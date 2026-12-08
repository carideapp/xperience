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
const authSecurity_1 = require("../src/admin/authSecurity");
const rbac_1 = require("../src/admin/rbac");
const support_1 = require("../src/functions/support");
const settings_1 = require("../src/admin/settings");
const overview_1 = require("../src/admin/overview");
(0, node_test_1.describe)('Admin Login Rate Limiting Logic', () => {
    (0, node_test_1.it)('normalizes and deterministically hashes admin emails', () => {
        const email = (0, authSecurity_1.normalizeAdminEmail)('  Admin@XperienceFx.com ');
        assert.equal(email, 'admin@xperiencefx.com');
        const h1 = (0, authSecurity_1.hashAdminLoginEmail)(email);
        const h2 = (0, authSecurity_1.hashAdminLoginEmail)('admin@xperiencefx.com');
        assert.equal(h1, h2);
        assert.equal(h1.length, 64);
        assert.throws(() => (0, authSecurity_1.normalizeAdminEmail)('not-an-email'), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
    });
    (0, node_test_1.it)('allows fewer than 5 failed attempts and locks on the 5th failure', () => {
        const t0 = 1_700_000_000_000;
        let state = null;
        const initial = (0, authSecurity_1.evaluateAdminLoginRateLimit)(state, t0);
        assert.deepEqual(initial, {
            allowed: true,
            remainingAttempts: authSecurity_1.ADMIN_LOGIN_MAX_ATTEMPTS,
            retryAfterSeconds: 0,
        });
        for (let attempt = 1; attempt <= 4; attempt++) {
            const step = (0, authSecurity_1.computeNextAdminLoginState)(state, false, t0 + attempt * 1000);
            assert.equal(step.clear, false);
            assert.equal(step.justLockedOut, false);
            assert.equal(step.result.allowed, true);
            assert.equal(step.result.remainingAttempts, authSecurity_1.ADMIN_LOGIN_MAX_ATTEMPTS - attempt);
            assert.equal(step.result.retryAfterSeconds, 0);
            state = step.nextState;
        }
        // 5th failure triggers 15-minute lockout
        const lockStep = (0, authSecurity_1.computeNextAdminLoginState)(state, false, t0 + 5000);
        assert.equal(lockStep.justLockedOut, true);
        assert.equal(lockStep.result.allowed, false);
        assert.equal(lockStep.result.remainingAttempts, 0);
        assert.equal(lockStep.result.retryAfterSeconds, 900);
        state = lockStep.nextState;
        // Subsequent check during lockout stays blocked
        const midLock = (0, authSecurity_1.evaluateAdminLoginRateLimit)(state, t0 + 5000 + 60_000);
        assert.equal(midLock.allowed, false);
        assert.equal(midLock.remainingAttempts, 0);
        assert.equal(midLock.retryAfterSeconds, 840);
    });
    (0, node_test_1.it)('resets after the 15-minute window expires', () => {
        const t0 = 1_700_000_000_000;
        let state = null;
        for (let i = 0; i < 5; i++) {
            state = (0, authSecurity_1.computeNextAdminLoginState)(state, false, t0 + i * 1000).nextState;
        }
        const afterWindow = t0 + 4000 + authSecurity_1.ADMIN_LOGIN_WINDOW_MS + 1000;
        const check = (0, authSecurity_1.evaluateAdminLoginRateLimit)(state, afterWindow);
        assert.deepEqual(check, {
            allowed: true,
            remainingAttempts: authSecurity_1.ADMIN_LOGIN_MAX_ATTEMPTS,
            retryAfterSeconds: 0,
        });
        const nextFail = (0, authSecurity_1.computeNextAdminLoginState)(state, false, afterWindow);
        assert.equal(nextFail.result.allowed, true);
        assert.equal(nextFail.result.remainingAttempts, authSecurity_1.ADMIN_LOGIN_MAX_ATTEMPTS - 1);
        assert.equal(nextFail.nextState?.failedCount, 1);
    });
    (0, node_test_1.it)('clears failed attempts on successful login', () => {
        const t0 = 1_700_000_000_000;
        const fail1 = (0, authSecurity_1.computeNextAdminLoginState)(null, false, t0).nextState;
        const fail2 = (0, authSecurity_1.computeNextAdminLoginState)(fail1, false, t0 + 1000).nextState;
        const ok = (0, authSecurity_1.computeNextAdminLoginState)(fail2, true, t0 + 2000);
        assert.equal(ok.clear, true);
        assert.equal(ok.nextState, null);
        assert.deepEqual(ok.result, {
            allowed: true,
            remainingAttempts: authSecurity_1.ADMIN_LOGIN_MAX_ATTEMPTS,
            retryAfterSeconds: 0,
        });
    });
});
(0, node_test_1.describe)('Support Validation & RBAC Permissions', () => {
    (0, node_test_1.it)('validates support subjects, messages, statuses, and previews', () => {
        assert.equal((0, support_1.validateSupportSubject)('  Deposit pending  '), 'Deposit pending');
        assert.throws(() => (0, support_1.validateSupportSubject)('ab'), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.throws(() => (0, support_1.validateSupportSubject)('a'.repeat(151)), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.equal((0, support_1.validateSupportMessage)('  Need help  ', 1, 2000), 'Need help');
        assert.throws(() => (0, support_1.validateSupportMessage)('   ', 1, 2000), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.throws(() => (0, support_1.validateSupportMessage)('hi', 3, 2000), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.equal((0, support_1.validateSupportStatus)('open'), 'open');
        assert.equal((0, support_1.validateSupportStatus)('resolved'), 'resolved');
        assert.throws(() => (0, support_1.validateSupportStatus)('closed'), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.equal((0, support_1.buildMessagePreview)('Hello   world\nfrom support', 50), 'Hello world from support');
        const longPreview = (0, support_1.buildMessagePreview)('x'.repeat(200), 20);
        assert.equal(longPreview.length, 20);
        assert.ok(longPreview.endsWith('…'));
    });
    (0, node_test_1.it)('enforces view_support and manage_support RBAC permissions', () => {
        assert.equal((0, rbac_1.assertAdminPermission)('super_admin', 'view_support'), 'super_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('super_admin', 'manage_support'), 'super_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('support_admin', 'view_support'), 'support_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('support_admin', 'manage_support'), 'support_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('compliance_officer', 'view_support'), 'compliance_officer');
        assert.equal((0, rbac_1.hasAdminPermission)('compliance_officer', 'manage_support'), false);
        assert.throws(() => (0, rbac_1.assertAdminPermission)('compliance_officer', 'manage_support'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('finance_admin', 'view_support'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('developer', 'view_support'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
    });
});
(0, node_test_1.describe)('Platform Maintenance Mode & Support Contact Validation', () => {
    (0, node_test_1.it)('accepts valid maintenance mode and support contact settings', () => {
        const res = (0, settings_1.validateMaintenanceAndSupportSettings)({
            maintenanceMode: true,
            maintenanceMessage: 'Scheduled upgrade in progress.',
            supportEmail: 'Support@XperienceFx.com',
            supportPhone: '+234 800 000 0000',
        });
        assert.deepEqual(res, {
            maintenanceMode: true,
            maintenanceMessage: 'Scheduled upgrade in progress.',
            supportEmail: 'support@xperiencefx.com',
            supportPhone: '+234 800 000 0000',
        });
        const defaults = (0, settings_1.validateMaintenanceAndSupportSettings)({});
        assert.deepEqual(defaults, {
            maintenanceMode: false,
            maintenanceMessage: null,
            supportEmail: null,
            supportPhone: null,
        });
    });
    (0, node_test_1.it)('rejects invalid maintenanceMode, overlong messages, and bad supportEmail', () => {
        assert.throws(() => (0, settings_1.validateMaintenanceAndSupportSettings)({ maintenanceMode: 'yes' }), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.throws(() => (0, settings_1.validateMaintenanceAndSupportSettings)({ maintenanceMessage: 'a'.repeat(501) }), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.throws(() => (0, settings_1.validateMaintenanceAndSupportSettings)({ supportEmail: 'invalid-email' }), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
        assert.throws(() => (0, settings_1.validateMaintenanceAndSupportSettings)({ supportPhone: '1'.repeat(41) }), (err) => err instanceof https_1.HttpsError && err.code === 'invalid-argument');
    });
});
(0, node_test_1.describe)('Overview 14-Day Cashflow Chart Aggregation', () => {
    (0, node_test_1.it)('aggregates NGN and USD deposits and withdrawals across 14 UTC days and ignores out-of-window entries', () => {
        const now = new Date('2026-12-02T15:30:00.000Z');
        const series = (0, overview_1.buildDailyCashflowSeries)({
            now,
            days: 14,
            deposits: [
                { dateIso: '2026-12-02T10:00:00.000Z', currency: 'NGN', amount: 150000 },
                { dateIso: '2026-12-02T12:00:00.000Z', currency: 'NGN', amount: 50000.25 },
                { dateIso: '2026-12-01T08:00:00.000Z', currency: 'USD', amount: 250.5 },
                { dateIso: '2026-11-01T08:00:00.000Z', currency: 'NGN', amount: 999999 }, // out of 14-day window
            ],
            withdrawals: [
                { dateIso: '2026-12-02T11:00:00.000Z', currency: 'NGN', amount: 40000 },
                { dateIso: '2026-11-19T00:00:00.000Z', currency: 'USD', amount: 100 }, // exact start of 14-day window
            ],
        });
        assert.equal(series.length, 14);
        assert.equal(series[0].date, '2026-11-19');
        assert.equal(series[0].withdrawalsUsd, 100);
        assert.equal(series[12].date, '2026-12-01');
        assert.equal(series[12].depositsUsd, 250.5);
        assert.equal(series[13].date, '2026-12-02');
        assert.equal(series[13].depositsNgn, 200000.25);
        assert.equal(series[13].withdrawalsNgn, 40000);
        assert.equal(series[13].depositsUsd, 0);
    });
});
//# sourceMappingURL=adminDashboard.test.js.map