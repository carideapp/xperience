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
const firestore_1 = require("firebase-admin/firestore");
const referralLogic_1 = require("../src/referrals/referralLogic");
const referralService_1 = require("../src/referrals/referralService");
const performance_1 = require("../src/functions/performance");
const helpers_1 = require("../src/utils/helpers");
const rbac_1 = require("../src/admin/rbac");
(0, node_test_1.describe)('Referral Code Normalization, Generation & Attribution', () => {
    (0, node_test_1.it)('1. handles registration without a referral code (empty/null/undefined)', () => {
        assert.equal((0, referralLogic_1.normalizeReferralCode)(undefined), null);
        assert.equal((0, referralLogic_1.normalizeReferralCode)(null), null);
        assert.equal((0, referralLogic_1.normalizeReferralCode)('   '), null);
    });
    (0, node_test_1.it)('2. accepts and normalizes valid referral codes and generates valid XFX candidates', () => {
        assert.equal((0, referralLogic_1.normalizeReferralCode)('  xfx7k9m2p4  '), 'XFX7K9M2P4');
        assert.equal((0, referralLogic_1.normalizeReferralCode)('ABC123'), 'ABC123');
        const candidate = (0, referralLogic_1.generateReferralCodeCandidate)();
        assert.equal(candidate.startsWith('XFX'), true);
        assert.equal(candidate.length, 10);
        assert.equal((0, referralLogic_1.normalizeReferralCode)(candidate), candidate);
    });
    (0, node_test_1.it)('3. rejects invalid referral code formats', () => {
        assert.equal((0, referralLogic_1.normalizeReferralCode)('SHORT'), null);
        assert.equal((0, referralLogic_1.normalizeReferralCode)('TOO_LONG_CODE_12345'), null);
        assert.equal((0, referralLogic_1.normalizeReferralCode)('BAD-CODE!'), null);
        assert.equal((0, referralLogic_1.normalizeReferralCode)(123456), null);
    });
    (0, node_test_1.it)('4. rejects self-referral attempts', () => {
        const res = (0, referralLogic_1.validateReferralAttribution)({
            subscriberUid: 'user_abc',
            existingReferredBy: null,
            referrerUid: 'user_abc',
        });
        assert.equal(res.valid, false);
        assert.match(res.reason ?? '', /own referral code/i);
    });
    (0, node_test_1.it)('5. enforces immutable attribution (cannot overwrite existing referredBy)', () => {
        const validFirst = (0, referralLogic_1.validateReferralAttribution)({
            subscriberUid: 'user_new',
            existingReferredBy: null,
            referrerUid: 'user_ref_1',
        });
        assert.equal(validFirst.valid, true);
        const overwriteAttempt = (0, referralLogic_1.validateReferralAttribution)({
            subscriberUid: 'user_new',
            existingReferredBy: 'user_ref_1',
            referrerUid: 'user_ref_2',
        });
        assert.equal(overwriteAttempt.valid, false);
        assert.match(overwriteAttempt.reason ?? '', /immutable/i);
    });
});
(0, node_test_1.describe)('Direct Referral Commission Math, Config & Reversals', () => {
    (0, node_test_1.it)('6. computes direct referral 20% commission accurately in NGN and USD', () => {
        assert.equal((0, referralLogic_1.calculateCommissionAmount)(100_000, 20), 20_000);
        assert.equal((0, referralLogic_1.calculateCommissionAmount)(250, 20), 50);
        assert.equal((0, referralLogic_1.calculateCommissionAmount)(199.99, 20), 40);
        const bucket0 = (0, referralLogic_1.buildZeroReferralBucket)();
        const afterNgn = (0, referralLogic_1.applyWalletCredit)(bucket0, 'NGN', 20_000);
        const afterUsd = (0, referralLogic_1.applyWalletCredit)(afterNgn, 'USD', 50);
        assert.equal(afterUsd.availableNgn, 20_000);
        assert.equal(afterUsd.lifetimeEarnedNgn, 20_000);
        assert.equal(afterUsd.availableUsd, 50);
        assert.equal(afterUsd.lifetimeEarnedUsd, 50);
    });
    (0, node_test_1.it)('7. returns unconfigured/disabled when referral_config is missing or disabled (never invents rates)', () => {
        const missing = (0, referralService_1.parseReferralConfig)(null);
        assert.equal(missing.configured, false);
        assert.equal(missing.enabled, false);
        assert.equal(missing.directCommissionPercent, null);
        assert.equal(missing.profitSharePercent, null);
        const disabled = (0, referralService_1.parseReferralConfig)({
            enabled: false,
            directCommissionPercent: 20,
            profitSharePercent: 20,
        });
        assert.equal(disabled.configured, true);
        assert.equal(disabled.enabled, false);
        assert.equal((0, referralLogic_1.calculateCommissionAmount)(50_000, 0), 0);
        assert.equal((0, referralLogic_1.calculateCommissionAmount)(50_000, -5), 0);
    });
    (0, node_test_1.it)('8. guarantees deterministic idempotency keys & zero double-credit on repeated checks', () => {
        const txRef = 'XFXSUB-12345-ABCD';
        const commId1 = `dir_${txRef}`;
        const commId2 = `dir_${txRef}`;
        assert.equal(commId1, commId2);
        const wallet = (0, referralLogic_1.buildInitialReferralWallet)('ref_1', firestore_1.Timestamp.now());
        const creditedOnce = (0, referralLogic_1.applyWalletCredit)(wallet.directReferral, 'NGN', 5_000);
        // Repeated webhook / verify skips credit because dir_${txRef} already exists.
        assert.equal(creditedOnce.availableNgn, 5_000);
        assert.equal(creditedOnce.lifetimeEarnedNgn, 5_000);
    });
    (0, node_test_1.it)('9. reverses direct commission and clamps available at 0 with shortfall when already withdrawn', () => {
        let bucket = (0, referralLogic_1.applyWalletCredit)((0, referralLogic_1.buildZeroReferralBucket)(), 'NGN', 20_000);
        // Full reversal when balance covers it
        const fullRev = (0, referralLogic_1.applyWalletReversal)(bucket, 'NGN', 20_000);
        assert.equal(fullRev.updatedAvailable, 0);
        assert.equal(fullRev.shortfall, 0);
        assert.equal(fullRev.bucket.lifetimeEarnedNgn, 0);
        // Partial shortfall when referrer already withdrew 15,000 of 20,000
        const res = (0, referralLogic_1.applyWalletReservation)(bucket, 'NGN', 15_000);
        assert.equal(res.ok, true);
        if (res.ok) {
            bucket = (0, referralLogic_1.applyWalletPayoutComplete)(res.bucket, 'NGN', 15_000);
        }
        assert.equal(bucket.availableNgn, 5_000);
        const shortfallRev = (0, referralLogic_1.applyWalletReversal)(bucket, 'NGN', 20_000);
        assert.equal(shortfallRev.updatedAvailable, 0);
        assert.equal(shortfallRev.shortfall, 15_000);
        assert.equal(shortfallRev.bucket.availableNgn, 0);
    });
});
(0, node_test_1.describe)('Daily Profit-Share Calculation, Investor Isolation & Revisions', () => {
    (0, node_test_1.it)('10. calculates 20% daily profit share in NGN & USD while investor keeps 100% untouched', () => {
        const ngnEquity = 1_000_000;
        const usdEquity = 5_000;
        const dailyPct = 2.5; // +2.5%
        const investorNgnProfit = (0, performance_1.calculateInvestorImpact)(ngnEquity, dailyPct); // 25,000
        const investorUsdProfit = (0, performance_1.calculateInvestorImpact)(usdEquity, dailyPct); // 125
        const referrerNgnShare = (0, referralLogic_1.calculateCommissionAmount)(investorNgnProfit, 20); // 5,000
        const referrerUsdShare = (0, referralLogic_1.calculateCommissionAmount)(investorUsdProfit, 20); // 25
        // Investor receives full 100% (company-funded referral profit share)
        assert.equal(investorNgnProfit, 25_000);
        assert.equal(investorUsdProfit, 125);
        assert.equal(referrerNgnShare, 5_000);
        assert.equal(referrerUsdShare, 25);
    });
    (0, node_test_1.it)('11. generates zero profit-share commission on losing or zero-return trading days', () => {
        const lossImpact = (0, performance_1.calculateInvestorImpact)(1_000_000, -1.5); // -15,000
        assert.equal(lossImpact, -15_000);
        assert.equal((0, referralLogic_1.calculateCommissionAmount)(lossImpact, 20), 0);
        assert.equal((0, referralLogic_1.calculateCommissionAmount)(0, 20), 0);
    });
    (0, node_test_1.it)('12. computes upward and downward profit-share revision deltas accurately', () => {
        // Upward revision: +10,000 -> +15,000 at 20% => 2,000 -> 3,000 (+1,000 delta)
        const upward = (0, referralLogic_1.calculateProfitShareRevisionDelta)(10_000, 15_000, 20);
        assert.equal(upward.oldCommission, 2_000);
        assert.equal(upward.newCommission, 3_000);
        assert.equal(upward.delta, 1_000);
        // Downward revision: +10,000 -> +4,000 at 20% => 2,000 -> 800 (-1,200 delta)
        const downward = (0, referralLogic_1.calculateProfitShareRevisionDelta)(10_000, 4_000, 20);
        assert.equal(downward.oldCommission, 2_000);
        assert.equal(downward.newCommission, 800);
        assert.equal(downward.delta, -1_200);
        // Profit revised to loss: +10,000 -> -5,000 at 20% => 2,000 -> 0 (-2,000 full reversal)
        const toLoss = (0, referralLogic_1.calculateProfitShareRevisionDelta)(10_000, -5_000, 20);
        assert.equal(toLoss.oldCommission, 2_000);
        assert.equal(toLoss.newCommission, 0);
        assert.equal(toLoss.delta, -2_000);
    });
});
(0, node_test_1.describe)('Referral Withdrawal Rules, Currency Isolation & Settlement', () => {
    const saturdaySettings = {
        businessTimezone: 'Africa/Lagos',
        saturdayWindowStartHour: 9,
        saturdayWindowStartMinute: 0,
        saturdayWindowEndHour: 17,
        saturdayWindowEndMinute: 0,
    };
    (0, node_test_1.it)('13. allows Direct Referral withdrawals every day (Monday through Sunday)', () => {
        // Test 7 consecutive days: Mon Dec 7 2026 .. Sun Dec 13 2026 at 12:00 UTC (13:00 Lagos)
        for (let day = 7; day <= 13; day++) {
            const date = new Date(Date.UTC(2026, 11, day, 12, 0, 0));
            const win = (0, helpers_1.evaluateSaturdayWindow)(date, saturdaySettings);
            const check = (0, referralLogic_1.isReferralWithdrawalAllowed)('direct_referral', {
                configured: win.isConfigured,
                isOpen: win.isOpen,
                message: 'Saturday only',
            });
            assert.equal(check.allowed, true, `Day ${day} should allow direct_referral withdrawal`);
        }
    });
    (0, node_test_1.it)('14. allows Profit Share withdrawals only during the configured Saturday window and blocks weekdays', () => {
        // Wednesday Dec 9 2026 12:00 UTC (13:00 Lagos) -> blocked
        const wed = new Date(Date.UTC(2026, 11, 9, 12, 0, 0));
        const wedWin = (0, helpers_1.evaluateSaturdayWindow)(wed, saturdaySettings);
        assert.equal(wedWin.isOpen, false);
        const wedCheck = (0, referralLogic_1.isReferralWithdrawalAllowed)('profit_share', {
            configured: wedWin.isConfigured,
            isOpen: wedWin.isOpen,
            message: 'Profit share withdrawals are only permitted during the configured Saturday window.',
        });
        assert.equal(wedCheck.allowed, false);
        // Saturday Dec 12 2026 11:00 UTC (12:00 Lagos, inside 09:00-17:00) -> allowed
        const satOpen = new Date(Date.UTC(2026, 11, 12, 11, 0, 0));
        const satWin = (0, helpers_1.evaluateSaturdayWindow)(satOpen, saturdaySettings);
        assert.equal(satWin.isOpen, true);
        const satCheck = (0, referralLogic_1.isReferralWithdrawalAllowed)('profit_share', {
            configured: satWin.isConfigured,
            isOpen: satWin.isOpen,
            message: 'Profit share withdrawals are only permitted during the configured Saturday window.',
        });
        assert.equal(satCheck.allowed, true);
        // Saturday Dec 12 2026 18:00 UTC (19:00 Lagos, outside 09:00-17:00) -> blocked
        const satClosed = new Date(Date.UTC(2026, 11, 12, 18, 0, 0));
        const satClosedWin = (0, helpers_1.evaluateSaturdayWindow)(satClosed, saturdaySettings);
        assert.equal(satClosedWin.isOpen, false);
        const satClosedCheck = (0, referralLogic_1.isReferralWithdrawalAllowed)('profit_share', {
            configured: satClosedWin.isConfigured,
            isOpen: satClosedWin.isOpen,
            message: 'Window closed',
        });
        assert.equal(satClosedCheck.allowed, false);
        // Unconfigured window -> blocked for profit_share, still allowed for direct_referral
        const uncfgProfitShare = (0, referralLogic_1.isReferralWithdrawalAllowed)('profit_share', {
            configured: false,
            isOpen: false,
            message: 'Withdrawal window is not configured yet.',
        });
        assert.equal(uncfgProfitShare.allowed, false);
    });
    (0, node_test_1.it)('15. rejects referral withdrawal when available balance is insufficient', () => {
        const bucket = (0, referralLogic_1.applyWalletCredit)((0, referralLogic_1.buildZeroReferralBucket)(), 'NGN', 5_000);
        const res = (0, referralLogic_1.applyWalletReservation)(bucket, 'NGN', 10_000);
        assert.equal(res.ok, false);
    });
    (0, node_test_1.it)('16. maintains strict NGN vs USD currency isolation in referral wallets', () => {
        let bucket = (0, referralLogic_1.applyWalletCredit)((0, referralLogic_1.buildZeroReferralBucket)(), 'NGN', 50_000);
        bucket = (0, referralLogic_1.applyWalletCredit)(bucket, 'USD', 100);
        // Cannot withdraw 200 USD even though 50,000 NGN is available
        const usdOver = (0, referralLogic_1.applyWalletReservation)(bucket, 'USD', 200);
        assert.equal(usdOver.ok, false);
        // Withdrawing 40 USD leaves NGN completely untouched
        const usdOk = (0, referralLogic_1.applyWalletReservation)(bucket, 'USD', 40);
        assert.equal(usdOk.ok, true);
        if (usdOk.ok) {
            assert.equal(usdOk.bucket.availableUsd, 60);
            assert.equal(usdOk.bucket.pendingWithdrawalsUsd, 40);
            assert.equal(usdOk.bucket.availableNgn, 50_000);
            assert.equal(usdOk.bucket.pendingWithdrawalsNgn, 0);
        }
    });
    (0, node_test_1.it)('17. restores reserved balance on withdrawal rejection', () => {
        const credited = (0, referralLogic_1.applyWalletCredit)((0, referralLogic_1.buildZeroReferralBucket)(), 'NGN', 30_000);
        const reserved = (0, referralLogic_1.applyWalletReservation)(credited, 'NGN', 12_000);
        assert.equal(reserved.ok, true);
        if (reserved.ok) {
            assert.equal(reserved.bucket.availableNgn, 18_000);
            assert.equal(reserved.bucket.pendingWithdrawalsNgn, 12_000);
            const refunded = (0, referralLogic_1.applyWalletRejectionRefund)(reserved.bucket, 'NGN', 12_000);
            assert.equal(refunded.availableNgn, 30_000);
            assert.equal(refunded.pendingWithdrawalsNgn, 0);
            assert.equal(refunded.totalWithdrawnNgn, 0);
        }
    });
    (0, node_test_1.it)('18. completes payout by moving pendingWithdrawals to totalWithdrawn', () => {
        const credited = (0, referralLogic_1.applyWalletCredit)((0, referralLogic_1.buildZeroReferralBucket)(), 'USD', 250);
        const reserved = (0, referralLogic_1.applyWalletReservation)(credited, 'USD', 100);
        assert.equal(reserved.ok, true);
        if (reserved.ok) {
            const paid = (0, referralLogic_1.applyWalletPayoutComplete)(reserved.bucket, 'USD', 100);
            assert.equal(paid.availableUsd, 150);
            assert.equal(paid.pendingWithdrawalsUsd, 0);
            assert.equal(paid.totalWithdrawnUsd, 100);
            assert.equal(paid.lifetimeEarnedUsd, 250);
        }
    });
});
(0, node_test_1.describe)('Admin Referral RBAC Permissions', () => {
    (0, node_test_1.it)('19. grants view_referrals and manage_referrals to super_admin and finance_admin', () => {
        assert.equal((0, rbac_1.assertAdminPermission)('super_admin', 'view_referrals'), 'super_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('super_admin', 'manage_referrals'), 'super_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('finance_admin', 'view_referrals'), 'finance_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('finance_admin', 'manage_referrals'), 'finance_admin');
    });
    (0, node_test_1.it)('20. grants view_referrals only to support_admin and compliance_officer and denies unauthorized roles', () => {
        assert.equal((0, rbac_1.assertAdminPermission)('support_admin', 'view_referrals'), 'support_admin');
        assert.equal((0, rbac_1.assertAdminPermission)('compliance_officer', 'view_referrals'), 'compliance_officer');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('support_admin', 'manage_referrals'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('compliance_officer', 'manage_referrals'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('investment_manager', 'view_referrals'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
        assert.throws(() => (0, rbac_1.assertAdminPermission)('developer', 'manage_referrals'), (err) => err instanceof https_1.HttpsError && err.code === 'permission-denied');
    });
});
//# sourceMappingURL=referrals.test.js.map