import * as assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { HttpsError } from 'firebase-functions/v2/https';

import {
  ADMIN_LOGIN_MAX_ATTEMPTS,
  ADMIN_LOGIN_WINDOW_MS,
  computeNextAdminLoginState,
  evaluateAdminLoginRateLimit,
  hashAdminLoginEmail,
  normalizeAdminEmail,
} from '../src/admin/authSecurity';
import { assertAdminPermission, hasAdminPermission } from '../src/admin/rbac';
import {
  buildMessagePreview,
  validateSupportMessage,
  validateSupportStatus,
  validateSupportSubject,
} from '../src/functions/support';
import { validateMaintenanceAndSupportSettings } from '../src/admin/settings';
import { buildDailyCashflowSeries } from '../src/admin/overview';

describe('Admin Login Rate Limiting Logic', () => {
  it('normalizes and deterministically hashes admin emails', () => {
    const email = normalizeAdminEmail('  Admin@XperienceFx.com ');
    assert.equal(email, 'admin@xperiencefx.com');
    const h1 = hashAdminLoginEmail(email);
    const h2 = hashAdminLoginEmail('admin@xperiencefx.com');
    assert.equal(h1, h2);
    assert.equal(h1.length, 64);

    assert.throws(
      () => normalizeAdminEmail('not-an-email'),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );
  });

  it('allows fewer than 5 failed attempts and locks on the 5th failure', () => {
    const t0 = 1_700_000_000_000;
    let state = null;

    const initial = evaluateAdminLoginRateLimit(state, t0);
    assert.deepEqual(initial, {
      allowed: true,
      remainingAttempts: ADMIN_LOGIN_MAX_ATTEMPTS,
      retryAfterSeconds: 0,
    });

    for (let attempt = 1; attempt <= 4; attempt++) {
      const step = computeNextAdminLoginState(state, false, t0 + attempt * 1000);
      assert.equal(step.clear, false);
      assert.equal(step.justLockedOut, false);
      assert.equal(step.result.allowed, true);
      assert.equal(step.result.remainingAttempts, ADMIN_LOGIN_MAX_ATTEMPTS - attempt);
      assert.equal(step.result.retryAfterSeconds, 0);
      state = step.nextState;
    }

    // 5th failure triggers 15-minute lockout
    const lockStep = computeNextAdminLoginState(state, false, t0 + 5000);
    assert.equal(lockStep.justLockedOut, true);
    assert.equal(lockStep.result.allowed, false);
    assert.equal(lockStep.result.remainingAttempts, 0);
    assert.equal(lockStep.result.retryAfterSeconds, 900);
    state = lockStep.nextState;

    // Subsequent check during lockout stays blocked
    const midLock = evaluateAdminLoginRateLimit(state, t0 + 5000 + 60_000);
    assert.equal(midLock.allowed, false);
    assert.equal(midLock.remainingAttempts, 0);
    assert.equal(midLock.retryAfterSeconds, 840);
  });

  it('resets after the 15-minute window expires', () => {
    const t0 = 1_700_000_000_000;
    let state = null;
    for (let i = 0; i < 5; i++) {
      state = computeNextAdminLoginState(state, false, t0 + i * 1000).nextState;
    }

    const afterWindow = t0 + 4000 + ADMIN_LOGIN_WINDOW_MS + 1000;
    const check = evaluateAdminLoginRateLimit(state, afterWindow);
    assert.deepEqual(check, {
      allowed: true,
      remainingAttempts: ADMIN_LOGIN_MAX_ATTEMPTS,
      retryAfterSeconds: 0,
    });

    const nextFail = computeNextAdminLoginState(state, false, afterWindow);
    assert.equal(nextFail.result.allowed, true);
    assert.equal(nextFail.result.remainingAttempts, ADMIN_LOGIN_MAX_ATTEMPTS - 1);
    assert.equal(nextFail.nextState?.failedCount, 1);
  });

  it('clears failed attempts on successful login', () => {
    const t0 = 1_700_000_000_000;
    const fail1 = computeNextAdminLoginState(null, false, t0).nextState;
    const fail2 = computeNextAdminLoginState(fail1, false, t0 + 1000).nextState;
    const ok = computeNextAdminLoginState(fail2, true, t0 + 2000);
    assert.equal(ok.clear, true);
    assert.equal(ok.nextState, null);
    assert.deepEqual(ok.result, {
      allowed: true,
      remainingAttempts: ADMIN_LOGIN_MAX_ATTEMPTS,
      retryAfterSeconds: 0,
    });
  });
});

