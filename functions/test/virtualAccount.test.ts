import * as assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { HttpsError } from 'firebase-functions/v2/https';

import {
  assertSufficientWalletBalanceForSubscription,
  isPendingFlwChargeStatus,
  parseNigerianPhone,
  validateBvn,
} from '../src/payments/flutterwave';

describe('Virtual Account Helpers', () => {
  describe('validateBvn', () => {
    it('accepts a valid 11-digit BVN and trims surrounding whitespace', () => {
      assert.equal(validateBvn('22345678901'), '22345678901');
      assert.equal(validateBvn('  22345678901  '), '22345678901');
    });

    it('rejects non-string, empty, short, long, and non-numeric BVNs', () => {
      const invalidInputs: unknown[] = [
        undefined,
        null,
        12345678901,
        '',
        '   ',
        '1234567890', // 10 digits
        '123456789012', // 12 digits
        '2234567890a',
        '22345-67890',
        '2234 5678 901',
      ];

      for (const raw of invalidInputs) {
        assert.throws(
          () => validateBvn(raw),
          (err: unknown) =>
            err instanceof HttpsError &&
            err.code === 'invalid-argument' &&
            err.message === 'Please enter a valid 11-digit BVN.'
        );
      }
    });
  });

  describe('parseNigerianPhone', () => {
    it('parses +234, 234, leading-0, and 10-digit Nigerian numbers', () => {
      assert.deepEqual(parseNigerianPhone('+2348012345678'), {
        country_code: '234',
        number: '8012345678',
      });
      assert.deepEqual(parseNigerianPhone('2348012345678'), {
        country_code: '234',
        number: '8012345678',
      });
      assert.deepEqual(parseNigerianPhone('08012345678'), {
        country_code: '234',
        number: '8012345678',
      });
      assert.deepEqual(parseNigerianPhone('8012345678'), {
        country_code: '234',
        number: '8012345678',
      });
    });

    it('strips spaces, hyphens, parentheses, and dots before parsing', () => {
      assert.deepEqual(parseNigerianPhone('+234 (801) 234-5678'), {
        country_code: '234',
        number: '8012345678',
      });
      assert.deepEqual(parseNigerianPhone('0801-234-5678'), {
        country_code: '234',
        number: '8012345678',
      });
      assert.deepEqual(parseNigerianPhone('0801.234.5678'), {
        country_code: '234',
        number: '8012345678',
      });
    });

    it('returns undefined for empty, nullish, non-Nigerian, or malformed phone numbers', () => {
      assert.equal(parseNigerianPhone(undefined), undefined);
      assert.equal(parseNigerianPhone(null), undefined);
      assert.equal(parseNigerianPhone(''), undefined);
      assert.equal(parseNigerianPhone('   '), undefined);
      assert.equal(parseNigerianPhone('+14155552671'), undefined);
      assert.equal(parseNigerianPhone('0801234567'), undefined); // too short
      assert.equal(parseNigerianPhone('080123456789'), undefined); // too long
      assert.equal(parseNigerianPhone('abc12345678'), undefined);
    });
  });

  describe('isPendingFlwChargeStatus', () => {
    it('returns true for in-flight Flutterwave charge statuses', () => {
      assert.equal(isPendingFlwChargeStatus('pending'), true);
      assert.equal(isPendingFlwChargeStatus('PENDING'), true);
      assert.equal(isPendingFlwChargeStatus('processing'), true);
      assert.equal(isPendingFlwChargeStatus('created'), true);
      assert.equal(isPendingFlwChargeStatus('initiated'), true);
    });

    it('returns false for terminal or unknown statuses', () => {
      assert.equal(isPendingFlwChargeStatus('succeeded'), false);
      assert.equal(isPendingFlwChargeStatus('successful'), false);
      assert.equal(isPendingFlwChargeStatus('failed'), false);
      assert.equal(isPendingFlwChargeStatus('cancelled'), false);
      assert.equal(isPendingFlwChargeStatus(''), false);
      assert.equal(isPendingFlwChargeStatus(undefined), false);
    });
  });

  describe('assertSufficientWalletBalanceForSubscription', () => {
    it('passes when available balance equals or exceeds required amount', () => {
      assert.doesNotThrow(() =>
        assertSufficientWalletBalanceForSubscription({
          currency: 'NGN',
          availableBalance: 25000,
          requiredAmount: 25000,
        })
      );
      assert.doesNotThrow(() =>
        assertSufficientWalletBalanceForSubscription({
          currency: 'USD',
          availableBalance: 150.5,
          requiredAmount: 99.99,
        })
      );
    });

    it('throws failed-precondition with INSUFFICIENT_WALLET_BALANCE details when balance is short', () => {
      assert.throws(
        () =>
          assertSufficientWalletBalanceForSubscription({
            currency: 'NGN',
            availableBalance: 10000,
            requiredAmount: 25000,
          }),
        (err: unknown) => {
          if (!(err instanceof HttpsError)) return false;
          const details = err.details as Record<string, unknown> | undefined;
          return (
            err.code === 'failed-precondition' &&
            err.message ===
              'Insufficient NGN wallet balance. Please fund your wallet to subscribe.' &&
            details?.code === 'INSUFFICIENT_WALLET_BALANCE' &&
            details?.currency === 'NGN' &&
            details?.requiredAmount === 25000 &&
            details?.availableBalance === 10000
          );
        }
      );
    });
  });
});
