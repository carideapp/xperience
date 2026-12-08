import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import {
  CurrencyCode,
  evaluateSaturdayWindow,
  requireAuth,
  roundMoney,
} from '../utils/helpers';
import { toIso } from '../admin/rbac';
import {
  applyWalletCredit,
  applyWalletReversal,
  buildInitialReferralWallet,
  calculateCommissionAmount,
  calculateProfitShareRevisionDelta,
  generateReferralCodeCandidate,
  normalizeReferralBucket,
  normalizeReferralCode,
  ReferralWalletBucket,
} from './referralLogic';

export interface ReferralConfig {
  configured: boolean;
  enabled: boolean;
  directCommissionPercent: number | null;
  profitSharePercent: number | null;
  referralBaseUrl: string | null;
}

export function parseReferralConfig(
  data: FirebaseFirestore.DocumentData | null | undefined
): ReferralConfig {
  if (!data) {
    return {
      configured: false,
      enabled: false,
      directCommissionPercent: null,
      profitSharePercent: null,
      referralBaseUrl: null,
    };
  }

  const directRaw = data.directCommissionPercent;
  const profitRaw = data.profitSharePercent;
  const directCommissionPercent =
    typeof directRaw === 'number' && Number.isFinite(directRaw) && directRaw >= 0 && directRaw <= 100
      ? directRaw
      : null;
  const profitSharePercent =
    typeof profitRaw === 'number' && Number.isFinite(profitRaw) && profitRaw >= 0 && profitRaw <= 100
      ? profitRaw
      : null;
  const referralBaseUrl =
    typeof data.referralBaseUrl === 'string' && data.referralBaseUrl.trim().length > 0
      ? data.referralBaseUrl.trim()
      : null;

  const configured = directCommissionPercent !== null && profitSharePercent !== null;
  return {
    configured,
    enabled: configured && data.enabled === true,
    directCommissionPercent,
    profitSharePercent,
    referralBaseUrl,
  };
}

export async function getReferralConfig(
  firestoreDb: FirebaseFirestore.Firestore = db
): Promise<ReferralConfig> {
  const snap = await firestoreDb
    .collection('platform_settings')
    .doc('referral_config')
    .get();
  return parseReferralConfig(snap.exists ? snap.data() : null);
}

export async function ensureUserReferralInitialized(
  userId: string,
  displayName?: string
): Promise<{ referralCode: string }> {
  const userRef = db.collection('users').doc(userId);
  const referralWalletRef = db.collection('referral_wallets').doc(userId);

  for (let attempt = 0; attempt < 3; attempt++) {
    const candidates = Array.from({ length: 5 }, () => generateReferralCodeCandidate());
    try {
      const assignedCode = await db.runTransaction(async (trx) => {
        const [userSnap, walletSnap, ...candidateSnaps] = await Promise.all([
          trx.get(userRef),
          trx.get(referralWalletRef),
          ...candidates.map((c) => trx.get(db.collection('referral_codes').doc(c))),
        ]);

        const now = Timestamp.now();
        const existingCode =
          userSnap.exists && typeof userSnap.data()?.referralCode === 'string'
            ? normalizeReferralCode(userSnap.data()!.referralCode)
            : null;

        let existingCodeSnap: FirebaseFirestore.DocumentSnapshot | null = null;
        if (existingCode) {
          existingCodeSnap = await trx.get(
            db.collection('referral_codes').doc(existingCode)
          );
        }

        let finalCode = existingCode;
        if (!finalCode) {
          const freeIndex = candidateSnaps.findIndex((s) => !s.exists);
          if (freeIndex === -1) {
            throw new Error('REFERRAL_CODE_COLLISION');
          }
          finalCode = candidates[freeIndex];
        }

        if (userSnap.exists && !existingCode) {
          trx.update(userRef, {
            referralCode: finalCode,
          });
        } else if (!userSnap.exists) {
          trx.set(
            userRef,
            {
              uid: userId,
              firstName: displayName?.trim() || 'Investor',
              referralCode: finalCode,
              createdAt: now,
            },
            { merge: true }
          );
        }

        if (!existingCodeSnap || !existingCodeSnap.exists) {
          trx.set(
            db.collection('referral_codes').doc(finalCode),
            {
              code: finalCode,
              userId,
              createdAt: now,
            },
            { merge: true }
          );
        }

        if (!walletSnap.exists) {
          trx.set(referralWalletRef, buildInitialReferralWallet(userId, now));
        }

        return finalCode;
      });

      return { referralCode: assignedCode };
    } catch (err) {
      if (err instanceof Error && err.message === 'REFERRAL_CODE_COLLISION' && attempt < 2) {
        continue;
      }
      throw err;
    }
  }

  throw new HttpsError('internal', 'Unable to initialize referral profile. Please try again.');
}

