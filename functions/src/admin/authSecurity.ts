import * as crypto from 'crypto';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, Timestamp } from '../config/firebase';
import { writeAuditLog } from '../utils/helpers';

export const ADMIN_LOGIN_WINDOW_MS = 15 * 60 * 1000;
export const ADMIN_LOGIN_MAX_ATTEMPTS = 5;

export interface AdminLoginAttemptState {
  failedCount: number;
  windowStartMs: number;
  lockedUntilMs: number | null;
}

export interface AdminLoginRateLimitResult {
  allowed: boolean;
  remainingAttempts: number;
  retryAfterSeconds: number;
}

export function normalizeAdminEmail(raw: unknown): string {
  const email = typeof raw === 'string' ? raw.trim().toLowerCase() : '';
  if (!email || !email.includes('@') || email.length > 254) {
    throw new HttpsError('invalid-argument', 'A valid email address is required.');
  }
  return email;
}

export function hashAdminLoginEmail(normalizedEmail: string): string {
  return crypto.createHash('sha256').update(normalizedEmail).digest('hex');
}

export function evaluateAdminLoginRateLimit(
  state: AdminLoginAttemptState | null,
  nowMs: number = Date.now()
): AdminLoginRateLimitResult {
  if (!state) {
    return {
      allowed: true,
      remainingAttempts: ADMIN_LOGIN_MAX_ATTEMPTS,
      retryAfterSeconds: 0,
    };
  }

  if (state.lockedUntilMs !== null && state.lockedUntilMs > nowMs) {
    return {
      allowed: false,
      remainingAttempts: 0,
      retryAfterSeconds: Math.max(1, Math.ceil((state.lockedUntilMs - nowMs) / 1000)),
    };
  }

  const windowExpired =
    nowMs - state.windowStartMs >= ADMIN_LOGIN_WINDOW_MS ||
    (state.lockedUntilMs !== null && state.lockedUntilMs <= nowMs);

  if (windowExpired) {
    return {
      allowed: true,
      remainingAttempts: ADMIN_LOGIN_MAX_ATTEMPTS,
      retryAfterSeconds: 0,
    };
  }

  const remaining = Math.max(0, ADMIN_LOGIN_MAX_ATTEMPTS - state.failedCount);
  if (remaining <= 0) {
    const retryMs = Math.max(1000, state.windowStartMs + ADMIN_LOGIN_WINDOW_MS - nowMs);
    return {
      allowed: false,
      remainingAttempts: 0,
      retryAfterSeconds: Math.ceil(retryMs / 1000),
    };
  }

  return {
    allowed: true,
    remainingAttempts: remaining,
    retryAfterSeconds: 0,
  };
}

export function computeNextAdminLoginState(
  state: AdminLoginAttemptState | null,
  success: boolean,
  nowMs: number = Date.now()
): {
  clear: boolean;
  nextState: AdminLoginAttemptState | null;
  result: AdminLoginRateLimitResult;
  justLockedOut: boolean;
} {
  if (success) {
    return {
      clear: true,
      nextState: null,
      result: {
        allowed: true,
        remainingAttempts: ADMIN_LOGIN_MAX_ATTEMPTS,
        retryAfterSeconds: 0,
      },
      justLockedOut: false,
    };
  }

  if (state && state.lockedUntilMs !== null && state.lockedUntilMs > nowMs) {
    return {
      clear: false,
      nextState: state,
      result: {
        allowed: false,
        remainingAttempts: 0,
        retryAfterSeconds: Math.max(1, Math.ceil((state.lockedUntilMs - nowMs) / 1000)),
      },
      justLockedOut: false,
    };
  }

  const windowExpired =
    !state ||
    nowMs - state.windowStartMs >= ADMIN_LOGIN_WINDOW_MS ||
    (state.lockedUntilMs !== null && state.lockedUntilMs <= nowMs);

  const failedCount = windowExpired ? 1 : state.failedCount + 1;
  const windowStartMs = windowExpired ? nowMs : state.windowStartMs;

  if (failedCount >= ADMIN_LOGIN_MAX_ATTEMPTS) {
    const lockedUntilMs = nowMs + ADMIN_LOGIN_WINDOW_MS;
    return {
      clear: false,
      nextState: {
        failedCount,
        windowStartMs,
        lockedUntilMs,
      },
      result: {
        allowed: false,
        remainingAttempts: 0,
        retryAfterSeconds: Math.ceil(ADMIN_LOGIN_WINDOW_MS / 1000),
      },
      justLockedOut: true,
    };
  }

  return {
    clear: false,
    nextState: {
      failedCount,
      windowStartMs,
      lockedUntilMs: null,
    },
    result: {
      allowed: true,
      remainingAttempts: ADMIN_LOGIN_MAX_ATTEMPTS - failedCount,
      retryAfterSeconds: 0,
    },
    justLockedOut: false,
  };
}

