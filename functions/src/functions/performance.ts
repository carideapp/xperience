import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import {
  CurrencyCode,
  normalizeCurrency,
  requireAdminRole,
  roundMoney,
  writeActivityFeed,
  writeAuditLog,
  writeNotification,
} from '../utils/helpers';
import { BatchOp, commitInChunks } from '../referrals/referralLogic';
import {
  processProfitShareForPerformance,
  processProfitShareRevision,
} from '../referrals/referralService';

const PERFORMANCE_ROLES = ['super_admin', 'investment_manager'] as const;

export function calculateInvestorImpact(currentEquity: number, dailyPercentage: number): number {
  return roundMoney(currentEquity * (dailyPercentage / 100));
}

export const submitDailyPerformance = onCall(async (request) => {
  const { uid, role } = requireAdminRole(request, PERFORMANCE_ROLES);
  const data = (request.data ?? {}) as {
    packageId?: string;
    tradingDate?: string;
    dailyPercentage?: number;
    notes?: string;
  };

  const packageId = data.packageId?.trim();
  const dailyPercentage = Number(data.dailyPercentage);
  if (!packageId || !Number.isFinite(dailyPercentage) || dailyPercentage < -100 || dailyPercentage > 100) {
    throw new HttpsError('invalid-argument', 'Valid packageId and dailyPercentage are required.');
  }

  const tradingDate = data.tradingDate ? new Date(data.tradingDate) : new Date();
  if (Number.isNaN(tradingDate.getTime())) {
    throw new HttpsError('invalid-argument', 'Invalid tradingDate.');
  }

  const pkgSnap = await db.collection('packages').doc(packageId).get();
  if (!pkgSnap.exists) {
    throw new HttpsError('not-found', 'Package not found.');
  }
  const packageName = String(pkgSnap.data()!.name ?? packageId);

  const recRef = db.collection('performance_records').doc();
  await recRef.set({
    tradingDate: Timestamp.fromDate(tradingDate),
    packageId,
    packageName,
    dailyPercentage,
    status: 'pending_approval',
    notes: data.notes?.trim() ?? null,
    submittedBy: uid,
    approvedBy: null,
    revisionOf: null,
    createdAt: Timestamp.now(),
  });

  await writeAuditLog({
    actorId: uid,
    actorRole: role,
    action: 'performance_submitted',
    targetCollection: 'performance_records',
    targetId: recRef.id,
    metadata: { packageId, dailyPercentage, tradingDate: tradingDate.toISOString() },
  });

  return { id: recRef.id, status: 'pending_approval' };
});

