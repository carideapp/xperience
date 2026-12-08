import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import { CurrencyCode, roundMoney } from '../utils/helpers';
import { requireAdminPermission, toIso, writeAdminAuditLog } from './rbac';
import {
  applyWalletReversal,
  buildInitialReferralWallet,
  normalizeReferralBucket,
} from '../referrals/referralLogic';
import { getReferralConfig, parseReferralConfig } from '../referrals/referralService';

interface UserSummary {
  name: string;
  email: string;
}

async function getUsersSummaryMap(): Promise<Map<string, UserSummary>> {
  const usersSnap = await db.collection('users').get();
  const map = new Map<string, UserSummary>();
  for (const doc of usersSnap.docs) {
    const u = doc.data();
    const name = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim() || 'Investor';
    const email = String(u.email ?? '');
    map.set(doc.id, { name, email });
  }
  return map;
}

export const adminGetReferralOverview = onCall(async (request) => {
  requireAdminPermission(request, 'view_referrals');

  const [config, referralsSnap, commissionsSnap, walletsSnap] = await Promise.all([
    getReferralConfig(db),
    db.collection('referrals').get(),
    db.collection('referral_commissions').get(),
    db.collection('referral_wallets').get(),
  ]);

  let activeReferrals = 0;
  for (const doc of referralsSnap.docs) {
    const d = doc.data();
    if (d.subscriptionStatus === 'active' || d.investmentStatus === 'active') {
      activeReferrals++;
    }
  }

  let totalDirectCommissionsNgn = 0;
  let totalDirectCommissionsUsd = 0;
  let totalProfitShareCommissionsNgn = 0;
  let totalProfitShareCommissionsUsd = 0;

  for (const doc of commissionsSnap.docs) {
    const d = doc.data();
    const type = String(d.type ?? '');
    const currency = String(d.currency ?? 'NGN').toUpperCase();
    const amount = Number(d.commissionAmount ?? 0);
    if (!Number.isFinite(amount)) continue;

    if (type === 'direct_referral') {
      if (currency === 'USD') {
        totalDirectCommissionsUsd = roundMoney(totalDirectCommissionsUsd + amount);
      } else {
        totalDirectCommissionsNgn = roundMoney(totalDirectCommissionsNgn + amount);
      }
    } else if (type === 'profit_share') {
      if (currency === 'USD') {
        totalProfitShareCommissionsUsd = roundMoney(
          totalProfitShareCommissionsUsd + amount
        );
      } else {
        totalProfitShareCommissionsNgn = roundMoney(
          totalProfitShareCommissionsNgn + amount
        );
      }
    }
  }

  let outstandingDirectLiabilityNgn = 0;
  let outstandingDirectLiabilityUsd = 0;
  let outstandingProfitShareLiabilityNgn = 0;
  let outstandingProfitShareLiabilityUsd = 0;
  let totalPendingWithdrawalsNgn = 0;
  let totalPendingWithdrawalsUsd = 0;
  let totalWithdrawnNgn = 0;
  let totalWithdrawnUsd = 0;

  for (const doc of walletsSnap.docs) {
    const d = doc.data();
    const direct = normalizeReferralBucket(d.directReferral);
    const profitShare = normalizeReferralBucket(d.profitShare);

    outstandingDirectLiabilityNgn = roundMoney(
      outstandingDirectLiabilityNgn + direct.availableNgn
    );
    outstandingDirectLiabilityUsd = roundMoney(
      outstandingDirectLiabilityUsd + direct.availableUsd
    );
    outstandingProfitShareLiabilityNgn = roundMoney(
      outstandingProfitShareLiabilityNgn + profitShare.availableNgn
    );
    outstandingProfitShareLiabilityUsd = roundMoney(
      outstandingProfitShareLiabilityUsd + profitShare.availableUsd
    );
    totalPendingWithdrawalsNgn = roundMoney(
      totalPendingWithdrawalsNgn +
        direct.pendingWithdrawalsNgn +
        profitShare.pendingWithdrawalsNgn
    );
    totalPendingWithdrawalsUsd = roundMoney(
      totalPendingWithdrawalsUsd +
        direct.pendingWithdrawalsUsd +
        profitShare.pendingWithdrawalsUsd
    );
    totalWithdrawnNgn = roundMoney(
      totalWithdrawnNgn + direct.totalWithdrawnNgn + profitShare.totalWithdrawnNgn
    );
    totalWithdrawnUsd = roundMoney(
      totalWithdrawnUsd + direct.totalWithdrawnUsd + profitShare.totalWithdrawnUsd
    );
  }

  return {
    config,
    totalReferrals: referralsSnap.size,
    activeReferrals,
    totalDirectCommissionsNgn,
    totalDirectCommissionsUsd,
    totalProfitShareCommissionsNgn,
    totalProfitShareCommissionsUsd,
    outstandingDirectLiabilityNgn,
    outstandingDirectLiabilityUsd,
    outstandingProfitShareLiabilityNgn,
    outstandingProfitShareLiabilityUsd,
    totalPendingWithdrawalsNgn,
    totalPendingWithdrawalsUsd,
    totalWithdrawnNgn,
    totalWithdrawnUsd,
  };
});