export const validateReferralCode = onCall(async (request) => {
  const data = (request.data ?? {}) as { code?: string };
  const normalized = normalizeReferralCode(data.code);
  if (!normalized) {
    return {
      valid: false,
      reason: 'Please enter a valid referral code (6-16 letters or numbers).',
    };
  }

  const codeSnap = await db.collection('referral_codes').doc(normalized).get();
  if (!codeSnap.exists) {
    return {
      valid: false,
      reason: 'Referral code not found.',
    };
  }

  const referrerId = String(codeSnap.data()?.userId ?? '').trim();
  if (!referrerId) {
    return {
      valid: false,
      reason: 'Referral code is not valid.',
    };
  }

  if (request.auth?.uid && referrerId === request.auth.uid) {
    return {
      valid: false,
      reason: 'You cannot use your own referral code.',
    };
  }

  const referrerSnap = await db.collection('users').doc(referrerId).get();
  if (!referrerSnap.exists) {
    return {
      valid: false,
      reason: 'Referrer account is unavailable.',
    };
  }

  const accountStatus = String(referrerSnap.data()?.accountStatus ?? 'active');
  if (accountStatus === 'suspended' || accountStatus === 'closed') {
    return {
      valid: false,
      reason: 'This referral code is currently inactive.',
    };
  }

  const referrerFirstName =
    String(referrerSnap.data()?.firstName ?? 'Investor').trim() || 'Investor';

  return {
    valid: true,
    code: normalized,
    referrerFirstName,
  };
});

function formatProfitShareWindowMessage(evalResult: {
  isConfigured: boolean;
  isOpen: boolean;
  openTimeLabel: string | null;
  closeTimeLabel: string | null;
  businessTimezone: string;
}): string {
  if (!evalResult.isConfigured) {
    return 'Profit share withdrawal window is not configured yet.';
  }
  if (evalResult.isOpen) {
    return `Profit share withdrawals are open now (${evalResult.openTimeLabel}–${evalResult.closeTimeLabel} ${evalResult.businessTimezone}).`;
  }
  return `Profit share withdrawals are available on Saturdays (${evalResult.openTimeLabel}–${evalResult.closeTimeLabel} ${evalResult.businessTimezone}).`;
}

