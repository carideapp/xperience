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
const crypto = __importStar(require("node:crypto"));
const node_test_1 = require("node:test");
const https_1 = require("firebase-functions/v2/https");
const helpers_1 = require("../src/utils/helpers");
const secrets_1 = require("../src/config/secrets");
const flutterwave_1 = require("../src/payments/flutterwave");
const resend_1 = require("../src/notifications/resend");
const termii_1 = require("../src/notifications/termii");
const investments_1 = require("../src/functions/investments");
const performance_1 = require("../src/functions/performance");
(0, node_test_1.describe)('Calendar & Investment Rules', () => {
    (0, node_test_1.it)('adds calendar months with end-of-month clamping', () => {
        const jan31 = new Date('2026-01-31T10:00:00.000Z');
        const feb = (0, helpers_1.addMonthsExact)(jan31, 1);
        assert.equal(feb.toISOString().slice(0, 10), '2026-02-28');
        const leapJan31 = new Date('2024-01-31T10:00:00.000Z');
        const leapFeb = (0, helpers_1.addMonthsExact)(leapJan31, 1);
        assert.equal(leapFeb.toISOString().slice(0, 10), '2024-02-29');
        const oneYear = (0, helpers_1.addMonthsExact)(new Date('2026-03-15T00:00:00.000Z'), 12);
        assert.equal(oneYear.toISOString().slice(0, 10), '2027-03-15');
    });
    (0, node_test_1.it)('rejects investment when maturity exceeds subscription expiry', () => {
        const now = new Date('2026-06-01T00:00:00.000Z');
        assert.throws(() => (0, investments_1.validateInvestmentRules)({
            now,
            currency: 'NGN',
            amount: 100000,
            durationMonths: 6,
            availableBalance: 200000,
            packageData: {
                name: 'XFX SMART',
                isAvailable: true,
                availableDurationsMonths: [3, 6, 12],
            },
            subscriptionData: {
                packageId: 'xfx_smart',
                status: 'active',
                expiryDate: new Date('2026-10-01T00:00:00.000Z'),
            },
        }), (err) => err instanceof https_1.HttpsError && err.code === 'failed-precondition');
    });
    (0, node_test_1.it)('rejects investment when wallet balance in matching currency is insufficient', () => {
        const now = new Date('2026-06-01T00:00:00.000Z');
        assert.throws(() => (0, investments_1.validateInvestmentRules)({
            now,
            currency: 'USD',
            amount: 500,
            durationMonths: 3,
            availableBalance: 450,
            packageData: {
                name: 'XFX SMARTPRO',
                isAvailable: true,
                availableDurationsMonths: [3, 6],
            },
            subscriptionData: {
                packageId: 'xfx_smartpro',
                status: 'active',
                expiryDate: new Date('2026-12-31T00:00:00.000Z'),
            },
        }), (err) => err instanceof https_1.HttpsError && err.code === 'failed-precondition');
    });
    (0, node_test_1.it)('accepts valid investment within subscription validity', () => {
        const now = new Date('2026-06-01T00:00:00.000Z');
        const result = (0, investments_1.validateInvestmentRules)({
            now,
            currency: 'NGN',
            amount: 150000,
            durationMonths: 6,
            availableBalance: 200000,
            packageData: {
                name: 'XFX SMART',
                isAvailable: true,
                availableDurationsMonths: [3, 6, 12],
                minInvestmentNgn: 50000,
            },
            subscriptionData: {
                packageId: 'xfx_smart',
                status: 'active',
                expiryDate: new Date('2026-12-31T00:00:00.000Z'),
            },
        });
        assert.equal(result.maturityDate.toISOString().slice(0, 10), '2026-12-01');
    });
});
(0, node_test_1.describe)('Saturday Withdrawal Window (Timezone-Aware)', () => {
    const settings = {
        businessTimezone: 'Africa/Lagos', // UTC+1
        saturdayWindowStartHour: 8,
        saturdayWindowStartMinute: 0,
        saturdayWindowEndHour: 18,
        saturdayWindowEndMinute: 0,
        minWithdrawalNgn: 5000,
        minWithdrawalUsd: 10,
    };
    (0, node_test_1.it)('returns unconfigured when settings are missing', () => {
        const res = (0, helpers_1.evaluateSaturdayWindow)(new Date('2026-11-28T10:00:00.000Z'), null);
        assert.equal(res.isConfigured, false);
        assert.equal(res.isOpen, false);
    });
    (0, node_test_1.it)('opens on Saturday within configured business timezone hours', () => {
        // 2026-11-28 is Saturday; 09:30 UTC == 10:30 Africa/Lagos
        const res = (0, helpers_1.evaluateSaturdayWindow)(new Date('2026-11-28T09:30:00.000Z'), settings);
        assert.equal(res.isConfigured, true);
        assert.equal(res.isOpen, true);
        assert.equal(res.openTimeLabel, '08:00');
        assert.equal(res.closeTimeLabel, '18:00');
    });
    (0, node_test_1.it)('closes on Saturday outside configured hours and on weekdays', () => {
        // 2026-11-28 17:30 UTC == 18:30 Africa/Lagos (closed)
        const afterClose = (0, helpers_1.evaluateSaturdayWindow)(new Date('2026-11-28T17:30:00.000Z'), settings);
        assert.equal(afterClose.isOpen, false);
        // 2026-11-27 is Friday
        const friday = (0, helpers_1.evaluateSaturdayWindow)(new Date('2026-11-27T10:00:00.000Z'), settings);
        assert.equal(friday.isOpen, false);
    });
});
(0, node_test_1.describe)('Live-Only Providers & Security Guards', () => {
    (0, node_test_1.it)('rejects Flutterwave test keys and validates v4 HMAC-SHA256 webhook signature', () => {
        assert.equal((0, secrets_1.isLiveFlutterwaveKey)('FLWSECK_TEST-123456-X'), false);
        assert.equal((0, secrets_1.isLiveFlutterwaveKey)('FLWSECK-liveprodkey123-X'), true);
        assert.equal((0, secrets_1.isLiveFlutterwaveV4Config)(null, 'secret'), false);
        assert.equal((0, secrets_1.isLiveFlutterwaveV4Config)('sandbox-id', 'secret'), false);
        assert.equal((0, secrets_1.isLiveFlutterwaveV4Config)('cb9033c3-7cfd-4cad-97e3-47e908750ab2', 'live_secret'), true);
        const secret = 'webhook-secret-hash';
        const rawBody = Buffer.from(JSON.stringify({ type: 'charge.completed', data: { reference: 'XFXDEP-1' } }));
        const validSig = crypto.createHmac('sha256', secret).update(rawBody).digest('base64');
        assert.equal((0, flutterwave_1.verifyFlutterwaveWebhookSignature)(rawBody, validSig, secret), true);
        assert.equal((0, flutterwave_1.verifyFlutterwaveWebhookSignature)(Buffer.from('{"tampered":true}'), validSig, secret), false);
        assert.equal((0, flutterwave_1.verifyFlutterwaveWebhookSignature)(rawBody, validSig, 'wrong-secret'), false);
        assert.equal((0, flutterwave_1.verifyFlutterwaveWebhookSignature)(rawBody, undefined, secret), false);
    });
    (0, node_test_1.it)('throws failed-precondition when Resend secrets are missing', async () => {
        delete process.env.RESEND_API_KEY;
        delete process.env.RESEND_FROM_EMAIL;
        await assert.rejects(() => (0, resend_1.sendResendEmail)({
            to: 'user@example.com',
            subject: 'Test',
            html: '<p>Hello</p>',
        }), (err) => err instanceof https_1.HttpsError &&
            err.code === 'failed-precondition' &&
            err.message === 'Email service is not configured yet.');
    });
    (0, node_test_1.it)('throws failed-precondition when Termii secrets are missing', async () => {
        delete process.env.TERMII_API_KEY;
        delete process.env.TERMII_SENDER_ID;
        await assert.rejects(() => (0, termii_1.sendTermiiSms)({
            to: '+2348000000000',
            message: 'Code 123456',
        }), (err) => err instanceof https_1.HttpsError &&
            err.code === 'failed-precondition' &&
            err.message === 'SMS OTP service is not configured yet.');
    });
    (0, node_test_1.it)('hashes and verifies PINs and TOTP codes accurately', () => {
        const hash = (0, helpers_1.hashSecret)('4829');
        assert.equal((0, helpers_1.verifyHashedSecret)('4829', hash), true);
        assert.equal((0, helpers_1.verifyHashedSecret)('0000', hash), false);
        const secret = (0, helpers_1.generateBase32Secret)(20);
        const nowMs = 1_700_000_000_000;
        const counter = Math.floor(nowMs / 1000 / 30);
        const code = (0, helpers_1.computeTotpCode)(secret, counter);
        assert.equal((0, helpers_1.verifyTotpCode)(secret, code, 1, nowMs), true);
        assert.equal((0, helpers_1.verifyTotpCode)(secret, '000000', 0, nowMs), false);
    });
    (0, node_test_1.it)('calculates investor performance impact accurately', () => {
        assert.equal((0, performance_1.calculateInvestorImpact)(100000, 1.25), 1250);
        assert.equal((0, performance_1.calculateInvestorImpact)(100000, -0.75), -750);
    });
});
//# sourceMappingURL=backend.test.js.map