export const adminListReferrals = onCall(async (request) => {
  requireAdminPermission(request, 'view_referrals');
  const params = (request.data ?? {}) as {
    search?: string;
    status?: string;
  };

  const search = params.search?.trim().toLowerCase() ?? '';
  const statusFilter = params.status?.trim().toLowerCase() ?? '';

  const [referralsSnap, usersMap] = await Promise.all([
    db.collection('referrals').orderBy('registeredAt', 'desc').limit(500).get(),
    getUsersSummaryMap(),
  ]);

  const items = referralsSnap.docs
    .map((doc) => {
      const d = doc.data();
      const referrerId = String(d.referrerId ?? '');
      const referredUserId = String(d.referredUserId ?? doc.id);
      const referrerInfo = usersMap.get(referrerId);
      const referredInfo = usersMap.get(referredUserId);

      return {
        id: doc.id,
        referrerId,
        referrerName: referrerInfo?.name ?? referrerId,
        referrerEmail: referrerInfo?.email ?? '',
        referredUserId,
        referredName: referredInfo?.name ?? String(d.referredDisplayName ?? 'Investor'),
        referredEmail: referredInfo?.email ?? '',
        referralCodeUsed: String(d.referralCodeUsed ?? ''),
        registeredAt: toIso(d.registeredAt),
        subscriptionStatus: String(d.subscriptionStatus ?? 'none'),
        selectedPackageId: (d.selectedPackageId as string | null) ?? null,
        selectedPackageName: (d.selectedPackageName as string | null) ?? null,
        investmentStatus: String(d.investmentStatus ?? 'none'),
        totalEligibleProfitNgn: roundMoney(Number(d.totalEligibleProfitNgn ?? 0)),
        totalEligibleProfitUsd: roundMoney(Number(d.totalEligibleProfitUsd ?? 0)),
        totalDirectCommissionNgn: roundMoney(Number(d.totalDirectCommissionNgn ?? 0)),
        totalDirectCommissionUsd: roundMoney(Number(d.totalDirectCommissionUsd ?? 0)),
        totalProfitShareCommissionNgn: roundMoney(
          Number(d.totalProfitShareCommissionNgn ?? 0)
        ),
        totalProfitShareCommissionUsd: roundMoney(
          Number(d.totalProfitShareCommissionUsd ?? 0)
        ),
      };
    })
    .filter((item) => {
      if (statusFilter) {
        if (
          statusFilter === 'active' &&
          item.subscriptionStatus !== 'active' &&
          item.investmentStatus !== 'active'
        ) {
          return false;
        }
        if (statusFilter === 'subscribed' && item.subscriptionStatus !== 'active') {
          return false;
        }
        if (statusFilter === 'invested' && item.investmentStatus !== 'active') {
          return false;
        }
        if (
          statusFilter === 'registered' &&
          (item.subscriptionStatus === 'active' || item.investmentStatus === 'active')
        ) {
          return false;
        }
      }
      if (search) {
        const haystack = [
          item.referrerName,
          item.referrerEmail,
          item.referredName,
          item.referredEmail,
          item.referralCodeUsed,
          item.referrerId,
          item.referredUserId,
        ]
          .join(' ')
          .toLowerCase();
        if (!haystack.includes(search)) return false;
      }
      return true;
    });

  return { items };
});

