import * as crypto from 'crypto';
import type { Timestamp } from 'firebase-admin/firestore';
import { CurrencyCode, roundMoney } from '../utils/helpers';

export type ReferralWalletType = 'direct_referral' | 'profit_share';

export interface ReferralWalletBucket {
  availableNgn: number;
  availableUsd: number;
  pendingWithdrawalsNgn: number;
  pendingWithdrawalsUsd: number;
  lifetimeEarnedNgn: number;
  lifetimeEarnedUsd: number;
  totalWithdrawnNgn: number;
  totalWithdrawnUsd: number;
}

export interface ReferralWalletDoc {
  userId: string;
  directReferral: ReferralWalletBucket;
  profitShare: ReferralWalletBucket;
  updatedAt: Timestamp;
}

const REFERRAL_CODE_REGEX = /^[A-Z0-9]{6,16}$/;
const REFERRAL_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

export function normalizeReferralCode(raw: unknown): string | null {
  if (typeof raw !== 'string') return null;
  const normalized = raw.trim().toUpperCase();
  if (!REFERRAL_CODE_REGEX.test(normalized)) return null;
  return normalized;
}

export function generateReferralCodeCandidate(): string {
  const bytes = crypto.randomBytes(7);
  let suffix = '';
  for (let i = 0; i < 7; i++) {
    suffix += REFERRAL_CODE_ALPHABET[bytes[i] & 31];
  }
  return `XFX${suffix}`;
}