export const approveDailyPerformance = onCall(async (request) => {
  const { uid, role } = requireAdminRole(request, PERFORMANCE_ROLES);
  const data = (request.data ?? {}) as { recordId?: string };
  const recordId = data.recordId?.trim();
  if (!recordId) {
    throw new HttpsError('invalid-argument', 'recordId is required.');
  }

  const recRef = db.collection('performance_records').doc(recordId);
  const recSnap = await recRef.get();
  if (!recSnap.exists) {
    throw new HttpsError('not-found', 'Performance record not found.');
  }
  const rec = recSnap.data()!;
  if (rec.status !== 'pending_approval') {
    throw new HttpsError('failed-precondition', 'Only pending performance records can be approved.');
  }

  const packageId = String(rec.packageId);
  const packageName = String(rec.packageName ?? packageId);
  const dailyPercentage = Number(rec.dailyPercentage);
  const tradingDate = rec.tradingDate as FirebaseFirestore.Timestamp;
  const notes = (rec.notes as string | null) ?? null;

  const activeInvestments = await db
    .collection('investments')
    .where('packageId', '==', packageId)
    .where('status', '==', 'active')
    .get();

  const nowTs = Timestamp.now();
  const ops: BatchOp[] = [];

  ops.push({
    type: 'update',
    ref: recRef,
    data: {
      status: 'approved',
      approvedBy: uid,
      approvedAt: nowTs,
    },
  });

  const affectedUsers = new Set<string>();
  const approvedItems: Array<{
    userId: string;
    investmentId: string;
    impact: number;
    currency: CurrencyCode;
  }> = [];

  for (const invDoc of activeInvestments.docs) {
    const inv = invDoc.data();
    const userId = String(inv.userId);
    const currency = normalizeCurrency(inv.currency);
    const currentEquity = Number(inv.currentEquity ?? 0);
    const impact = calculateInvestorImpact(currentEquity, dailyPercentage);

    affectedUsers.add(userId);
    approvedItems.push({
      userId,
      investmentId: invDoc.id,
      impact,
      currency,
    });

    const invPerfRef = db.collection('investor_performance').doc();
    ops.push({
      type: 'set',
      ref: invPerfRef,
      data: {
        userId,
        investmentId: invDoc.id,
        investmentReference: inv.reference,
        performanceRecordId: recordId,
        packageId,
        packageName,
        tradingDate,
        dailyPercentage,
        investmentImpactAmount: impact,
        currency,
        status: 'approved',
        notes,
        createdAt: nowTs,
      },
    });

    ops.push({
      type: 'update',
      ref: invDoc.ref,
      data: {
        currentEquity: FieldValue.increment(impact),
        reportedProfitLoss: FieldValue.increment(impact),
        updatedAt: nowTs,
      },
    });

    const walletRef = db.collection('wallets').doc(userId);
    const equityField = currency === 'NGN' ? 'currentEquityNgn' : 'currentEquityUsd';
    const plField = currency === 'NGN' ? 'reportedProfitLossNgn' : 'reportedProfitLossUsd';
    const eligibleField = currency === 'NGN' ? 'eligibleProfitNgn' : 'eligibleProfitUsd';

    const walletUpdate: Record<string, unknown> = {
      [equityField]: FieldValue.increment(impact),
      [plField]: FieldValue.increment(impact),
      updatedAt: nowTs,
    };
    if (impact > 0) {
      walletUpdate[eligibleField] = FieldValue.increment(impact);
    }
    ops.push({
      type: 'set',
      ref: walletRef,
      data: walletUpdate,
      options: { merge: true },
    });
  }

  await commitInChunks(db, ops);

  // Company-funded referral profit-share credit (never deducts from investor profit/wallet).
  const profitShareSummary = await processProfitShareForPerformance({
    performanceRecordId: recordId,
    packageId,
    packageName,
    tradingDate,
    approvedItems,
  });

  await Promise.all([
    ...Array.from(affectedUsers).map((userId) =>
      Promise.all([
        writeNotification({
          userId,
          title: 'Daily Performance Update',
          body: `${packageName} recorded ${dailyPercentage >= 0 ? '+' : ''}${dailyPercentage.toFixed(2)}% for the trading session.`,
          category: 'investment',
          relatedRoute: '/performance',
          relatedId: recordId,
        }),
        writeActivityFeed({
          userId,
          title: 'Trading Performance Recorded',
          subtitle: `${packageName} · ${dailyPercentage >= 0 ? '+' : ''}${dailyPercentage.toFixed(2)}%`,
          category: 'performance',
          relatedId: recordId,
        }),
      ])
    ),
    writeAuditLog({
      actorId: uid,
      actorRole: role,
      action: 'performance_approved',
      targetCollection: 'performance_records',
      targetId: recordId,
      metadata: {
        packageId,
        dailyPercentage,
        investmentsCount: activeInvestments.size,
        profitShareProcessed: profitShareSummary.processed,
      },
    }),
  ]);

  return {
    approved: true,
    investmentsUpdated: activeInvestments.size,
    profitShareProcessed: profitShareSummary.processed,
  };
});

