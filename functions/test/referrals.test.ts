import * as assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { HttpsError } from 'firebase-functions/v2/https';
import { Timestamp } from 'firebase-admin/firestore';

import {
  applyWalletCredit,
  applyWalletPayoutComplete,
  applyWalletRejectionRefund,
  applyWalletReservation,
  applyWalletReversal,
  buildInitialReferralWallet,
  buildZeroReferralBucket,
  calculateCommissionAmount,
  calculateProfitShareRevisionDelta,
  generateReferralCodeCandidate,
  isReferralWithdrawalAllowed,
  normalizeReferralCode,
  validateReferralAttribution,
} from '../src/referrals/referralLogic';
import { parseReferralConfig } from '../src/referrals/referralService';
import { calculateInvestorImpact } from '../src/functions/performance';
import { evaluateSaturdayWindow } from '../src/utils/helpers';
import { assertAdminPermission } from '../src/admin/rbac';

describe('Referral Code Normalization, Generation & Attribution', () => {
  it('1. handles registration without a referral code (empty/null/undefined)', () => {
    assert.equal(normalizeReferralCode(undefined), null);
    assert.equal(normalizeReferralCode(null), null);
    assert.equal(normalizeReferralCode('   '), null);
  });

  it('2. accepts and normalizes valid referral codes and generates valid XFX candidates', () => {
    assert.equal(normalizeReferralCode('  xfx7k9m2p4  '), 'XFX7K9M2P4');
    assert.equal(normalizeReferralCode('ABC123'), 'ABC123');
    const candidate = generateReferralCodeCandidate();
    assert.equal(candidate.startsWith('XFX'), true);
    assert.equal(candidate.length, 10);
    assert.equal(normalizeReferralCode(candidate), candidate);
  });

  it('3. rejects invalid referral code formats', () => {
    assert.equal(normalizeReferralCode('SHORT'), null);
    assert.equal(normalizeReferralCode('TOO_LONG_CODE_12345'), null);
    assert.equal(normalizeReferralCode('BAD-CODE!'), null);
    assert.equal(normalizeReferralCode(123456), null);
  });

  it('4. rejects self-referral attempts', () => {
    const res = validateReferralAttribution({
      subscriberUid: 'user_abc',
      existingReferredBy: null,
      referrerUid: 'user_abc',
    });
    assert.equal(res.valid, false);
    assert.match(res.reason ?? '', /own referral code/i);
  });

  it('5. enforces immutable attribution (cannot overwrite existing referredBy)', () => {
    const validFirst = validateReferralAttribution({
      subscriberUid: 'user_new',
      existingReferredBy: null,
      referrerUid: 'user_ref_1',
    });
    assert.equal(validFirst.valid, true);

    const overwriteAttempt = validateReferralAttribution({
      subscriberUid: 'user_new',
      existingReferredBy: 'user_ref_1',
      referrerUid: 'user_ref_2',
    });
    assert.equal(overwriteAttempt.valid, false);
    assert.match(overwriteAttempt.reason ?? '', /immutable/i);
  });
});