export const adminListReferralCommissions = onCall(async (request) => {
  requireAdminPermission(request, 'view_referrals');
  const params = (request.data ?? {}) as {
    type?: string;
    currency?: string;
    status?: string;
    userId?: string;
    fromDate?: string;
    toDate?: string;
  };

  const fromMs = params.fromDate ? Date.parse(params.fromDate) : Number.NaN;
  const toMs = params.toDate ? Date.parse(params.toDate) : Number.NaN;

  const [commSnap, usersMap] = await Promise.all([
    db.collection('referral_commissions').orderBy('createdAt', 'desc').limit(500).get(),
    getUsersSummaryMap(),
  ]);

  const items = commSnap.docs
    .map((doc) => {
      const d = doc.data();
      const referrerId = String(d.referrerId ?? '');
      const referredUserId = String(d.referredUserId ?? '');
      const referrerInfo = usersMap.get(referrerId);
      const referredInfo = usersMap.get(referredUserId);
      const createdAtIso = toIso(d.createdAt);

      return {
        id: doc.id,
        referrerId,
        referrerName: referrerInfo?.name ?? referrerId,
        referrerEmail: referrerInfo?.email ?? '',
        referredUserId,
        referredName: referredInfo?.name ?? referredUserId,
        referredEmail: referredInfo?.email ?? '',
        type: String(d.type ?? ''),
        entryKind: String(d.entryKind ?? 'credit'),
        status: String(d.status ?? ''),
        currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD'
          ? 'USD'
          : 'NGN') as CurrencyCode,
        baseAmount: roundMoney(Number(d.baseAmount ?? 0)),
        ratePercent: Number(d.ratePercent ?? 0),
        commissionAmount: roundMoney(Number(d.commissionAmount ?? 0)),
        shortfall: roundMoney(Number(d.shortfall ?? 0)),
        sourceCollection: String(d.sourceCollection ?? ''),
        sourceId: String(d.sourceId ?? ''),
        packageId: (d.packageId as string | null) ?? null,
        packageName: (d.packageName as string | null) ?? null,
        originalCommissionId: (d.originalCommissionId as string | null) ?? null,
        reversalReason: (d.reversalReason as string | null) ?? (d.reason as string | null) ?? null,
        createdAt: createdAtIso,
      };
    })
    .filter((item) => {
      if (params.type && item.type !== params.type) return false;
      if (params.currency && item.currency !== params.currency.toUpperCase()) return false;
      if (params.status && item.status !== params.status) return false;
      if (params.userId) {
        const uidFilter = params.userId.trim();
        if (item.referrerId !== uidFilter && item.referredUserId !== uidFilter) {
          return false;
        }
      }
      if (!Number.isNaN(fromMs) && item.createdAt) {
        if (Date.parse(item.createdAt) < fromMs) return false;
      }
      if (!Number.isNaN(toMs) && item.createdAt) {
        if (Date.parse(item.createdAt) > toMs) return false;
      }
      return true;
    });

  return { items };
});

