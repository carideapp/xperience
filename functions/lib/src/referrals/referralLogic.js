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
exports.normalizeReferralCode = normalizeReferralCode;
exports.generateReferralCodeCandidate = generateReferralCodeCandidate;
exports.buildZeroReferralBucket = buildZeroReferralBucket;
exports.normalizeReferralBucket = normalizeReferralBucket;
exports.buildInitialReferralWallet = buildInitialReferralWallet;
exports.calculateCommissionAmount = calculateCommissionAmount;
exports.calculateProfitShareRevisionDelta = calculateProfitShareRevisionDelta;
exports.validateReferralAttribution = validateReferralAttribution;
exports.isReferralWithdrawalAllowed = isReferralWithdrawalAllowed;
exports.applyWalletCredit = applyWalletCredit;
exports.applyWalletReservation = applyWalletReservation;
exports.applyWalletPayoutComplete = applyWalletPayoutComplete;
exports.applyWalletRejectionRefund = applyWalletRejectionRefund;
exports.applyWalletReversal = applyWalletReversal;
exports.commitInChunks = commitInChunks;
const crypto = __importStar(require("crypto"));
const helpers_1 = require("../utils/helpers");
const REFERRAL_CODE_REGEX = /^[A-Z0-9]{6,16}$/;
const REFERRAL_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
function normalizeReferralCode(raw) {
    if (typeof raw !== 'string')
        return null;
    const normalized = raw.trim().toUpperCase();
    if (!REFERRAL_CODE_REGEX.test(normalized))
        return null;
    return normalized;
}
function generateReferralCodeCandidate() {
    const bytes = crypto.randomBytes(7);
    let suffix = '';
    for (let i = 0; i < 7; i++) {
        suffix += REFERRAL_CODE_ALPHABET[bytes[i] & 31];
    }
    return `XFX${suffix}`;
}
function buildZeroReferralBucket() {
    return {
        availableNgn: 0,
        availableUsd: 0,
        pendingWithdrawalsNgn: 0,
        pendingWithdrawalsUsd: 0,
        lifetimeEarnedNgn: 0,
        lifetimeEarnedUsd: 0,
        totalWithdrawnNgn: 0,
        totalWithdrawnUsd: 0,
    };
}
function normalizeReferralBucket(raw) {
    const d = (raw && typeof raw === 'object' ? raw : {});
    return {
        availableNgn: (0, helpers_1.roundMoney)(Number(d.availableNgn ?? 0)),
        availableUsd: (0, helpers_1.roundMoney)(Number(d.availableUsd ?? 0)),
        pendingWithdrawalsNgn: (0, helpers_1.roundMoney)(Number(d.pendingWithdrawalsNgn ?? 0)),
        pendingWithdrawalsUsd: (0, helpers_1.roundMoney)(Number(d.pendingWithdrawalsUsd ?? 0)),
        lifetimeEarnedNgn: (0, helpers_1.roundMoney)(Number(d.lifetimeEarnedNgn ?? 0)),
        lifetimeEarnedUsd: (0, helpers_1.roundMoney)(Number(d.lifetimeEarnedUsd ?? 0)),
        totalWithdrawnNgn: (0, helpers_1.roundMoney)(Number(d.totalWithdrawnNgn ?? 0)),
        totalWithdrawnUsd: (0, helpers_1.roundMoney)(Number(d.totalWithdrawnUsd ?? 0)),
    };
}
function buildInitialReferralWallet(userId, now) {
    return {
        userId,
        directReferral: buildZeroReferralBucket(),
        profitShare: buildZeroReferralBucket(),
        updatedAt: now,
    };
}
function calculateCommissionAmount(baseAmount, ratePercent) {
    if (!Number.isFinite(baseAmount) ||
        baseAmount <= 0 ||
        !Number.isFinite(ratePercent) ||
        ratePercent <= 0) {
        return 0;
    }
    return (0, helpers_1.roundMoney)(baseAmount * (ratePercent / 100));
}
function calculateProfitShareRevisionDelta(oldInvestorImpact, newInvestorImpact, ratePercent) {
    const oldCommission = calculateCommissionAmount(Math.max(0, oldInvestorImpact), ratePercent);
    const newCommission = calculateCommissionAmount(Math.max(0, newInvestorImpact), ratePercent);
    const delta = (0, helpers_1.roundMoney)(newCommission - oldCommission);
    return { oldCommission, newCommission, delta };
}
function validateReferralAttribution(params) {
    if (typeof params.existingReferredBy === 'string' &&
        params.existingReferredBy.trim().length > 0) {
        return {
            valid: false,
            reason: 'Referral attribution is immutable and has already been set.',
        };
    }
    if (!params.referrerUid || params.referrerUid.trim().length === 0) {
        return { valid: false, reason: 'Invalid referral code.' };
    }
    if (params.subscriberUid === params.referrerUid) {
        return { valid: false, reason: 'You cannot use your own referral code.' };
    }
    return { valid: true };
}
function isReferralWithdrawalAllowed(walletType, saturdayWindowStatus) {
    if (walletType === 'direct_referral') {
        return { allowed: true };
    }
    if (saturdayWindowStatus.configured && saturdayWindowStatus.isOpen) {
        return { allowed: true };
    }
    return {
        allowed: false,
        reason: saturdayWindowStatus.message,
    };
}
function applyWalletCredit(bucket, currency, amount) {
    const credit = (0, helpers_1.roundMoney)(amount);
    if (!Number.isFinite(credit) || credit <= 0) {
        return { ...bucket };
    }
    if (currency === 'NGN') {
        return {
            ...bucket,
            availableNgn: (0, helpers_1.roundMoney)(bucket.availableNgn + credit),
            lifetimeEarnedNgn: (0, helpers_1.roundMoney)(bucket.lifetimeEarnedNgn + credit),
        };
    }
    return {
        ...bucket,
        availableUsd: (0, helpers_1.roundMoney)(bucket.availableUsd + credit),
        lifetimeEarnedUsd: (0, helpers_1.roundMoney)(bucket.lifetimeEarnedUsd + credit),
    };
}
function applyWalletReservation(bucket, currency, amount) {
    const reqAmount = (0, helpers_1.roundMoney)(amount);
    if (!Number.isFinite(reqAmount) || reqAmount <= 0) {
        return { ok: false, reason: 'Withdrawal amount must be greater than zero.' };
    }
    if (currency === 'NGN') {
        if (bucket.availableNgn + 0.0001 < reqAmount) {
            return { ok: false, reason: 'Insufficient available NGN referral balance.' };
        }
        return {
            ok: true,
            bucket: {
                ...bucket,
                availableNgn: Math.max(0, (0, helpers_1.roundMoney)(bucket.availableNgn - reqAmount)),
                pendingWithdrawalsNgn: (0, helpers_1.roundMoney)(bucket.pendingWithdrawalsNgn + reqAmount),
            },
        };
    }
    if (bucket.availableUsd + 0.0001 < reqAmount) {
        return { ok: false, reason: 'Insufficient available USD referral balance.' };
    }
    return {
        ok: true,
        bucket: {
            ...bucket,
            availableUsd: Math.max(0, (0, helpers_1.roundMoney)(bucket.availableUsd - reqAmount)),
            pendingWithdrawalsUsd: (0, helpers_1.roundMoney)(bucket.pendingWithdrawalsUsd + reqAmount),
        },
    };
}
function applyWalletPayoutComplete(bucket, currency, amount) {
    const paid = (0, helpers_1.roundMoney)(amount);
    if (!Number.isFinite(paid) || paid <= 0) {
        return { ...bucket };
    }
    if (currency === 'NGN') {
        return {
            ...bucket,
            pendingWithdrawalsNgn: Math.max(0, (0, helpers_1.roundMoney)(bucket.pendingWithdrawalsNgn - paid)),
            totalWithdrawnNgn: (0, helpers_1.roundMoney)(bucket.totalWithdrawnNgn + paid),
        };
    }
    return {
        ...bucket,
        pendingWithdrawalsUsd: Math.max(0, (0, helpers_1.roundMoney)(bucket.pendingWithdrawalsUsd - paid)),
        totalWithdrawnUsd: (0, helpers_1.roundMoney)(bucket.totalWithdrawnUsd + paid),
    };
}
function applyWalletRejectionRefund(bucket, currency, amount) {
    const refund = (0, helpers_1.roundMoney)(amount);
    if (!Number.isFinite(refund) || refund <= 0) {
        return { ...bucket };
    }
    if (currency === 'NGN') {
        return {
            ...bucket,
            pendingWithdrawalsNgn: Math.max(0, (0, helpers_1.roundMoney)(bucket.pendingWithdrawalsNgn - refund)),
            availableNgn: (0, helpers_1.roundMoney)(bucket.availableNgn + refund),
        };
    }
    return {
        ...bucket,
        pendingWithdrawalsUsd: Math.max(0, (0, helpers_1.roundMoney)(bucket.pendingWithdrawalsUsd - refund)),
        availableUsd: (0, helpers_1.roundMoney)(bucket.availableUsd + refund),
    };
}
function applyWalletReversal(bucket, currency, amount) {
    const reverseAmt = (0, helpers_1.roundMoney)(amount);
    if (!Number.isFinite(reverseAmt) || reverseAmt <= 0) {
        const currentAvail = currency === 'NGN' ? bucket.availableNgn : bucket.availableUsd;
        return { bucket: { ...bucket }, updatedAvailable: currentAvail, shortfall: 0 };
    }
    if (currency === 'NGN') {
        const currentAvail = bucket.availableNgn;
        const updatedAvailable = Math.max(0, (0, helpers_1.roundMoney)(currentAvail - reverseAmt));
        const shortfall = (0, helpers_1.roundMoney)(Math.max(0, reverseAmt - currentAvail));
        return {
            bucket: {
                ...bucket,
                availableNgn: updatedAvailable,
                lifetimeEarnedNgn: Math.max(0, (0, helpers_1.roundMoney)(bucket.lifetimeEarnedNgn - reverseAmt)),
            },
            updatedAvailable,
            shortfall,
        };
    }
    const currentAvail = bucket.availableUsd;
    const updatedAvailable = Math.max(0, (0, helpers_1.roundMoney)(currentAvail - reverseAmt));
    const shortfall = (0, helpers_1.roundMoney)(Math.max(0, reverseAmt - currentAvail));
    return {
        bucket: {
            ...bucket,
            availableUsd: updatedAvailable,
            lifetimeEarnedUsd: Math.max(0, (0, helpers_1.roundMoney)(bucket.lifetimeEarnedUsd - reverseAmt)),
        },
        updatedAvailable,
        shortfall,
    };
}
async function commitInChunks(firestoreDb, ops, chunkSize = 400) {
    const safeSize = Math.max(1, Math.min(400, Math.floor(chunkSize)));
    for (let i = 0; i < ops.length; i += safeSize) {
        const chunk = ops.slice(i, i + safeSize);
        const batch = firestoreDb.batch();
        for (const op of chunk) {
            if (op.type === 'set') {
                if (op.options) {
                    batch.set(op.ref, op.data, op.options);
                }
                else {
                    batch.set(op.ref, op.data);
                }
            }
            else if (op.type === 'update') {
                batch.update(op.ref, op.data);
            }
            else if (op.type === 'delete') {
                batch.delete(op.ref);
            }
        }
        await batch.commit();
    }
}
//# sourceMappingURL=referralLogic.js.map