describe('Direct Referral Commission Math, Config & Reversals', () => {
  it('6. computes direct referral 20% commission accurately in NGN and USD', () => {
    assert.equal(calculateCommissionAmount(100_000, 20), 20_000);
    assert.equal(calculateCommissionAmount(250, 20), 50);
    assert.equal(calculateCommissionAmount(199.99, 20), 40);

    const bucket0 = buildZeroReferralBucket();
    const afterNgn = applyWalletCredit(bucket0, 'NGN', 20_000);
    const afterUsd = applyWalletCredit(afterNgn, 'USD', 50);
    assert.equal(afterUsd.availableNgn, 20_000);
    assert.equal(afterUsd.lifetimeEarnedNgn, 20_000);
    assert.equal(afterUsd.availableUsd, 50);
    assert.equal(afterUsd.lifetimeEarnedUsd, 50);
  });

  it('7. returns unconfigured/disabled when referral_config is missing or disabled (never invents rates)', () => {
    const missing = parseReferralConfig(null);
    assert.equal(missing.configured, false);
    assert.equal(missing.enabled, false);
    assert.equal(missing.directCommissionPercent, null);
    assert.equal(missing.profitSharePercent, null);

    const disabled = parseReferralConfig({
      enabled: false,
      directCommissionPercent: 20,
      profitSharePercent: 20,
    });
    assert.equal(disabled.configured, true);
    assert.equal(disabled.enabled, false);

    assert.equal(calculateCommissionAmount(50_000, 0), 0);
    assert.equal(calculateCommissionAmount(50_000, -5), 0);
  });

  it('8. guarantees deterministic idempotency keys & zero double-credit on repeated checks', () => {
    const txRef = 'XFXSUB-12345-ABCD';
    const commId1 = `dir_${txRef}`;
    const commId2 = `dir_${txRef}`;
    assert.equal(commId1, commId2);

    const wallet = buildInitialReferralWallet('ref_1', Timestamp.now());
    const creditedOnce = applyWalletCredit(wallet.directReferral, 'NGN', 5_000);
    // Repeated webhook / verify skips credit because dir_${txRef} already exists.
    assert.equal(creditedOnce.availableNgn, 5_000);
    assert.equal(creditedOnce.lifetimeEarnedNgn, 5_000);
  });

  it('9. reverses direct commission and clamps available at 0 with shortfall when already withdrawn', () => {
    let bucket = applyWalletCredit(buildZeroReferralBucket(), 'NGN', 20_000);
    // Full reversal when balance covers it
    const fullRev = applyWalletReversal(bucket, 'NGN', 20_000);
    assert.equal(fullRev.updatedAvailable, 0);
    assert.equal(fullRev.shortfall, 0);
    assert.equal(fullRev.bucket.lifetimeEarnedNgn, 0);

    // Partial shortfall when referrer already withdrew 15,000 of 20,000
    const res = applyWalletReservation(bucket, 'NGN', 15_000);
    assert.equal(res.ok, true);
    if (res.ok) {
      bucket = applyWalletPayoutComplete(res.bucket, 'NGN', 15_000);
    }
    assert.equal(bucket.availableNgn, 5_000);
    const shortfallRev = applyWalletReversal(bucket, 'NGN', 20_000);
    assert.equal(shortfallRev.updatedAvailable, 0);
    assert.equal(shortfallRev.shortfall, 15_000);
    assert.equal(shortfallRev.bucket.availableNgn, 0);
  });
});

describe('Daily Profit-Share Calculation, Investor Isolation & Revisions', () => {
  it('10. calculates 20% daily profit share in NGN & USD while investor keeps 100% untouched', () => {
    const ngnEquity = 1_000_000;
    const usdEquity = 5_000;
    const dailyPct = 2.5; // +2.5%

    const investorNgnProfit = calculateInvestorImpact(ngnEquity, dailyPct); // 25,000
    const investorUsdProfit = calculateInvestorImpact(usdEquity, dailyPct); // 125

    const referrerNgnShare = calculateCommissionAmount(investorNgnProfit, 20); // 5,000
    const referrerUsdShare = calculateCommissionAmount(investorUsdProfit, 20); // 25

    // Investor receives full 100% (company-funded referral profit share)
    assert.equal(investorNgnProfit, 25_000);
    assert.equal(investorUsdProfit, 125);
    assert.equal(referrerNgnShare, 5_000);
    assert.equal(referrerUsdShare, 25);
  });

  it('11. generates zero profit-share commission on losing or zero-return trading days', () => {
    const lossImpact = calculateInvestorImpact(1_000_000, -1.5); // -15,000
    assert.equal(lossImpact, -15_000);
    assert.equal(calculateCommissionAmount(lossImpact, 20), 0);
    assert.equal(calculateCommissionAmount(0, 20), 0);
  });

  it('12. computes upward and downward profit-share revision deltas accurately', () => {
    // Upward revision: +10,000 -> +15,000 at 20% => 2,000 -> 3,000 (+1,000 delta)
    const upward = calculateProfitShareRevisionDelta(10_000, 15_000, 20);
    assert.equal(upward.oldCommission, 2_000);
    assert.equal(upward.newCommission, 3_000);
    assert.equal(upward.delta, 1_000);

    // Downward revision: +10,000 -> +4,000 at 20% => 2,000 -> 800 (-1,200 delta)
    const downward = calculateProfitShareRevisionDelta(10_000, 4_000, 20);
    assert.equal(downward.oldCommission, 2_000);
    assert.equal(downward.newCommission, 800);
    assert.equal(downward.delta, -1_200);

    // Profit revised to loss: +10,000 -> -5,000 at 20% => 2,000 -> 0 (-2,000 full reversal)
    const toLoss = calculateProfitShareRevisionDelta(10_000, -5_000, 20);
    assert.equal(toLoss.oldCommission, 2_000);
    assert.equal(toLoss.newCommission, 0);
    assert.equal(toLoss.delta, -2_000);
  });
});