export const getReferralDashboard = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as {
    referralsLimit?: number;
    referralsCursor?: string;
  };

  const rawLimit = Number(data.referralsLimit ?? 20);
  const referralsLimit = Number.isFinite(rawLimit)
    ? Math.max(1, Math.min(100, Math.floor(rawLimit)))
    : 20;
  const cursorId = data.referralsCursor?.trim() || null;

  const { referralCode } = await ensureUserReferralInitialized(uid);

  let referralsQuery = db
    .collection('referrals')
    .where('referrerId', '==', uid)
    .orderBy('registeredAt', 'desc')
    .limit(referralsLimit + 1);

  if (cursorId) {
    const cursorSnap = await db.collection('referrals').doc(cursorId).get();
    if (cursorSnap.exists && cursorSnap.data()?.referrerId === uid) {
      referralsQuery = referralsQuery.startAfter(cursorSnap);
    }
  }

  const [
    referralConfig,
    globalSettingsSnap,
    walletSnap,
    referralsPageSnap,
    allReferralsSummarySnap,
    directTxSnap,
    profitShareTxSnap,
  ] = await Promise.all([
    getReferralConfig(db),
    db.collection('platform_settings').doc('global').get(),
    db.collection('referral_wallets').doc(uid).get(),
    referralsQuery.get(),
    db
      .collection('referrals')
      .where('referrerId', '==', uid)
      .select('subscriptionStatus', 'investmentStatus')
      .get(),
    db
      .collection('referral_wallet_transactions')
      .where('userId', '==', uid)
      .where('walletType', '==', 'direct_referral')
      .orderBy('createdAt', 'desc')
      .limit(30)
      .get(),
    db
      .collection('referral_wallet_transactions')
      .where('userId', '==', uid)
      .where('walletType', '==', 'profit_share')
      .orderBy('createdAt', 'desc')
      .limit(30)
      .get(),
  ]);

  const windowEval = evaluateSaturdayWindow(
    new Date(),
    globalSettingsSnap.exists ? globalSettingsSnap.data() : null
  );

  const walletData = walletSnap.exists ? walletSnap.data()! : null;
  const directReferral: ReferralWalletBucket = normalizeReferralBucket(
    walletData?.directReferral
  );
  const profitShare: ReferralWalletBucket = normalizeReferralBucket(
    walletData?.profitShare
  );

  const hasMore = referralsPageSnap.docs.length > referralsLimit;
  const pageDocs = hasMore
    ? referralsPageSnap.docs.slice(0, referralsLimit)
    : referralsPageSnap.docs;
  const nextReferralsCursor = hasMore ? pageDocs[pageDocs.length - 1].id : null;

  const referrals = pageDocs.map((doc) => {
    const d = doc.data();
    return {
      id: doc.id,
      referredDisplayName: String(d.referredDisplayName ?? 'Investor'),
      registeredAt: toIso(d.registeredAt),
      subscriptionStatus: String(d.subscriptionStatus ?? 'none'),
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
  });

  let activeReferralsCount = 0;
  for (const doc of allReferralsSummarySnap.docs) {
    const d = doc.data();
    if (d.subscriptionStatus === 'active' || d.investmentStatus === 'active') {
      activeReferralsCount++;
    }
  }

  const mapTx = (doc: FirebaseFirestore.QueryDocumentSnapshot) => {
    const d = doc.data();
    return {
      id: doc.id,
      walletType: String(d.walletType ?? ''),
      kind: String(d.kind ?? ''),
      currency: String(d.currency ?? 'NGN'),
      amount: roundMoney(Number(d.amount ?? 0)),
      status: String(d.status ?? ''),
      reference: String(d.reference ?? doc.id),
      description: String(d.description ?? ''),
      createdAt: toIso(d.createdAt),
    };
  };

  const referralLink = referralConfig.referralBaseUrl
    ? `${referralConfig.referralBaseUrl.replace(/\/$/, '')}/r/${referralCode}`
    : null;

  return {
    referralCode,
    referralLink,
    config: referralConfig,
    summary: {
      totalReferrals: allReferralsSummarySnap.size,
      activeReferrals: activeReferralsCount,
    },
    wallets: {
      directReferral,
      profitShare,
    },
    profitShareWithdrawalWindow: {
      isConfigured: windowEval.isConfigured,
      isOpen: windowEval.isOpen,
      businessTimezone: windowEval.businessTimezone,
      openTimeLabel: windowEval.openTimeLabel,
      closeTimeLabel: windowEval.closeTimeLabel,
      nextOpenAt: windowEval.nextWindowOpensAt,
      message: formatProfitShareWindowMessage(windowEval),
    },
    referrals,
    nextReferralsCursor,
    directReferralTransactions: directTxSnap.docs.map(mapTx),
    profitShareTransactions: profitShareTxSnap.docs.map(mapTx),
  };
});

export interface CreditDirectReferralTxParams {
  trx: FirebaseFirestore.Transaction;
  txRef: string;
  subscriberUid: string;
  paidAmount: number;
  currency: CurrencyCode;
  packageId: string;
  packageName: string;
  nowTs: FirebaseFirestore.Timestamp;
  userSnap: FirebaseFirestore.DocumentSnapshot;
  referralConfigSnap: FirebaseFirestore.DocumentSnapshot;
  referralSnap: FirebaseFirestore.DocumentSnapshot;
  existingCommissionSnap: FirebaseFirestore.DocumentSnapshot;
  referrerWalletSnap: FirebaseFirestore.DocumentSnapshot | null;
}