function parseAttemptDoc(
  data: FirebaseFirestore.DocumentData | undefined
): AdminLoginAttemptState | null {
  if (!data) return null;
  const failedCount = Number(data.failedCount ?? 0);
  const windowStartMs =
    typeof data.windowStartAt?.toMillis === 'function'
      ? data.windowStartAt.toMillis()
      : Number(data.windowStartMs ?? 0);
  const lockedUntilMs =
    typeof data.lockedUntil?.toMillis === 'function'
      ? data.lockedUntil.toMillis()
      : typeof data.lockedUntilMs === 'number'
      ? data.lockedUntilMs
      : null;

  if (!Number.isFinite(failedCount) || !Number.isFinite(windowStartMs)) {
    return null;
  }

  return { failedCount, windowStartMs, lockedUntilMs };
}

export const checkAdminLoginRateLimit = onCall(async (request) => {
  const data = (request.data ?? {}) as { email?: unknown };
  const email = normalizeAdminEmail(data.email);
  const hash = hashAdminLoginEmail(email);

  const snap = await db.collection('admin_login_attempts').doc(hash).get();
  const state = snap.exists ? parseAttemptDoc(snap.data()) : null;
  return evaluateAdminLoginRateLimit(state, Date.now());
});

export const recordAdminLoginAttempt = onCall(async (request) => {
  const data = (request.data ?? {}) as { email?: unknown; success?: unknown };
  const email = normalizeAdminEmail(data.email);
  if (typeof data.success !== 'boolean') {
    throw new HttpsError('invalid-argument', 'success must be a boolean.');
  }

  const hash = hashAdminLoginEmail(email);
  const attemptRef = db.collection('admin_login_attempts').doc(hash);
  const nowMs = Date.now();
  const nowTs = Timestamp.fromMillis(nowMs);

  const outcome = await db.runTransaction(async (trx) => {
    const snap = await trx.get(attemptRef);
    const current = snap.exists ? parseAttemptDoc(snap.data()) : null;
    const computed = computeNextAdminLoginState(current, data.success as boolean, nowMs);

    if (computed.clear) {
      if (snap.exists) {
        trx.delete(attemptRef);
      }
    } else if (computed.nextState) {
      trx.set(attemptRef, {
        emailHash: hash,
        failedCount: computed.nextState.failedCount,
        windowStartMs: computed.nextState.windowStartMs,
        windowStartAt: Timestamp.fromMillis(computed.nextState.windowStartMs),
        lockedUntilMs: computed.nextState.lockedUntilMs,
        lockedUntil:
          computed.nextState.lockedUntilMs !== null
            ? Timestamp.fromMillis(computed.nextState.lockedUntilMs)
            : null,
        updatedAt: nowTs,
      });
    }

    return computed;
  });

  if (outcome.justLockedOut) {
    await writeAuditLog({
      actorId: 'anonymous',
      actorRole: 'system',
      action: 'admin_login_locked_out',
      targetCollection: 'admin_login_attempts',
      targetId: hash,
      metadata: {
        emailHash: hash,
        maxAttempts: ADMIN_LOGIN_MAX_ATTEMPTS,
        lockWindowMinutes: ADMIN_LOGIN_WINDOW_MS / 60_000,
      },
    });
  }

  return outcome.result;
});