export const adminUpdateReferralConfig = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(
    request,
    'manage_referrals'
  );
  const data = (request.data ?? {}) as {
    enabled?: unknown;
    directCommissionPercent?: unknown;
    profitSharePercent?: unknown;
    referralBaseUrl?: unknown;
    reason?: unknown;
  };

  if (typeof data.enabled !== 'boolean') {
    throw new HttpsError('invalid-argument', 'enabled must be a boolean.');
  }

  const directCommissionPercent = Number(data.directCommissionPercent);
  if (
    !Number.isFinite(directCommissionPercent) ||
    directCommissionPercent < 0 ||
    directCommissionPercent > 100
  ) {
    throw new HttpsError(
      'invalid-argument',
      'directCommissionPercent must be a number between 0 and 100.'
    );
  }

  const profitSharePercent = Number(data.profitSharePercent);
  if (
    !Number.isFinite(profitSharePercent) ||
    profitSharePercent < 0 ||
    profitSharePercent > 100
  ) {
    throw new HttpsError(
      'invalid-argument',
      'profitSharePercent must be a number between 0 and 100.'
    );
  }

  let referralBaseUrl: string | null = null;
  if (typeof data.referralBaseUrl === 'string' && data.referralBaseUrl.trim().length > 0) {
    const trimmed = data.referralBaseUrl.trim();
    let parsed: URL;
    try {
      parsed = new URL(trimmed);
    } catch {
      throw new HttpsError(
        'invalid-argument',
        'referralBaseUrl must be a valid https URL.'
      );
    }
    if (parsed.protocol !== 'https:') {
      throw new HttpsError(
        'invalid-argument',
        'referralBaseUrl must use the https protocol.'
      );
    }
    referralBaseUrl = trimmed.replace(/\/$/, '');
  }

  const reason = typeof data.reason === 'string' ? data.reason.trim() : '';
  if (reason.length < 3) {
    throw new HttpsError(
      'invalid-argument',
      'A reason (at least 3 characters) is required to update referral configuration.'
    );
  }

  const nowTs = Timestamp.now();
  const payload = {
    enabled: data.enabled,
    directCommissionPercent: roundMoney(directCommissionPercent),
    profitSharePercent: roundMoney(profitSharePercent),
    referralBaseUrl,
    updatedAt: nowTs,
    updatedBy: actorUid,
  };

  await db
    .collection('platform_settings')
    .doc('referral_config')
    .set(payload, { merge: true });

  await writeAdminAuditLog({
    actorId: actorUid,
    actorRole,
    action: 'referral_config_updated',
    targetCollection: 'platform_settings',
    targetId: 'referral_config',
    reason,
    metadata: {
      enabled: payload.enabled,
      directCommissionPercent: payload.directCommissionPercent,
      profitSharePercent: payload.profitSharePercent,
      referralBaseUrl: payload.referralBaseUrl,
    },
  });

  return {
    ok: true as const,
    config: parseReferralConfig(payload),
  };
});