export function creditDirectReferralCommissionInTx(
  params: CreditDirectReferralTxParams
): { credited: boolean; commissionAmount: number; referrerId: string | null } {
  const {
    trx,
    txRef,
    subscriberUid,
    paidAmount,
    currency,
    packageId,
    packageName,
    nowTs,
    userSnap,
    referralConfigSnap,
    referralSnap,
    existingCommissionSnap,
    referrerWalletSnap,
  } = params;

  const referredBy =
    userSnap.exists && typeof userSnap.data()?.referredBy === 'string'
      ? String(userSnap.data()!.referredBy).trim()
      : '';

  if (!referredBy || referredBy === subscriberUid) {
    return { credited: false, commissionAmount: 0, referrerId: null };
  }

  const config = parseReferralConfig(
    referralConfigSnap.exists ? referralConfigSnap.data() : null
  );

  let commissionAmount = 0;
  let credited = false;

  if (
    !existingCommissionSnap.exists &&
    config.configured &&
    config.enabled &&
    config.directCommissionPercent !== null &&
    config.directCommissionPercent > 0
  ) {
    commissionAmount = calculateCommissionAmount(
      paidAmount,
      config.directCommissionPercent
    );

    if (commissionAmount > 0) {
      credited = true;
      const commId = `dir_${txRef}`;
      const wtxId = `refdir_${txRef}`;

      trx.set(db.collection('referral_commissions').doc(commId), {
        referrerId: referredBy,
        referredUserId: subscriberUid,
        type: 'direct_referral',
        entryKind: 'credit',
        status: 'credited',
        currency,
        baseAmount: roundMoney(paidAmount),
        ratePercent: config.directCommissionPercent,
        commissionAmount,
        sourceCollection: 'subscriptions',
        sourceId: txRef,
        packageId,
        packageName,
        createdAt: nowTs,
      });

      const referrerWalletRef = db.collection('referral_wallets').doc(referredBy);
      const baseWallet = referrerWalletSnap?.exists
        ? referrerWalletSnap.data()!
        : buildInitialReferralWallet(referredBy, nowTs);
      const currentDirect = normalizeReferralBucket(baseWallet.directReferral);
      const currentProfitShare = normalizeReferralBucket(baseWallet.profitShare);
      const updatedDirect = applyWalletCredit(currentDirect, currency, commissionAmount);

      trx.set(
        referrerWalletRef,
        {
          userId: referredBy,
          directReferral: updatedDirect,
          profitShare: currentProfitShare,
          updatedAt: nowTs,
        },
        { merge: true }
      );

      trx.set(db.collection('referral_wallet_transactions').doc(wtxId), {
        userId: referredBy,
        walletType: 'direct_referral',
        kind: 'commission_credit',
        currency,
        amount: commissionAmount,
        status: 'completed',
        reference: wtxId,
        commissionId: commId,
        relatedUserId: subscriberUid,
        description: `Direct referral commission (${packageName})`,
        createdAt: nowTs,
      });
    }
  }

  if (referralSnap.exists) {
    const referralUpdate: Record<string, unknown> = {
      subscriptionStatus: 'active',
      selectedPackageId: packageId,
      selectedPackageName: packageName,
      updatedAt: nowTs,
    };
    if (credited && commissionAmount > 0) {
      const commField =
        currency === 'NGN'
          ? 'totalDirectCommissionNgn'
          : 'totalDirectCommissionUsd';
      referralUpdate[commField] = FieldValue.increment(commissionAmount);
    }
    trx.update(referralSnap.ref, referralUpdate);
  }

  return { credited, commissionAmount, referrerId: referredBy };
}