export function buildZeroReferralBucket(): ReferralWalletBucket {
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

export function normalizeReferralBucket(raw: unknown): ReferralWalletBucket {
  const d = (raw && typeof raw === 'object' ? raw : {}) as Record<string, unknown>;
  return {
    availableNgn: roundMoney(Number(d.availableNgn ?? 0)),
    availableUsd: roundMoney(Number(d.availableUsd ?? 0)),
    pendingWithdrawalsNgn: roundMoney(Number(d.pendingWithdrawalsNgn ?? 0)),
    pendingWithdrawalsUsd: roundMoney(Number(d.pendingWithdrawalsUsd ?? 0)),
    lifetimeEarnedNgn: roundMoney(Number(d.lifetimeEarnedNgn ?? 0)),
    lifetimeEarnedUsd: roundMoney(Number(d.lifetimeEarnedUsd ?? 0)),
    totalWithdrawnNgn: roundMoney(Number(d.totalWithdrawnNgn ?? 0)),
    totalWithdrawnUsd: roundMoney(Number(d.totalWithdrawnUsd ?? 0)),
  };
}

export function buildInitialReferralWallet(
  userId: string,
  now: Timestamp
): ReferralWalletDoc {
  return {
    userId,
    directReferral: buildZeroReferralBucket(),
    profitShare: buildZeroReferralBucket(),
    updatedAt: now,
  };
}

export function calculateCommissionAmount(
  baseAmount: number,
  ratePercent: number
): number {
  if (
    !Number.isFinite(baseAmount) ||
    baseAmount <= 0 ||
    !Number.isFinite(ratePercent) ||
    ratePercent <= 0
  ) {
    return 0;
  }
  return roundMoney(baseAmount * (ratePercent / 100));
}

export function calculateProfitShareRevisionDelta(
  oldInvestorImpact: number,
  newInvestorImpact: number,
  ratePercent: number
): { oldCommission: number; newCommission: number; delta: number } {
  const oldCommission = calculateCommissionAmount(
    Math.max(0, oldInvestorImpact),
    ratePercent
  );
  const newCommission = calculateCommissionAmount(
    Math.max(0, newInvestorImpact),
    ratePercent
  );
  const delta = roundMoney(newCommission - oldCommission);
  return { oldCommission, newCommission, delta };
}

export function validateReferralAttribution(params: {
  subscriberUid: string;
  existingReferredBy: string | null | undefined;
  referrerUid: string | null | undefined;
}): { valid: boolean; reason?: string } {
  if (
    typeof params.existingReferredBy === 'string' &&
    params.existingReferredBy.trim().length > 0
  ) {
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

export function isReferralWithdrawalAllowed(
  walletType: ReferralWalletType,
  saturdayWindowStatus: {
    configured: boolean;
    isOpen: boolean;
    message: string;
  }
): { allowed: boolean; reason?: string } {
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

export function applyWalletCredit(
  bucket: ReferralWalletBucket,
  currency: CurrencyCode,
  amount: number
): ReferralWalletBucket {
  const credit = roundMoney(amount);
  if (!Number.isFinite(credit) || credit <= 0) {
    return { ...bucket };
  }
  if (currency === 'NGN') {
    return {
      ...bucket,
      availableNgn: roundMoney(bucket.availableNgn + credit),
      lifetimeEarnedNgn: roundMoney(bucket.lifetimeEarnedNgn + credit),
    };
  }
  return {
    ...bucket,
    availableUsd: roundMoney(bucket.availableUsd + credit),
    lifetimeEarnedUsd: roundMoney(bucket.lifetimeEarnedUsd + credit),
  };
}

export function applyWalletReservation(
  bucket: ReferralWalletBucket,
  currency: CurrencyCode,
  amount: number
):
  | { ok: true; bucket: ReferralWalletBucket }
  | { ok: false; reason: string } {
  const reqAmount = roundMoney(amount);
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
        availableNgn: Math.max(0, roundMoney(bucket.availableNgn - reqAmount)),
        pendingWithdrawalsNgn: roundMoney(bucket.pendingWithdrawalsNgn + reqAmount),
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
      availableUsd: Math.max(0, roundMoney(bucket.availableUsd - reqAmount)),
      pendingWithdrawalsUsd: roundMoney(bucket.pendingWithdrawalsUsd + reqAmount),
    },
  };
}

export function applyWalletPayoutComplete(
  bucket: ReferralWalletBucket,
  currency: CurrencyCode,
  amount: number
): ReferralWalletBucket {
  const paid = roundMoney(amount);
  if (!Number.isFinite(paid) || paid <= 0) {
    return { ...bucket };
  }
  if (currency === 'NGN') {
    return {
      ...bucket,
      pendingWithdrawalsNgn: Math.max(0, roundMoney(bucket.pendingWithdrawalsNgn - paid)),
      totalWithdrawnNgn: roundMoney(bucket.totalWithdrawnNgn + paid),
    };
  }
  return {
    ...bucket,
    pendingWithdrawalsUsd: Math.max(0, roundMoney(bucket.pendingWithdrawalsUsd - paid)),
    totalWithdrawnUsd: roundMoney(bucket.totalWithdrawnUsd + paid),
  };
}

export function applyWalletRejectionRefund(
  bucket: ReferralWalletBucket,
  currency: CurrencyCode,
  amount: number
): ReferralWalletBucket {
  const refund = roundMoney(amount);
  if (!Number.isFinite(refund) || refund <= 0) {
    return { ...bucket };
  }
  if (currency === 'NGN') {
    return {
      ...bucket,
      pendingWithdrawalsNgn: Math.max(0, roundMoney(bucket.pendingWithdrawalsNgn - refund)),
      availableNgn: roundMoney(bucket.availableNgn + refund),
    };
  }
  return {
    ...bucket,
    pendingWithdrawalsUsd: Math.max(0, roundMoney(bucket.pendingWithdrawalsUsd - refund)),
    availableUsd: roundMoney(bucket.availableUsd + refund),
  };
}

export function applyWalletReversal(
  bucket: ReferralWalletBucket,
  currency: CurrencyCode,
  amount: number
): { bucket: ReferralWalletBucket; updatedAvailable: number; shortfall: number } {
  const reverseAmt = roundMoney(amount);
  if (!Number.isFinite(reverseAmt) || reverseAmt <= 0) {
    const currentAvail = currency === 'NGN' ? bucket.availableNgn : bucket.availableUsd;
    return { bucket: { ...bucket }, updatedAvailable: currentAvail, shortfall: 0 };
  }

  if (currency === 'NGN') {
    const currentAvail = bucket.availableNgn;
    const updatedAvailable = Math.max(0, roundMoney(currentAvail - reverseAmt));
    const shortfall = roundMoney(Math.max(0, reverseAmt - currentAvail));
    return {
      bucket: {
        ...bucket,
        availableNgn: updatedAvailable,
        lifetimeEarnedNgn: Math.max(0, roundMoney(bucket.lifetimeEarnedNgn - reverseAmt)),
      },
      updatedAvailable,
      shortfall,
    };
  }

  const currentAvail = bucket.availableUsd;
  const updatedAvailable = Math.max(0, roundMoney(currentAvail - reverseAmt));
  const shortfall = roundMoney(Math.max(0, reverseAmt - currentAvail));
  return {
    bucket: {
      ...bucket,
      availableUsd: updatedAvailable,
      lifetimeEarnedUsd: Math.max(0, roundMoney(bucket.lifetimeEarnedUsd - reverseAmt)),
    },
    updatedAvailable,
    shortfall,
  };
}

export type BatchOp =
  | {
      type: 'set';
      ref: FirebaseFirestore.DocumentReference;
      data: FirebaseFirestore.DocumentData;
      options?: FirebaseFirestore.SetOptions;
    }
  | {
      type: 'update';
      ref: FirebaseFirestore.DocumentReference;
      data: FirebaseFirestore.UpdateData<FirebaseFirestore.DocumentData>;
    }
  | {
      type: 'delete';
      ref: FirebaseFirestore.DocumentReference;
    };

export async function commitInChunks(
  firestoreDb: FirebaseFirestore.Firestore,
  ops: readonly BatchOp[],
  chunkSize = 400
): Promise<void> {
  const safeSize = Math.max(1, Math.min(400, Math.floor(chunkSize)));
  for (let i = 0; i < ops.length; i += safeSize) {
    const chunk = ops.slice(i, i + safeSize);
    const batch = firestoreDb.batch();
    for (const op of chunk) {
      if (op.type === 'set') {
        if (op.options) {
          batch.set(op.ref, op.data, op.options);
        } else {
          batch.set(op.ref, op.data);
        }
      } else if (op.type === 'update') {
        batch.update(op.ref, op.data);
      } else if (op.type === 'delete') {
        batch.delete(op.ref);
      }
    }
    await batch.commit();
  }
}
