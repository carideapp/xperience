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
exports.recordAdminLoginAttempt = exports.checkAdminLoginRateLimit = exports.ADMIN_LOGIN_MAX_ATTEMPTS = exports.ADMIN_LOGIN_WINDOW_MS = void 0;
exports.normalizeAdminEmail = normalizeAdminEmail;
exports.hashAdminLoginEmail = hashAdminLoginEmail;
exports.evaluateAdminLoginRateLimit = evaluateAdminLoginRateLimit;
exports.computeNextAdminLoginState = computeNextAdminLoginState;
const crypto = __importStar(require("crypto"));
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
exports.ADMIN_LOGIN_WINDOW_MS = 15 * 60 * 1000;
exports.ADMIN_LOGIN_MAX_ATTEMPTS = 5;
function normalizeAdminEmail(raw) {
    const email = typeof raw === 'string' ? raw.trim().toLowerCase() : '';
    if (!email || !email.includes('@') || email.length > 254) {
        throw new https_1.HttpsError('invalid-argument', 'A valid email address is required.');
    }
    return email;
}
function hashAdminLoginEmail(normalizedEmail) {
    return crypto.createHash('sha256').update(normalizedEmail).digest('hex');
}
function evaluateAdminLoginRateLimit(state, nowMs = Date.now()) {
    if (!state) {
        return {
            allowed: true,
            remainingAttempts: exports.ADMIN_LOGIN_MAX_ATTEMPTS,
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
    const windowExpired = nowMs - state.windowStartMs >= exports.ADMIN_LOGIN_WINDOW_MS ||
        (state.lockedUntilMs !== null && state.lockedUntilMs <= nowMs);
    if (windowExpired) {
        return {
            allowed: true,
            remainingAttempts: exports.ADMIN_LOGIN_MAX_ATTEMPTS,
            retryAfterSeconds: 0,
        };
    }
    const remaining = Math.max(0, exports.ADMIN_LOGIN_MAX_ATTEMPTS - state.failedCount);
    if (remaining <= 0) {
        const retryMs = Math.max(1000, state.windowStartMs + exports.ADMIN_LOGIN_WINDOW_MS - nowMs);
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
function computeNextAdminLoginState(state, success, nowMs = Date.now()) {
    if (success) {
        return {
            clear: true,
            nextState: null,
            result: {
                allowed: true,
                remainingAttempts: exports.ADMIN_LOGIN_MAX_ATTEMPTS,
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
    const windowExpired = !state ||
        nowMs - state.windowStartMs >= exports.ADMIN_LOGIN_WINDOW_MS ||
        (state.lockedUntilMs !== null && state.lockedUntilMs <= nowMs);
    const failedCount = windowExpired ? 1 : state.failedCount + 1;
    const windowStartMs = windowExpired ? nowMs : state.windowStartMs;
    if (failedCount >= exports.ADMIN_LOGIN_MAX_ATTEMPTS) {
        const lockedUntilMs = nowMs + exports.ADMIN_LOGIN_WINDOW_MS;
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
                retryAfterSeconds: Math.ceil(exports.ADMIN_LOGIN_WINDOW_MS / 1000),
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
            remainingAttempts: exports.ADMIN_LOGIN_MAX_ATTEMPTS - failedCount,
            retryAfterSeconds: 0,
        },
        justLockedOut: false,
    };
}
function parseAttemptDoc(data) {
    if (!data)
        return null;
    const failedCount = Number(data.failedCount ?? 0);
    const windowStartMs = typeof data.windowStartAt?.toMillis === 'function'
        ? data.windowStartAt.toMillis()
        : Number(data.windowStartMs ?? 0);
    const lockedUntilMs = typeof data.lockedUntil?.toMillis === 'function'
        ? data.lockedUntil.toMillis()
        : typeof data.lockedUntilMs === 'number'
            ? data.lockedUntilMs
            : null;
    if (!Number.isFinite(failedCount) || !Number.isFinite(windowStartMs)) {
        return null;
    }
    return { failedCount, windowStartMs, lockedUntilMs };
}
exports.checkAdminLoginRateLimit = (0, https_1.onCall)(async (request) => {
    const data = (request.data ?? {});
    const email = normalizeAdminEmail(data.email);
    const hash = hashAdminLoginEmail(email);
    const snap = await firebase_1.db.collection('admin_login_attempts').doc(hash).get();
    const state = snap.exists ? parseAttemptDoc(snap.data()) : null;
    return evaluateAdminLoginRateLimit(state, Date.now());
});
exports.recordAdminLoginAttempt = (0, https_1.onCall)(async (request) => {
    const data = (request.data ?? {});
    const email = normalizeAdminEmail(data.email);
    if (typeof data.success !== 'boolean') {
        throw new https_1.HttpsError('invalid-argument', 'success must be a boolean.');
    }
    const hash = hashAdminLoginEmail(email);
    const attemptRef = firebase_1.db.collection('admin_login_attempts').doc(hash);
    const nowMs = Date.now();
    const nowTs = firebase_1.Timestamp.fromMillis(nowMs);
    const outcome = await firebase_1.db.runTransaction(async (trx) => {
        const snap = await trx.get(attemptRef);
        const current = snap.exists ? parseAttemptDoc(snap.data()) : null;
        const computed = computeNextAdminLoginState(current, data.success, nowMs);
        if (computed.clear) {
            if (snap.exists) {
                trx.delete(attemptRef);
            }
        }
        else if (computed.nextState) {
            trx.set(attemptRef, {
                emailHash: hash,
                failedCount: computed.nextState.failedCount,
                windowStartMs: computed.nextState.windowStartMs,
                windowStartAt: firebase_1.Timestamp.fromMillis(computed.nextState.windowStartMs),
                lockedUntilMs: computed.nextState.lockedUntilMs,
                lockedUntil: computed.nextState.lockedUntilMs !== null
                    ? firebase_1.Timestamp.fromMillis(computed.nextState.lockedUntilMs)
                    : null,
                updatedAt: nowTs,
            });
        }
        return computed;
    });
    if (outcome.justLockedOut) {
        await (0, helpers_1.writeAuditLog)({
            actorId: 'anonymous',
            actorRole: 'system',
            action: 'admin_login_locked_out',
            targetCollection: 'admin_login_attempts',
            targetId: hash,
            metadata: {
                emailHash: hash,
                maxAttempts: exports.ADMIN_LOGIN_MAX_ATTEMPTS,
                lockWindowMinutes: exports.ADMIN_LOGIN_WINDOW_MS / 60_000,
            },
        });
    }
    return outcome.result;
});
//# sourceMappingURL=authSecurity.js.map