export async function processProfitShareForPerformance(params: {
  performanceRecordId: string;
  packageId: string;
  packageName: string;
  tradingDate: FirebaseFirestore.Timestamp;
  approvedItems: ReadonlyArray<{
    userId: string;
    investmentId: string;
    impact: number;
    currency: CurrencyCode;
  }>;
}): Promise<{ processed: number; totalNgn: number; totalUsd: number }> {
  const config = await getReferralConfig(db);
  if (
    !config.configured ||
    !config.enabled ||
    config.profitSharePercent === null ||
    config.profitSharePercent <= 0
  ) {
    return { processed: 0, totalNgn: 0, totalUsd: 0 };
  }

  const ratePercent = config.profitSharePercent;
  let processed = 0;
  let totalNgn = 0;
  let totalUsd = 0;

  for (const item of params.approvedItems) {
    // Zero or negative trading days NEVER generate positive profit-share commissions.
    if (!Number.isFinite(item.impact) || item.impact <= 0) {
      continue;
    }

    const commission = calculateCommissionAmount(item.impact, ratePercent);
    if (commission <= 0) {
      continue;
    }

    const commId = `ps_${params.performanceRecordId}_${item.investmentId}`;
    const wtxId = `refps_${params.performanceRecordId}_${item.investmentId}`;
    const commRef = db.collection('referral_commissions').doc(commId);
    const referralRef = db.collection('referrals').doc(item.userId);
    const userRef = db.collection('users').doc(item.userId);

    const credited = await db.runTransaction(async (trx) => {
      const [existingCommSnap, referralSnap, userSnap] = await Promise.all([
        trx.get(commRef),
        trx.get(referralRef),
        trx.get(userRef),
      ]);

      if (existingCommSnap.exists) {
        return false;
      }

      const referrerId = String(
        referralSnap.data()?.referrerId ?? userSnap.data()?.referredBy ?? ''
      ).trim();

      if (!referrerId || referrerId === item.userId) {
        return false;
      }

      const referrerWalletRef = db.collection('referral_wallets').doc(referrerId);
      const referrerWalletSnap = await trx.get(referrerWalletRef);

      const nowTs = Timestamp.now();
      const baseWallet = referrerWalletSnap.exists
        ? referrerWalletSnap.data()!
        : buildInitialReferralWallet(referrerId, nowTs);
      const currentDirect = normalizeReferralBucket(baseWallet.directReferral);
      const currentProfitShare = normalizeReferralBucket(baseWallet.profitShare);
      const updatedProfitShare = applyWalletCredit(
        currentProfitShare,
        item.currency,
        commission
      );

      trx.set(
        referrerWalletRef,
        {
          userId: referrerId,
          directReferral: currentDirect,
          profitShare: updatedProfitShare,
          updatedAt: nowTs,
        },
        { merge: true }
      );

      trx.set(commRef, {
        referrerId,
        referredUserId: item.userId,
        type: 'profit_share',
        entryKind: 'credit',
        status: 'credited',
        currency: item.currency,
        baseAmount: roundMoney(item.impact),
        ratePercent,
        commissionAmount: commission,
        sourceCollection: 'performance_records',
        sourceId: params.performanceRecordId,
        investmentId: item.investmentId,
        packageId: params.packageId,
        packageName: params.packageName,
        tradingDate: params.tradingDate,
        createdAt: nowTs,
      });

      trx.set(db.collection('referral_wallet_transactions').doc(wtxId), {
        userId: referrerId,
        walletType: 'profit_share',
        kind: 'commission_credit',
        currency: item.currency,
        amount: commission,
        status: 'completed',
        reference: wtxId,
        commissionId: commId,
        relatedUserId: item.userId,
        description: `Daily profit-share commission (${params.packageName})`,
        createdAt: nowTs,
      });

      if (referralSnap.exists) {
        const profitField =
          item.currency === 'NGN'
            ? 'totalEligibleProfitNgn'
            : 'totalEligibleProfitUsd';
        const commField =
          item.currency === 'NGN'
            ? 'totalProfitShareCommissionNgn'
            : 'totalProfitShareCommissionUsd';
        trx.update(referralRef, {
          [profitField]: FieldValue.increment(roundMoney(item.impact)),
          [commField]: FieldValue.increment(commission),
          updatedAt: nowTs,
        });
      }

      return true;
    });

    if (credited) {
      processed++;
      if (item.currency === 'NGN') {
        totalNgn = roundMoney(totalNgn + commission);
      } else {
        totalUsd = roundMoney(totalUsd + commission);
      }
    }
  }

  return { processed, totalNgn, totalUsd };
}