export const adminReverseReferralCommission = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(
    request,
    'manage_referrals'
  );
  const data = (request.data ?? {}) as {
    commissionId?: string;
    reason?: string;
  };

  const commissionId = data.commissionId?.trim() ?? '';
  const reason = data.reason?.trim() ?? '';
  if (!commissionId) {
    throw new HttpsError('invalid-argument', 'commissionId is required.');
  }
  if (reason.length < 3) {
    throw new HttpsError(
      'invalid-argument',
      'A reversal reason (at least 3 characters) is required.'
    );
  }

  const origRef = db.collection('referral_commissions').doc(commissionId);
  const revId = `rev_${commissionId}`;
  const revRef = db.collection('referral_commissions').doc(revId);
  const nowTs = Timestamp.now();

  const outcome = await db.runTransaction(async (trx) => {
    const [origSnap, revSnap] = await Promise.all([
      trx.get(origRef),
      trx.get(revRef),
    ]);

    if (!origSnap.exists) {
      throw new HttpsError('not-found', 'Commission record not found.');
    }
    if (revSnap.exists) {
      throw new HttpsError(
        'failed-precondition',
        'This commission has already been reversed.'
      );
    }

    const orig = origSnap.data()!;
    if (orig.entryKind !== 'credit' || orig.status !== 'credited') {
      throw new HttpsError(
        'failed-precondition',
        'Only credited commission entries can be reversed.'
      );
    }

    const referrerId = String(orig.referrerId ?? '').trim();
    const referredUserId = String(orig.referredUserId ?? '').trim();
    const commType =
      orig.type === 'profit_share' ? 'profit_share' : 'direct_referral';
    const currency: CurrencyCode =
      String(orig.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN';
    const amount = roundMoney(Number(orig.commissionAmount ?? 0));

    if (!referrerId || amount <= 0) {
      throw new HttpsError(
        'failed-precondition',
        'Invalid commission record for reversal.'
      );
    }

    const referrerWalletRef = db.collection('referral_wallets').doc(referrerId);
    const referralRef = referredUserId
      ? db.collection('referrals').doc(referredUserId)
      : null;

    const [walletSnap, referralSnap] = await Promise.all([
      trx.get(referrerWalletRef),
      referralRef ? trx.get(referralRef) : Promise.resolve(null),
    ]);

    const baseWallet = walletSnap.exists
      ? walletSnap.data()!
      : buildInitialReferralWallet(referrerId, nowTs);
    const currentDirect = normalizeReferralBucket(baseWallet.directReferral);
    const currentProfitShare = normalizeReferralBucket(baseWallet.profitShare);

    const targetBucket =
      commType === 'direct_referral' ? currentDirect : currentProfitShare;
    const revResult = applyWalletReversal(targetBucket, currency, amount);

    trx.update(origRef, {
      status: 'reversed',
      reversedAt: nowTs,
      reversedBy: actorUid,
      reversalReason: reason,
    });

    trx.set(revRef, {
      referrerId,
      referredUserId,
      type: commType,
      entryKind: 'reversal',
      status: 'reversed',
      currency,
      baseAmount: roundMoney(-Number(orig.baseAmount ?? 0)),
      ratePercent: Number(orig.ratePercent ?? 0),
      commissionAmount: roundMoney(-amount),
      shortfall: revResult.shortfall,
      originalCommissionId: commissionId,
      sourceCollection: String(orig.sourceCollection ?? ''),
      sourceId: String(orig.sourceId ?? ''),
      packageId: orig.packageId ?? null,
      packageName: orig.packageName ?? null,
      reason,
      reversedBy: actorUid,
      createdAt: nowTs,
    });

    trx.set(
      referrerWalletRef,
      {
        userId: referrerId,
        directReferral:
          commType === 'direct_referral' ? revResult.bucket : currentDirect,
        profitShare:
          commType === 'profit_share' ? revResult.bucket : currentProfitShare,
        updatedAt: nowTs,
      },
      { merge: true }
    );

    trx.set(db.collection('referral_wallet_transactions').doc(revId), {
      userId: referrerId,
      walletType: commType,
      kind: 'commission_reversal',
      currency,
      amount: roundMoney(-amount),
      status: 'completed',
      reference: revId,
      commissionId: revId,
      originalCommissionId: commissionId,
      relatedUserId: referredUserId || null,
      shortfall: revResult.shortfall,
      description: `Commission reversed (${reason})`,
      createdAt: nowTs,
    });

    if (referralRef && referralSnap && referralSnap.exists) {
      const totalField =
        commType === 'direct_referral'
          ? currency === 'NGN'
            ? 'totalDirectCommissionNgn'
            : 'totalDirectCommissionUsd'
          : currency === 'NGN'
          ? 'totalProfitShareCommissionNgn'
          : 'totalProfitShareCommissionUsd';
      trx.update(referralRef, {
        [totalField]: FieldValue.increment(roundMoney(-amount)),
        updatedAt: nowTs,
      });
    }

    return {
      referrerId,
      referredUserId,
      commType,
      currency,
      amount,
      shortfall: revResult.shortfall,
    };
  });

  await writeAdminAuditLog({
    actorId: actorUid,
    actorRole,
    action: 'referral_commission_reversed',
    targetCollection: 'referral_commissions',
    targetId: commissionId,
    reason,
    metadata: {
      reversalId: revId,
      referrerId: outcome.referrerId,
      referredUserId: outcome.referredUserId,
      type: outcome.commType,
      currency: outcome.currency,
      amount: outcome.amount,
      shortfall: outcome.shortfall,
    },
  });

  return {
    ok: true as const,
    reversalId: revId,
    shortfall: outcome.shortfall,
  };
});