export const reviseDailyPerformance = onCall(async (request) => {
  const { uid, role } = requireAdminRole(request, PERFORMANCE_ROLES);
  const data = (request.data ?? {}) as {
    recordId?: string;
    newDailyPercentage?: number;
    notes?: string;
  };

  const recordId = data.recordId?.trim();
  const newDailyPercentage = Number(data.newDailyPercentage);
  if (!recordId || !Number.isFinite(newDailyPercentage) || newDailyPercentage < -100 || newDailyPercentage > 100) {
    throw new HttpsError('invalid-argument', 'Valid recordId and newDailyPercentage are required.');
  }

  const origRef = db.collection('performance_records').doc(recordId);
  const origSnap = await origRef.get();
  if (!origSnap.exists) {
    throw new HttpsError('not-found', 'Original performance record not found.');
  }
  const orig = origSnap.data()!;
  if (orig.status !== 'approved' && orig.status !== 'revised') {
    throw new HttpsError('failed-precondition', 'Only approved records can be revised.');
  }

  const oldPercentage = Number(orig.dailyPercentage);
  const deltaPercentage = roundMoney(newDailyPercentage - oldPercentage);
  const packageId = String(orig.packageId);
  const packageName = String(orig.packageName ?? packageId);
  const tradingDate = orig.tradingDate as FirebaseFirestore.Timestamp;
  const nowTs = Timestamp.now();

  // Immutable revision: create a new performance_records document referencing the original.
  const revisionRef = db.collection('performance_records').doc();
  const priorImpacts = await db
    .collection('investor_performance')
    .where('performanceRecordId', '==', recordId)
    .get();

  const ops: BatchOp[] = [];
  ops.push({
    type: 'set',
    ref: revisionRef,
    data: {
      tradingDate,
      packageId,
      packageName,
      dailyPercentage: newDailyPercentage,
      status: 'revised',
      notes: data.notes?.trim() ?? `Revision of ${recordId}`,
      submittedBy: uid,
      approvedBy: uid,
      revisionOf: recordId,
      createdAt: nowTs,
    },
  });

  const revisedItems: Array<{
    userId: string;
    investmentId: string;
    oldImpact: number;
    newImpact: number;
    currency: CurrencyCode;
  }> = [];

  for (const impactDoc of priorImpacts.docs) {
    const imp = impactDoc.data();
    const userId = String(imp.userId);
    const investmentId = String(imp.investmentId);
    const currency = normalizeCurrency(imp.currency);
    const oldImpact = Number(imp.investmentImpactAmount ?? 0);
    const baseEquity =
      oldPercentage !== 0 ? oldImpact / (oldPercentage / 100) : 0;
    const newImpact = calculateInvestorImpact(baseEquity, newDailyPercentage);
    const deltaImpact = roundMoney(newImpact - oldImpact);

    revisedItems.push({
      userId,
      investmentId,
      oldImpact,
      newImpact,
      currency,
    });

    const revImpactRef = db.collection('investor_performance').doc();
    ops.push({
      type: 'set',
      ref: revImpactRef,
      data: {
        userId,
        investmentId,
        investmentReference: imp.investmentReference,
        performanceRecordId: revisionRef.id,
        revisionOfRecordId: recordId,
        packageId,
        packageName,
        tradingDate,
        dailyPercentage: newDailyPercentage,
        investmentImpactAmount: deltaImpact,
        currency,
        status: 'revised',
        notes: data.notes?.trim() ?? null,
        createdAt: nowTs,
      },
    });

    if (deltaImpact !== 0) {
      ops.push({
        type: 'update',
        ref: db.collection('investments').doc(investmentId),
        data: {
          currentEquity: FieldValue.increment(deltaImpact),
          reportedProfitLoss: FieldValue.increment(deltaImpact),
          updatedAt: nowTs,
        },
      });

      const equityField = currency === 'NGN' ? 'currentEquityNgn' : 'currentEquityUsd';
      const plField = currency === 'NGN' ? 'reportedProfitLossNgn' : 'reportedProfitLossUsd';
      ops.push({
        type: 'set',
        ref: db.collection('wallets').doc(userId),
        data: {
          [equityField]: FieldValue.increment(deltaImpact),
          [plField]: FieldValue.increment(deltaImpact),
          updatedAt: nowTs,
        },
        options: { merge: true },
      });
    }
  }

  await commitInChunks(db, ops);

  await processProfitShareRevision({
    originalRecordId: recordId,
    revisionRecordId: revisionRef.id,
    packageId,
    packageName,
    tradingDate,
    revisedItems,
  });

  await writeAuditLog({
    actorId: uid,
    actorRole: role,
    action: 'performance_revised',
    targetCollection: 'performance_records',
    targetId: revisionRef.id,
    metadata: { revisionOf: recordId, oldPercentage, newDailyPercentage, deltaPercentage },
  });

  return { id: revisionRef.id, status: 'revised' };
});