export async function processProfitShareRevision(params: {
  originalRecordId: string;
  revisionRecordId: string;
  packageId: string;
  packageName: string;
  tradingDate: FirebaseFirestore.Timestamp;
  revisedItems: ReadonlyArray<{
    userId: string;
    investmentId: string;
    oldImpact: number;
    newImpact: number;
    currency: CurrencyCode;
  }>;
}): Promise<{ adjusted: number }> {
  const config = await getReferralConfig(db);
  let adjusted = 0;

  for (const item of params.revisedItems) {
    const origCommId = `ps_${params.originalRecordId}_${item.investmentId}`;
    const revCommId = `ps_rev_${params.revisionRecordId}_${item.investmentId}`;
    const revWtxId = `refpsrev_${params.revisionRecordId}_${item.investmentId}`;

    const origCommRef = db.collection('referral_commissions').doc(origCommId);
    const revCommRef = db.collection('referral_commissions').doc(revCommId);
    const referralRef = db.collection('referrals').doc(item.userId);
    const userRef = db.collection('users').doc(item.userId);

    const didAdjust = await db.runTransaction(async (trx) => {
      const [origCommSnap, revCommSnap, referralSnap, userSnap] = await Promise.all([
        trx.get(origCommRef),
        trx.get(revCommRef),
        trx.get(referralRef),
        trx.get(userRef),
      ]);

      if (revCommSnap.exists) {
        return false;
      }

      const referrerId = String(
        origCommSnap.data()?.referrerId ??
          referralSnap.data()?.referrerId ??
          userSnap.data()?.referredBy ??
          ''
      ).trim();

      if (!referrerId || referrerId === item.userId) {
        return false;
      }

      const ratePercent = origCommSnap.exists
        ? Number(origCommSnap.data()?.ratePercent ?? 0)
        : config.configured && config.enabled && config.profitSharePercent !== null
        ? config.profitSharePercent
        : 0;

      if (!Number.isFinite(ratePercent) || ratePercent <= 0) {
        return false;
      }

      const { delta } = calculateProfitShareRevisionDelta(
        item.oldImpact,
        item.newImpact,
        ratePercent
      );

      if (delta === 0) {
        return false;
      }

      const referrerWalletRef = db.collection('referral_wallets').doc(referrerId);
      const referrerWalletSnap = await trx.get(referrerWalletRef);

      const nowTs = Timestamp.now();
      const baseWallet = referrerWalletSnap.exists
        ? referrerWalletSnap.data()!
        : buildInitialReferralWallet(referrerId, nowTs);
      const currentDirect = normalizeReferralBucket(baseWallet.directReferral);
      const currentProfitShare = normalizeReferralBucket(baseWallet.profitShare);

      let updatedProfitShare: ReferralWalletBucket;
      let shortfall = 0;

      if (delta > 0) {
        updatedProfitShare = applyWalletCredit(
          currentProfitShare,
          item.currency,
          delta
        );
      } else {
        const revResult = applyWalletReversal(
          currentProfitShare,
          item.currency,
          Math.abs(delta)
        );
        updatedProfitShare = revResult.bucket;
        shortfall = revResult.shortfall;
      }

      trx.set(
        referrerWalletRef,
        {
          userId: referrerId,
          directReferral: currentDirect,
          profitShare: updatedProfitShare,
          updatedAt: nowTs,
        },
        { merge: true }
      );

      const entryKind = delta > 0 ? 'adjustment' : 'reversal';
      trx.set(revCommRef, {
        referrerId,
        referredUserId: item.userId,
        type: 'profit_share',
        entryKind,
        status: delta > 0 ? 'credited' : 'reversed',
        currency: item.currency,
        baseAmount: roundMoney(
          Math.max(0, item.newImpact) - Math.max(0, item.oldImpact)
        ),
        ratePercent,
        commissionAmount: delta,
        shortfall,
        originalCommissionId: origCommId,
        sourceCollection: 'performance_records',
        sourceId: params.revisionRecordId,
        investmentId: item.investmentId,
        packageId: params.packageId,
        packageName: params.packageName,
        tradingDate: params.tradingDate,
        createdAt: nowTs,
      });

      trx.set(db.collection('referral_wallet_transactions').doc(revWtxId), {
        userId: referrerId,
        walletType: 'profit_share',
        kind: delta > 0 ? 'commission_adjustment' : 'commission_reversal',
        currency: item.currency,
        amount: delta,
        status: 'completed',
        reference: revWtxId,
        commissionId: revCommId,
        originalCommissionId: origCommId,
        relatedUserId: item.userId,
        shortfall,
        description: `Profit-share revision adjustment (${params.packageName})`,
        createdAt: nowTs,
      });

      if (referralSnap.exists) {
        const eligibleDelta = roundMoney(
          Math.max(0, item.newImpact) - Math.max(0, item.oldImpact)
        );
        const profitField =
          item.currency === 'NGN'
            ? 'totalEligibleProfitNgn'
            : 'totalEligibleProfitUsd';
        const commField =
          item.currency === 'NGN'
            ? 'totalProfitShareCommissionNgn'
            : 'totalProfitShareCommissionUsd';
        trx.update(referralRef, {
          [profitField]: FieldValue.increment(eligibleDelta),
          [commField]: FieldValue.increment(delta),
          updatedAt: nowTs,
        });
      }

      return true;
    });

    if (didAdjust) {
      adjusted++;
    }
  }

  return { adjusted };
}
