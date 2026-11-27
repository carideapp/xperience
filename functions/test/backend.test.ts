import * as assert from 'node:assert/strict';
import * as crypto from 'node:crypto';
import { describe, it } from 'node:test';
import { HttpsError } from 'firebase-functions/v2/https';

import {
  addMonthsExact,
  computeTotpCode,
  evaluateSaturdayWindow,
  generateBase32Secret,
  hashSecret,
  verifyHashedSecret,
  verifyTotpCode,
} from '../src/utils/helpers';
import { isLiveFlutterwaveKey, isLiveFlutterwaveV4Config } from '../src/config/secrets';
import { verifyFlutterwaveWebhookSignature } from '../src/payments/flutterwave';
import { sendResendEmail } from '../src/notifications/resend';
import { sendTermiiSms } from '../src/notifications/termii';
import { validateInvestmentRules } from '../src/functions/investments';
import { calculateInvestorImpact } from '../src/functions/performance';

describe('Calendar & Investment Rules', () => {
  it('adds calendar months with end-of-month clamping', () => {
    const jan31 = new Date('2026-01-31T10:00:00.000Z');
    const feb = addMonthsExact(jan31, 1);
    assert.equal(feb.toISOString().slice(0, 10), '2026-02-28');

    const leapJan31 = new Date('2024-01-31T10:00:00.000Z');
    const leapFeb = addMonthsExact(leapJan31, 1);
    assert.equal(leapFeb.toISOString().slice(0, 10), '2024-02-29');

    const oneYear = addMonthsExact(new Date('2026-03-15T00:00:00.000Z'), 12);
    assert.equal(oneYear.toISOString().slice(0, 10), '2027-03-15');
  });

  it('rejects investment when maturity exceeds subscription expiry', () => {
    const now = new Date('2026-06-01T00:00:00.000Z');
    assert.throws(
      () =>
        validateInvestmentRules({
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
        }),
      (err: unknown) => err instanceof HttpsError && err.code === 'failed-precondition'
    );
  });

  it('rejects investment when wallet balance in matching currency is insufficient', () => {
    const now = new Date('2026-06-01T00:00:00.000Z');
    assert.throws(
      () =>
        validateInvestmentRules({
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
        }),
      (err: unknown) => err instanceof HttpsError && err.code === 'failed-precondition'
    );
  });

  it('accepts valid investment within subscription validity', () => {
    const now = new Date('2026-06-01T00:00:00.000Z');
    const result = validateInvestmentRules({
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

describe('Saturday Withdrawal Window (Timezone-Aware)', () => {
  const settings = {
    businessTimezone: 'Africa/Lagos', // UTC+1
    saturdayWindowStartHour: 8,
    saturdayWindowStartMinute: 0,
    saturdayWindowEndHour: 18,
    saturdayWindowEndMinute: 0,
    minWithdrawalNgn: 5000,
    minWithdrawalUsd: 10,
  };

  it('returns unconfigured when settings are missing', () => {
    const res = evaluateSaturdayWindow(new Date('2026-11-28T10:00:00.000Z'), null);
    assert.equal(res.isConfigured, false);
    assert.equal(res.isOpen, false);
  });

  it('opens on Saturday within configured business timezone hours', () => {
    // 2026-11-28 is Saturday; 09:30 UTC == 10:30 Africa/Lagos
    const res = evaluateSaturdayWindow(new Date('2026-11-28T09:30:00.000Z'), settings);
    assert.equal(res.isConfigured, true);
    assert.equal(res.isOpen, true);
    assert.equal(res.openTimeLabel, '08:00');
    assert.equal(res.closeTimeLabel, '18:00');
  });

  it('closes on Saturday outside configured hours and on weekdays', () => {
    // 2026-11-28 17:30 UTC == 18:30 Africa/Lagos (closed)
    const afterClose = evaluateSaturdayWindow(new Date('2026-11-28T17:30:00.000Z'), settings);
    assert.equal(afterClose.isOpen, false);

    // 2026-11-27 is Friday
    const friday = evaluateSaturdayWindow(new Date('2026-11-27T10:00:00.000Z'), settings);
    assert.equal(friday.isOpen, false);
  });
});

describe('Live-Only Providers & Security Guards', () => {
  it('rejects Flutterwave test keys and validates v4 HMAC-SHA256 webhook signature', () => {
    assert.equal(isLiveFlutterwaveKey('FLWSECK_TEST-123456-X'), false);
    assert.equal(isLiveFlutterwaveKey('FLWSECK-liveprodkey123-X'), true);

    assert.equal(isLiveFlutterwaveV4Config(null, 'secret'), false);
    assert.equal(isLiveFlutterwaveV4Config('sandbox-id', 'secret'), false);
    assert.equal(isLiveFlutterwaveV4Config('cb9033c3-7cfd-4cad-97e3-47e908750ab2', 'live_secret'), true);

    const secret = 'webhook-secret-hash';
    const rawBody = Buffer.from(JSON.stringify({ type: 'charge.completed', data: { reference: 'XFXDEP-1' } }));
    const validSig = crypto.createHmac('sha256', secret).update(rawBody).digest('base64');

    assert.equal(verifyFlutterwaveWebhookSignature(rawBody, validSig, secret), true);
    assert.equal(
      verifyFlutterwaveWebhookSignature(Buffer.from('{"tampered":true}'), validSig, secret),
      false
    );
    assert.equal(verifyFlutterwaveWebhookSignature(rawBody, validSig, 'wrong-secret'), false);
    assert.equal(verifyFlutterwaveWebhookSignature(rawBody, undefined, secret), false);
  });

  it('throws failed-precondition when Resend secrets are missing', async () => {
    delete process.env.RESEND_API_KEY;
    delete process.env.RESEND_FROM_EMAIL;
    await assert.rejects(
      () =>
        sendResendEmail({
          to: 'user@example.com',
          subject: 'Test',
          html: '<p>Hello</p>',
        }),
      (err: unknown) =>
        err instanceof HttpsError &&
        err.code === 'failed-precondition' &&
        err.message === 'Email service is not configured yet.'
    );
  });

  it('throws failed-precondition when Termii secrets are missing', async () => {
    delete process.env.TERMII_API_KEY;
    delete process.env.TERMII_SENDER_ID;
    await assert.rejects(
      () =>
        sendTermiiSms({
          to: '+2348000000000',
          message: 'Code 123456',
        }),
      (err: unknown) =>
        err instanceof HttpsError &&
        err.code === 'failed-precondition' &&
        err.message === 'SMS OTP service is not configured yet.'
    );
  });

  it('hashes and verifies PINs and TOTP codes accurately', () => {
    const hash = hashSecret('4829');
    assert.equal(verifyHashedSecret('4829', hash), true);
    assert.equal(verifyHashedSecret('0000', hash), false);

    const secret = generateBase32Secret(20);
    const nowMs = 1_700_000_000_000;
    const counter = Math.floor(nowMs / 1000 / 30);
    const code = computeTotpCode(secret, counter);
    assert.equal(verifyTotpCode(secret, code, 1, nowMs), true);
    assert.equal(verifyTotpCode(secret, '000000', 0, nowMs), false);
  });

  it('calculates investor performance impact accurately', () => {
    assert.equal(calculateInvestorImpact(100000, 1.25), 1250);
    assert.equal(calculateInvestorImpact(100000, -0.75), -750);
  });
});