describe('Support Validation & RBAC Permissions', () => {
  it('validates support subjects, messages, statuses, and previews', () => {
    assert.equal(validateSupportSubject('  Deposit pending  '), 'Deposit pending');
    assert.throws(
      () => validateSupportSubject('ab'),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );
    assert.throws(
      () => validateSupportSubject('a'.repeat(151)),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );

    assert.equal(validateSupportMessage('  Need help  ', 1, 2000), 'Need help');
    assert.throws(
      () => validateSupportMessage('   ', 1, 2000),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );
    assert.throws(
      () => validateSupportMessage('hi', 3, 2000),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );

    assert.equal(validateSupportStatus('open'), 'open');
    assert.equal(validateSupportStatus('resolved'), 'resolved');
    assert.throws(
      () => validateSupportStatus('closed'),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );

    assert.equal(buildMessagePreview('Hello   world\nfrom support', 50), 'Hello world from support');
    const longPreview = buildMessagePreview('x'.repeat(200), 20);
    assert.equal(longPreview.length, 20);
    assert.ok(longPreview.endsWith('…'));
  });

  it('enforces view_support and manage_support RBAC permissions', () => {
    assert.equal(assertAdminPermission('super_admin', 'view_support'), 'super_admin');
    assert.equal(assertAdminPermission('super_admin', 'manage_support'), 'super_admin');
    assert.equal(assertAdminPermission('support_admin', 'view_support'), 'support_admin');
    assert.equal(assertAdminPermission('support_admin', 'manage_support'), 'support_admin');
    assert.equal(assertAdminPermission('compliance_officer', 'view_support'), 'compliance_officer');
    assert.equal(hasAdminPermission('compliance_officer', 'manage_support'), false);

    assert.throws(
      () => assertAdminPermission('compliance_officer', 'manage_support'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('finance_admin', 'view_support'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
    assert.throws(
      () => assertAdminPermission('developer', 'view_support'),
      (err: unknown) => err instanceof HttpsError && err.code === 'permission-denied'
    );
  });
});

describe('Platform Maintenance Mode & Support Contact Validation', () => {
  it('accepts valid maintenance mode and support contact settings', () => {
    const res = validateMaintenanceAndSupportSettings({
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

    const defaults = validateMaintenanceAndSupportSettings({});
    assert.deepEqual(defaults, {
      maintenanceMode: false,
      maintenanceMessage: null,
      supportEmail: null,
      supportPhone: null,
    });
  });

  it('rejects invalid maintenanceMode, overlong messages, and bad supportEmail', () => {
    assert.throws(
      () => validateMaintenanceAndSupportSettings({ maintenanceMode: 'yes' }),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );
    assert.throws(
      () => validateMaintenanceAndSupportSettings({ maintenanceMessage: 'a'.repeat(501) }),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );
    assert.throws(
      () => validateMaintenanceAndSupportSettings({ supportEmail: 'invalid-email' }),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );
    assert.throws(
      () => validateMaintenanceAndSupportSettings({ supportPhone: '1'.repeat(41) }),
      (err: unknown) => err instanceof HttpsError && err.code === 'invalid-argument'
    );
  });
});

describe('Overview 14-Day Cashflow Chart Aggregation', () => {
  it('aggregates NGN and USD deposits and withdrawals across 14 UTC days and ignores out-of-window entries', () => {
    const now = new Date('2026-12-02T15:30:00.000Z');
    const series = buildDailyCashflowSeries({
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
