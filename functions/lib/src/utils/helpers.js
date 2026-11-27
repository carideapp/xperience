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
exports.normalizeCurrency = normalizeCurrency;
exports.requireAuth = requireAuth;
exports.requireAdminRole = requireAdminRole;
exports.addMonthsExact = addMonthsExact;
exports.evaluateSaturdayWindow = evaluateSaturdayWindow;
exports.hashSecret = hashSecret;
exports.verifyHashedSecret = verifyHashedSecret;
exports.generateBase32Secret = generateBase32Secret;
exports.computeTotpCode = computeTotpCode;
exports.verifyTotpCode = verifyTotpCode;
exports.generateReference = generateReference;
exports.roundMoney = roundMoney;
exports.writeAuditLog = writeAuditLog;
exports.writeNotification = writeNotification;
exports.writeActivityFeed = writeActivityFeed;
const crypto = __importStar(require("crypto"));
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
function normalizeCurrency(value) {
    if (typeof value !== 'string') {
        throw new https_1.HttpsError('invalid-argument', 'Currency must be NGN or USD.');
    }
    const upper = value.trim().toUpperCase();
    if (upper !== 'NGN' && upper !== 'USD') {
        throw new https_1.HttpsError('invalid-argument', 'Unsupported currency. Only NGN and USD are supported.');
    }
    return upper;
}
function requireAuth(request) {
    if (!request.auth || !request.auth.uid) {
        throw new https_1.HttpsError('unauthenticated', 'Authentication is required.');
    }
    return request.auth.uid;
}
function requireAdminRole(request, allowedRoles) {
    const uid = requireAuth(request);
    const role = request.auth?.token?.adminRole;
    if (typeof role !== 'string' || !allowedRoles.includes(role)) {
        throw new https_1.HttpsError('permission-denied', 'You do not have permission to perform this action.');
    }
    return { uid, role };
}
/**
 * Exact calendar month addition.
 * Clamps to the last day of the target month if the starting day exceeds it
 * (e.g., Jan 31 + 1 month => Feb 28 or Feb 29).
 */