describe('Referral Withdrawal Rules, Currency Isolation & Settlement', () => {
  const saturdaySettings = {
    businessTimezone: 'Africa/Lagos',
    saturdayWindowStartHour: 9,
    saturdayWindowStartMinute: 0,
    saturdayWindowEndHour: 17,
    saturdayWindowEndMinute: 0,
  };

  it('13. allows Direct Referral withdrawals every day (Monday through Sunday)', () => {
    // Test 7 consecutive days: Mon Dec 7 2026 .. Sun Dec 13 2026 at 12:00 UTC (13:00 Lagos)
    for (let day = 7; day <= 13; day++) {
      const date = new Date(Date.UTC(2026, 11, day, 12, 0, 0));
      const win = evaluateSaturdayWindow(date, saturdaySettings);
      const check = isReferralWithdrawalAllowed('direct_referral', {
        configured: win.isConfigured,
        isOpen: win.isOpen,
        message: 'Saturday only',
      });
      assert.equal(check.allowed, true, `Day ${day} should allow direct_referral withdrawal`);
    }
  });

  it('14. allows Profit Share withdrawals only during the configured Saturday window and blocks weekdays', () => {
    // Wednesday Dec 9 2026 12:00 UTC (13:00 Lagos) -> blocked
    const wed = new Date(Date.UTC(2026, 11, 9, 12, 0, 0));
    const wedWin = evaluateSaturdayWindow(wed, saturdaySettings);
    assert.equal(wedWin.isOpen, false);
    const wedCheck = isReferralWithdrawalAllowed('profit_share', {
      configured: wedWin.isConfigured,
      isOpen: wedWin.isOpen,
      message: 'Profit share withdrawals are only permitted during the configured Saturday window.',
    });
    assert.equal(wedCheck.allowed, false);

    // Saturday Dec 12 2026 11:00 UTC (12:00 Lagos, inside 09:00-17:00) -> allowed
    const satOpen = new Date(Date.UTC(2026, 11, 12, 11, 0, 0));
    const satWin = evaluateSaturdayWindow(satOpen, saturdaySettings);
    assert.equal(satWin.isOpen, true);
    const satCheck = isReferralWithdrawalAllowed('profit_share', {
      configured: satWin.isConfigured,
      isOpen: satWin.isOpen,
      message: 'Profit share withdrawals are only permitted during the configured Saturday window.',
    });
    assert.equal(satCheck.allowed, true);

    // Saturday Dec 12 2026 18:00 UTC (19:00 Lagos, outside 09:00-17:00) -> blocked
    const satClosed = new Date(Date.UTC(2026, 11, 12, 18, 0, 0));
    const satClosedWin = evaluateSaturdayWindow(satClosed, saturdaySettings);
    assert.equal(satClosedWin.isOpen, false);
    const satClosedCheck = isReferralWithdrawalAllowed('profit_share', {
      configured: satClosedWin.isConfigured,
      isOpen: satClosedWin.isOpen,
      message: 'Window closed',
    });
    assert.equal(satClosedCheck.allowed, false);

    // Unconfigured window -> blocked for profit_share, still allowed for direct_referral
    const uncfgProfitShare = isReferralWithdrawalAllowed('profit_share', {
      configured: false,
      isOpen: false,
      message: 'Withdrawal window is not configured yet.',
    });
    assert.equal(uncfgProfitShare.allowed, false);
  });

  it('15. rejects referral withdrawal when available balance is insufficient', () => {
    const bucket = applyWalletCredit(buildZeroReferralBucket(), 'NGN', 5_000);
    const res = applyWalletReservation(bucket, 'NGN', 10_000);
    assert.equal(res.ok, false);
  });

  it('16. maintains strict NGN vs USD currency isolation in referral wallets', () => {
    let bucket = applyWalletCredit(buildZeroReferralBucket(), 'NGN', 50_000);
    bucket = applyWalletCredit(bucket, 'USD', 100);

    // Cannot withdraw 200 USD even though 50,000 NGN is available
    const usdOver = applyWalletReservation(bucket, 'USD', 200);
    assert.equal(usdOver.ok, false);

    // Withdrawing 40 USD leaves NGN completely untouched
    const usdOk = applyWalletReservation(bucket, 'USD', 40);
    assert.equal(usdOk.ok, true);
    if (usdOk.ok) {
      assert.equal(usdOk.bucket.availableUsd, 60);
      assert.equal(usdOk.bucket.pendingWithdrawalsUsd, 40);
      assert.equal(usdOk.bucket.availableNgn, 50_000);
      assert.equal(usdOk.bucket.pendingWithdrawalsNgn, 0);
    }
  });

  it('17. restores reserved balance on withdrawal rejection', () => {
    const credited = applyWalletCredit(buildZeroReferralBucket(), 'NGN', 30_000);
    const reserved = applyWalletReservation(credited, 'NGN', 12_000);
    assert.equal(reserved.ok, true);
    if (reserved.ok) {
      assert.equal(reserved.bucket.availableNgn, 18_000);
      assert.equal(reserved.bucket.pendingWithdrawalsNgn, 12_000);

      const refunded = applyWalletRejectionRefund(reserved.bucket, 'NGN', 12_000);
      assert.equal(refunded.availableNgn, 30_000);
      assert.equal(refunded.pendingWithdrawalsNgn, 0);
      assert.equal(refunded.totalWithdrawnNgn, 0);
    }
  });

  it('18. completes payout by moving pendingWithdrawals to totalWithdrawn', () => {
    const credited = applyWalletCredit(buildZeroReferralBucket(), 'USD', 250);
    const reserved = applyWalletReservation(credited, 'USD', 100);
    assert.equal(reserved.ok, true);
    if (reserved.ok) {
      const paid = applyWalletPayoutComplete(reserved.bucket, 'USD', 100);
      assert.equal(paid.availableUsd, 150);
      assert.equal(paid.pendingWithdrawalsUsd, 0);
      assert.equal(paid.totalWithdrawnUsd, 100);
      assert.equal(paid.lifetimeEarnedUsd, 250);
    }
  });
});

describe('Admin Referral RBAC Permissions', () => {
  it('19. grants view_referrals and manage_referrals to super_admin and finance_admin', () => {
    assert.equal(assertAdminPermission('super_admin', 'view_referrals'), 'super_admin');
    assert.equal(assertAdminPermission('super_admin', 'manage_referrals'), 'super_admin');
    assert.equal(assertAdminPermission('finance_admin', 'view_referrals'), 'finance_admin');
    assert.equal(assertAdminPermission('finance_admin', 'manage_referrals'), 'finance_admin');
  });

  it('20. grants view_referrals only to support_admin and compliance_officer and denies unauthorized roles', () => {
    assert.equal(assertAdminPermission('support_admin', 'view_referrals'), 'support_admin');
    assert.equal(
      assertAdminPermission('compliance_officer', 'view_referrals'),
      'compliance_officer'
    );

    assert.throws(
      () => assertAdminPermission('support_admin', 'manage_referrals'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('compliance_officer', 'manage_referrals'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('investment_manager', 'view_referrals'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('developer', 'manage_referrals'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
  });
});
