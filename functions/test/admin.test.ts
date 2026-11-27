import * as assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { HttpsError } from 'firebase-functions/v2/https';

import { assertAdminPermission } from '../src/admin/rbac';
import {
  computeWithdrawalRejectionRefund,
  resolveWithdrawalTransition,
} from '../src/admin/finance';
import { calculateCommissionAmount } from '../src/admin/commissions';
import { buildNonSecretProviderStatus } from '../src/admin/settings';

describe('Admin RBAC Permission Enforcement', () => {
  it('denies unauthenticated or non-admin role claims', () => {
    assert.throws(
      () => assertAdminPermission(undefined, 'view_overview'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('investor', 'view_overview'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
  });

  it('allows super_admin all permissions and enforces scoped permissions for other roles', () => {
    assert.equal(assertAdminPermission('super_admin', 'manage_admins'), 'super_admin');
    assert.equal(assertAdminPermission('finance_admin', 'manage_withdrawals'), 'finance_admin');
    assert.equal(assertAdminPermission('developer', 'view_commissions'), 'developer');

    assert.throws(
      () => assertAdminPermission('finance_admin', 'manage_admins'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('developer', 'manage_commissions'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('support_admin', 'review_kyc'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('compliance_officer', 'manage_packages'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
  });
});

describe('Withdrawal State Machine & Rejection Refund Math', () => {
  it('allows valid state transitions and rejects invalid transitions', () => {
    assert.equal(resolveWithdrawalTransition('requested', 'under_review'), 'under_review');
    assert.equal(resolveWithdrawalTransition('under_review', 'approve'), 'approved');
    assert.equal(resolveWithdrawalTransition('approved', 'processing'), 'processing');
    assert.equal(resolveWithdrawalTransition('processing', 'paid'), 'paid');
    assert.equal(resolveWithdrawalTransition('approved', 'reject'), 'rejected');

    assert.throws(
      () => resolveWithdrawalTransition('paid', 'reject'),
      (err: unknown) => err instanceof HttpsError && err.code === 'failed-precondition'
    );
    assert.throws(
      () => resolveWithdrawalTransition('rejected', 'approve'),
      (err: unknown) => err instanceof HttpsError && err.code === 'failed-precondition'
    );
    assert.throws(
      () => resolveWithdrawalTransition('requested', 'paid'),
      (err: unknown) => err instanceof HttpsError && err.code === 'failed-precondition'
    );
  });

  it('refunds rejected profit withdrawals from pendingWithdrawals back to eligibleProfit', () => {
    const refund = computeWithdrawalRejectionRefund({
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

  it('refunds rejected capital withdrawals back to allocatedCapital and eligibleCapitalRemaining', () => {
    const fullRefund = computeWithdrawalRejectionRefund({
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

    const partialRefund = computeWithdrawalRejectionRefund({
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

describe('Commission Calculation & Non-Secret Provider Status', () => {
  it('computes commission amounts accurately without mutating historical rates', () => {
    assert.equal(calculateCommissionAmount(25000, 10), 2500);
    assert.equal(calculateCommissionAmount(199.99, 7.5), 15);
  });

  it('returns only boolean flags and non-secret sender metadata for providers', () => {
    const status = buildNonSecretProviderStatus({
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
    const testFlw = buildNonSecretProviderStatus({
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