function addMonthsExact(date, months) {
    if (!Number.isInteger(months) || months <= 0) {
        throw new https_1.HttpsError('invalid-argument', 'Duration months must be a positive integer.');
    }
    const year = date.getUTCFullYear();
    const month = date.getUTCMonth();
    const day = date.getUTCDate();
    const hours = date.getUTCHours();
    const minutes = date.getUTCMinutes();
    const seconds = date.getUTCSeconds();
    const ms = date.getUTCMilliseconds();
    const targetMonthTotal = month + months;
    const targetYear = year + Math.floor(targetMonthTotal / 12);
    const targetMonth = ((targetMonthTotal % 12) + 12) % 12;
    const lastDayOfTargetMonth = new Date(Date.UTC(targetYear, targetMonth + 1, 0)).getUTCDate();
    const clampedDay = Math.min(day, lastDayOfTargetMonth);
    return new Date(Date.UTC(targetYear, targetMonth, clampedDay, hours, minutes, seconds, ms));
}
function formatHm(hour, minute) {
    return `${String(hour).padStart(2, '0')}:${String(minute).padStart(2, '0')}`;
}
function evaluateSaturdayWindow(now, settings) {
    const tz = settings?.businessTimezone?.trim();
    const startH = settings?.saturdayWindowStartHour;
    const startM = settings?.saturdayWindowStartMinute;
    const endH = settings?.saturdayWindowEndHour;
    const endM = settings?.saturdayWindowEndMinute;
    const isConfigured = Boolean(tz) &&
        typeof startH === 'number' &&
        typeof startM === 'number' &&
        typeof endH === 'number' &&
        typeof endM === 'number' &&
        startH * 60 + startM < endH * 60 + endM;
    if (!isConfigured || !tz) {
        return {
            isConfigured: false,
            isOpen: false,
            businessTimezone: tz || 'Africa/Lagos',
            openTimeLabel: null,
            closeTimeLabel: null,
            nextWindowOpensAt: null,
            minWithdrawalNgn: settings?.minWithdrawalNgn ?? null,
            minWithdrawalUsd: settings?.minWithdrawalUsd ?? null,
        };
    }
    const formatter = new Intl.DateTimeFormat('en-US', {
        timeZone: tz,
        weekday: 'long',
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit',
        hour12: false,
    });
    const parts = formatter.formatToParts(now);
    const partMap = Object.fromEntries(parts.map((p) => [p.type, p.value]));
    const weekday = partMap.weekday ?? '';
    const hour = Number(partMap.hour === '24' ? '0' : partMap.hour ?? '0');
    const minute = Number(partMap.minute ?? '0');
    const currentMinutes = hour * 60 + minute;
    const startMinutes = startH * 60 + startM;
    const endMinutes = endH * 60 + endM;
    const isSaturday = weekday.toLowerCase() === 'saturday';
    const isOpen = isSaturday && currentMinutes >= startMinutes && currentMinutes < endMinutes;
    // Approximate next Saturday opening in UTC for UI countdown display.
    const weekdayIndexMap = {
        sunday: 0,
        monday: 1,
        tuesday: 2,
        wednesday: 3,
        thursday: 4,
        friday: 5,
        saturday: 6,
    };
    const currentDayIdx = weekdayIndexMap[weekday.toLowerCase()] ?? 0;
    let daysUntilSaturday = (6 - currentDayIdx + 7) % 7;
    if (daysUntilSaturday === 0 && currentMinutes >= startMinutes) {
        daysUntilSaturday = 7;
    }
    const nextDate = new Date(now.getTime() + daysUntilSaturday * 24 * 60 * 60 * 1000);
    nextDate.setUTCHours(startH, startM, 0, 0);
    return {
        isConfigured: true,
        isOpen,
        businessTimezone: tz,
        openTimeLabel: formatHm(startH, startM),
        closeTimeLabel: formatHm(endH, endM),
        nextWindowOpensAt: nextDate.toISOString(),
        minWithdrawalNgn: settings?.minWithdrawalNgn ?? null,
        minWithdrawalUsd: settings?.minWithdrawalUsd ?? null,
    };
}
function hashSecret(value, existingSalt) {
    const salt = existingSalt ?? crypto.randomBytes(16).toString('hex');
    const derived = crypto.scryptSync(value, salt, 64).toString('hex');
    return `${salt}:${derived}`;
}
function verifyHashedSecret(value, stored) {
    const parts = stored.split(':');
    if (parts.length !== 2)
        return false;
    const [salt, expectedHex] = parts;
    if (!salt || !expectedHex)
        return false;
    const derived = crypto.scryptSync(value, salt, 64);
    const expected = Buffer.from(expectedHex, 'hex');
    if (derived.length !== expected.length)
        return false;
    return crypto.timingSafeEqual(derived, expected);
}
const BASE32_ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
function generateBase32Secret(byteLength = 20) {
    const bytes = crypto.randomBytes(byteLength);
    let bits = 0;
    let value = 0;
    let output = '';
    for (const byte of bytes) {
        value = (value << 8) | byte;
        bits += 8;
        while (bits >= 5) {
            output += BASE32_ALPHABET[(value >>> (bits - 5)) & 31];
            bits -= 5;
        }
    }
    if (bits > 0) {
        output += BASE32_ALPHABET[(value << (5 - bits)) & 31];
    }
    return output;
}
function decodeBase32(base32) {
    const clean = base32.toUpperCase().replace(/=+$/, '').replace(/\s+/g, '');
    let bits = 0;
    let value = 0;
    const bytes = [];
    for (const char of clean) {
        const idx = BASE32_ALPHABET.indexOf(char);
        if (idx === -1)
            continue;
        value = (value << 5) | idx;
        bits += 5;
        if (bits >= 8) {
            bytes.push((value >>> (bits - 8)) & 0xff);
            bits -= 8;
        }
    }
    return Buffer.from(bytes);
}
function computeTotpCode(secretBase32, counter) {
    const key = decodeBase32(secretBase32);
    const msg = Buffer.alloc(8);
    msg.writeBigUInt64BE(BigInt(counter), 0);
    const hmac = crypto.createHmac('sha1', key).update(msg).digest();
    const offset = hmac[hmac.length - 1] & 0x0f;
    const code = ((hmac[offset] & 0x7f) << 24) |
        ((hmac[offset + 1] & 0xff) << 16) |
        ((hmac[offset + 2] & 0xff) << 8) |
        (hmac[offset + 3] & 0xff);
    return String(code % 1_000_000).padStart(6, '0');
}
function verifyTotpCode(secretBase32, code, windowSteps = 1, nowMs = Date.now()) {
    const cleanCode = code.trim();
    if (!/^\d{6}$/.test(cleanCode))
        return false;
    const counter = Math.floor(nowMs / 1000 / 30);
    for (let delta = -windowSteps; delta <= windowSteps; delta++) {
        const expected = computeTotpCode(secretBase32, counter + delta);
        if (crypto.timingSafeEqual(Buffer.from(cleanCode), Buffer.from(expected))) {
            return true;
        }
    }
    return false;
}
function generateReference(prefix) {
    const ts = Date.now().toString(36).toUpperCase();
    const rand = crypto.randomBytes(4).toString('hex').toUpperCase();
    return `${prefix}-${ts}-${rand}`;
}
function roundMoney(amount) {
    return Math.round((amount + Number.EPSILON) * 100) / 100;
}
async function writeAuditLog(params) {
    await firebase_1.db.collection('audit_logs').add({
        ...params,
        createdAt: firebase_1.FieldValue.serverTimestamp(),
    });
}
async function writeNotification(params) {
    await firebase_1.db.collection('notifications').add({
        userId: params.userId,
        title: params.title,
        body: params.body,
        category: params.category,
        isRead: false,
        createdAt: firebase_1.Timestamp.now(),
        relatedRoute: params.relatedRoute ?? null,
        relatedId: params.relatedId ?? null,
    });
}
async function writeActivityFeed(params) {
    await firebase_1.db.collection('activity_feed').add({
        userId: params.userId,
        title: params.title,
        subtitle: params.subtitle,
        category: params.category,
        createdAt: firebase_1.Timestamp.now(),
        amountLabel: params.amountLabel ?? null,
        relatedId: params.relatedId ?? null,
    });
}
//# sourceMappingURL=helpers.js.map