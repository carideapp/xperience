import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import { resendApiKey, resendFromEmail } from '../config/secrets';
import {
  roundMoney,
  writeActivityFeed,
  writeNotification,
} from '../utils/helpers';
import { buildTransactionalEmailHtml, sendResendEmailSafe } from '../notifications/resend';
import { requireAdminPermission, toIso, writeAdminAuditLog } from './rbac';
import {
  applyWalletPayoutComplete,
  applyWalletRejectionRefund,
  buildInitialReferralWallet,
  normalizeReferralBucket,
} from '../referrals/referralLogic';

type WithdrawalRecordType = 'profit' | 'capital' | 'direct_referral' | 'profit_share';

function normalizeWithdrawalType(raw: unknown): WithdrawalRecordType {
  if (
    raw === 'capital' ||
    raw === 'direct_referral' ||
    raw === 'profit_share'
  ) {
    return raw;
  }
  return 'profit';
}

export type WithdrawalAdminAction = 'under_review' | 'approve' | 'reject' | 'processing' | 'paid';

const ACTION_TO_STATUS: Record<WithdrawalAdminAction, string> = {
  under_review: 'under_review',
  approve: 'approved',
  reject: 'rejected',
  processing: 'processing',
  paid: 'paid',
};

const VALID_TRANSITIONS: Record<string, readonly string[]> = {
  requested: ['under_review', 'approved', 'rejected'],
  under_review: ['approved', 'rejected'],
  approved: ['processing', 'paid', 'rejected'],
  processing: ['paid', 'rejected'],
  paid: [],
  rejected: [],
};

export function resolveWithdrawalTransition(
  currentStatus: string,
  action: WithdrawalAdminAction
): string {
  const nextStatus = ACTION_TO_STATUS[action];
  if (!nextStatus) {
    throw new HttpsError('invalid-argument', 'Unsupported withdrawal action.');
  }
  const allowed = VALID_TRANSITIONS[currentStatus];
  if (!allowed || !allowed.includes(nextStatus)) {
    throw new HttpsError(
      'failed-precondition',
      `Cannot transition withdrawal from ${currentStatus} to ${nextStatus}.`
    );
  }
  return nextStatus;
}

export function computeWithdrawalRejectionRefund(params: {
  type: 'profit' | 'capital';
  currency: 'NGN' | 'USD';
  amount: number;
  pendingWithdrawals: number;
  eligibleProfit: number;
  allocatedCapital: number;
  eligibleCapitalRemaining?: number;
  initialCapital?: number;
}) {
  const nextPending = Math.max(0, roundMoney(params.pendingWithdrawals - params.amount));
  if (params.type === 'profit') {
    return {
      nextPendingWithdrawals: nextPending,
      nextEligibleProfit: roundMoney(params.eligibleProfit + params.amount),
      nextAllocatedCapital: params.allocatedCapital,
      nextEligibleCapitalRemaining: params.eligibleCapitalRemaining ?? null,
      nextInvestmentStatus: null as string | null,
    };
  }

  const currentRemaining = params.eligibleCapitalRemaining ?? 0;
  const nextRemaining = roundMoney(currentRemaining + params.amount);
  const initial = params.initialCapital ?? nextRemaining;
  return {
    nextPendingWithdrawals: nextPending,
    nextEligibleProfit: params.eligibleProfit,
    nextAllocatedCapital: roundMoney(params.allocatedCapital + params.amount),
    nextEligibleCapitalRemaining: nextRemaining,
    nextInvestmentStatus: nextRemaining >= initial ? 'active' : 'partiallyWithdrawn',
  };
}

async function getUserNamesMap(): Promise<Map<string, string>> {
  const usersSnap = await db.collection('users').get();
  const map = new Map<string, string>();
  for (const doc of usersSnap.docs) {
    const u = doc.data();
    const fullName = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim();
    map.set(doc.id, fullName || String(u.email ?? doc.id));
  }
  return map;
}

export const adminListInvestments = onCall(async (request) => {
  requireAdminPermission(request, 'view_investments');
  const params = (request.data ?? {}) as {
    status?: string;
    packageId?: string;
    currency?: string;
  };

  const [invSnap, userNames] = await Promise.all([
    db.collection('investments').orderBy('createdAt', 'desc').get(),
    getUserNamesMap(),
  ]);

  const items = invSnap.docs
    .map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        reference: String(d.reference ?? doc.id),
        userId: String(d.userId ?? ''),
        investorName: userNames.get(String(d.userId ?? '')) ?? undefined,
        packageId: String(d.packageId ?? ''),
        packageName: String(d.packageName ?? d.packageId ?? ''),
        currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
        initialCapital: Number(d.initialCapital ?? 0),
        currentEquity: Number(d.currentEquity ?? 0),
        reportedProfitLoss: Number(d.reportedProfitLoss ?? 0),
        eligibleCapitalRemaining: Number(d.eligibleCapitalRemaining ?? 0),
        durationMonths: Number(d.durationMonths ?? 0),
        startDate: toIso(d.startDate),
        maturityDate: toIso(d.maturityDate),
        status: String(d.status ?? ''),
      };
    })
    .filter((item) => {
      if (params.status && item.status !== params.status) return false;
      if (params.packageId && item.packageId !== params.packageId) return false;
      if (params.currency && item.currency !== params.currency.toUpperCase()) return false;
      return true;
    });

  return { items };
});

export const adminListTransactions = onCall(async (request) => {
  requireAdminPermission(request, 'view_finance');
  const params = (request.data ?? {}) as {
    currency?: string;
    type?: string;
    status?: string;
  };

  const snap = await db.collection('wallet_transactions').orderBy('createdAt', 'desc').limit(500).get();
  const items = snap.docs
    .map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        userId: String(d.userId ?? ''),
        reference: String(d.reference ?? doc.id),
        type: String(d.type ?? ''),
        currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
        amount: Number(d.amount ?? 0),
        status: String(d.status ?? ''),
        createdAt: toIso(d.createdAt),
        description: String(d.description ?? ''),
        paymentProvider: (d.paymentProvider as string | null) ?? null,
        paymentMethod: (d.paymentMethod as string | null) ?? null,
      };
    })
    .filter((item) => {
      if (params.currency && item.currency !== params.currency.toUpperCase()) return false;
      if (params.type && item.type !== params.type) return false;
      if (params.status && item.status !== params.status) return false;
      return true;
    });

  return { items };
});

export const adminListDeposits = onCall(async (request) => {
  requireAdminPermission(request, 'view_finance');
  const params = (request.data ?? {}) as { status?: string; currency?: string };

  const snap = await db
    .collection('wallet_transactions')
    .where('type', '==', 'deposit')
    .orderBy('createdAt', 'desc')
    .limit(500)
    .get();

  const items = snap.docs
    .map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        userId: String(d.userId ?? ''),
        reference: String(d.reference ?? doc.id),
        type: String(d.type ?? 'deposit'),
        currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
        amount: Number(d.amount ?? 0),
        status: String(d.status ?? ''),
        createdAt: toIso(d.createdAt),
        description: String(d.description ?? ''),
        paymentProvider: (d.paymentProvider as string | null) ?? null,
        paymentMethod: (d.paymentMethod as string | null) ?? null,
      };
    })
    .filter((item) => {
      if (params.status && item.status !== params.status) return false;
      if (params.currency && item.currency !== params.currency.toUpperCase()) return false;
      return true;
    });

  return { items };
});

export const adminListWithdrawals = onCall(async (request) => {
  requireAdminPermission(request, 'manage_withdrawals');
  const params = (request.data ?? {}) as {
    status?: string;
    type?: string;
    currency?: string;
    fromDate?: string;
    toDate?: string;
  };

  const fromMs = params.fromDate ? Date.parse(params.fromDate) : Number.NaN;
  const toMs = params.toDate ? Date.parse(params.toDate) : Number.NaN;

  const [wdSnap, userNames] = await Promise.all([
    db.collection('withdrawals').orderBy('requestedAt', 'desc').get(),
    getUserNamesMap(),
  ]);

  const bankIds = new Set<string>();
  for (const doc of wdSnap.docs) {
    const bankAccountId = doc.data().bankAccountId;
    if (typeof bankAccountId === 'string' && bankAccountId.trim().length > 0) {
      bankIds.add(bankAccountId.trim());
    }
  }

  const bankDetailsMap = new Map<
    string,
    { bankName: string; accountNumber: string; accountName: string; bankCode: string }
  >();

  if (bankIds.size > 0) {
    const refs = Array.from(bankIds).map((id) => db.collection('bank_accounts').doc(id));
    const bankSnaps = await db.getAll(...refs);
    for (const snap of bankSnaps) {
      if (!snap.exists) continue;
      const b = snap.data()!;
      bankDetailsMap.set(snap.id, {
        bankName: String(b.bankName ?? ''),
        accountNumber: String(b.accountNumber ?? ''),
        accountName: String(b.accountName ?? ''),
        bankCode: String(b.bankCode ?? ''),
      });
    }
  }

  const items = wdSnap.docs
    .map((doc) => {
      const d = doc.data();
      const bankAccountId =
        typeof d.bankAccountId === 'string' ? d.bankAccountId.trim() : '';
      return {
        id: doc.id,
        reference: String(d.reference ?? doc.id),
        userId: String(d.userId ?? ''),
        investorName: userNames.get(String(d.userId ?? '')) ?? undefined,
        type: normalizeWithdrawalType(d.type),
        currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
        amount: Number(d.amount ?? 0),
        status: String(d.status ?? ''),
        destinationSummary: String(d.destinationSummary ?? ''),
        bankDetails: bankAccountId ? bankDetailsMap.get(bankAccountId) ?? null : null,
        requestedAt: toIso(d.requestedAt),
        paidAt: toIso(d.paidAt),
        rejectionReason: (d.rejectionReason as string | null) ?? null,
        investmentId: (d.investmentId as string | null) ?? null,
      };
    })
    .filter((item) => {
      if (params.status && item.status !== params.status) return false;
      if (params.type && item.type !== params.type) return false;
      if (params.currency && item.currency !== params.currency.toUpperCase()) return false;
      if (!Number.isNaN(fromMs) && item.requestedAt) {
        if (Date.parse(item.requestedAt) < fromMs) return false;
      }
      if (!Number.isNaN(toMs) && item.requestedAt) {
        if (Date.parse(item.requestedAt) > toMs) return false;
      }
      return true;
    });

  return { items };
});

export const adminProcessWithdrawal = onCall(
  { secrets: [resendApiKey, resendFromEmail] },
  async (request) => {
    const { uid: actorUid, role: actorRole } = requireAdminPermission(
      request,
      'manage_withdrawals'
    );
    const data = (request.data ?? {}) as {
      withdrawalId?: string;
      action?: WithdrawalAdminAction;
      reason?: string;
      payoutReference?: string;
    };

    const withdrawalId = data.withdrawalId?.trim() ?? '';
    const action = data.action;
    const reason = data.reason?.trim() ?? '';
    const payoutReference = data.payoutReference?.trim() ?? '';

    if (!withdrawalId) {
      throw new HttpsError('invalid-argument', 'withdrawalId is required.');
    }
    if (!action) {
      throw new HttpsError('invalid-argument', 'action is required.');
    }
    if (action === 'reject' && !reason) {
      throw new HttpsError('invalid-argument', 'A rejection reason is required.');
    }

    const wdRef = db.collection('withdrawals').doc(withdrawalId);
    const nowTs = Timestamp.now();

    const outcome = await db.runTransaction(async (trx) => {
      const wdSnap = await trx.get(wdRef);
      if (!wdSnap.exists) {
        throw new HttpsError('not-found', 'Withdrawal record not found.');
      }

      const wd = wdSnap.data()!;
      const currentStatus = String(wd.status ?? '');
      const nextStatus = resolveWithdrawalTransition(currentStatus, action);

      const userId = String(wd.userId ?? '');
      const reference = String(wd.reference ?? withdrawalId);
      const currency = (String(wd.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD';
      const withdrawalType = normalizeWithdrawalType(wd.type);
      const isReferralWithdrawal =
        withdrawalType === 'direct_referral' || withdrawalType === 'profit_share';
      const amount = roundMoney(Number(wd.amount ?? 0));
      const destinationSummary = String(wd.destinationSummary ?? '');

      const walletRef = db.collection('wallets').doc(userId);
      const referralWalletRef = db.collection('referral_wallets').doc(userId);
      const txRef = db.collection('wallet_transactions').doc(reference);

      const [walletSnap, txSnap, referralWalletSnap] = await Promise.all([
        isReferralWithdrawal ? Promise.resolve(null) : trx.get(walletRef),
        trx.get(txRef),
        isReferralWithdrawal ? trx.get(referralWalletRef) : Promise.resolve(null),
      ]);

      let invRef: FirebaseFirestore.DocumentReference | null = null;
      let invSnap: FirebaseFirestore.DocumentSnapshot | null = null;
      if (nextStatus === 'rejected' && withdrawalType === 'capital' && wd.investmentId) {
        invRef = db.collection('investments').doc(String(wd.investmentId));
        invSnap = await trx.get(invRef);
      }

      const existingTimeline = Array.isArray(wd.statusTimeline) ? wd.statusTimeline : [];
      const timelineNote =
        nextStatus === 'rejected'
          ? `Rejected: ${reason}`
          : nextStatus === 'paid'
          ? `Paid${payoutReference ? ` (${payoutReference})` : ''}`
          : `Status updated to ${nextStatus}`;

      const wdUpdate: Record<string, unknown> = {
        status: nextStatus,
        updatedAt: nowTs,
        statusTimeline: [
          ...existingTimeline,
          {
            status: nextStatus,
            timestamp: nowTs,
            note: timelineNote,
            actorId: actorUid,
          },
        ],
      };

      if (nextStatus === 'rejected') {
        wdUpdate.rejectionReason = reason;
      }
      if (nextStatus === 'paid') {
        wdUpdate.paidAt = nowTs;
        wdUpdate.payoutReference = payoutReference || reference;
      }

      trx.update(wdRef, wdUpdate);

      if (isReferralWithdrawal) {
        const bucketKey =
          withdrawalType === 'direct_referral' ? 'directReferral' : 'profitShare';
        const baseRefWallet =
          referralWalletSnap && referralWalletSnap.exists
            ? referralWalletSnap.data()!
            : buildInitialReferralWallet(userId, nowTs);
        const currentDirect = normalizeReferralBucket(baseRefWallet.directReferral);
        const currentProfitShare = normalizeReferralBucket(baseRefWallet.profitShare);
        const targetBucket =
          bucketKey === 'directReferral' ? currentDirect : currentProfitShare;

        if (nextStatus === 'rejected') {
          const refundedBucket = applyWalletRejectionRefund(targetBucket, currency, amount);
          trx.set(
            referralWalletRef,
            {
              userId,
              directReferral:
                bucketKey === 'directReferral' ? refundedBucket : currentDirect,
              profitShare:
                bucketKey === 'profitShare' ? refundedBucket : currentProfitShare,
              updatedAt: nowTs,
            },
            { merge: true }
          );

          if (txSnap.exists) {
            trx.update(txRef, { status: 'failed', updatedAt: nowTs });
          }

          trx.set(
            db.collection('referral_wallet_transactions').doc(`${reference}_refunded`),
            {
              userId,
              walletType: withdrawalType,
              kind: 'withdrawal_refunded',
              currency,
              amount,
              status: 'failed',
              reference: `${reference}_refunded`,
              withdrawalId,
              reason,
              description: `Withdrawal rejected & refunded (${reason})`,
              createdAt: nowTs,
            }
          );
        } else if (nextStatus === 'paid') {
          const paidBucket = applyWalletPayoutComplete(targetBucket, currency, amount);
          trx.set(
            referralWalletRef,
            {
              userId,
              directReferral:
                bucketKey === 'directReferral' ? paidBucket : currentDirect,
              profitShare:
                bucketKey === 'profitShare' ? paidBucket : currentProfitShare,
              updatedAt: nowTs,
            },
            { merge: true }
          );

          if (txSnap.exists) {
            trx.update(txRef, {
              status: 'successful',
              updatedAt: nowTs,
            });
          }

          trx.set(
            db.collection('referral_wallet_transactions').doc(`${reference}_paid`),
            {
              userId,
              walletType: withdrawalType,
              kind: 'withdrawal_paid',
              currency,
              amount,
              status: 'completed',
              reference: `${reference}_paid`,
              withdrawalId,
              payoutReference: payoutReference || reference,
              description: `Withdrawal paid to ${destinationSummary}`,
              createdAt: nowTs,
            }
          );
        }
      } else {
        const pendingField = currency === 'NGN' ? 'pendingWithdrawalsNgn' : 'pendingWithdrawalsUsd';
        const eligibleField = currency === 'NGN' ? 'eligibleProfitNgn' : 'eligibleProfitUsd';
        const allocatedField = currency === 'NGN' ? 'allocatedCapitalNgn' : 'allocatedCapitalUsd';

        if (nextStatus === 'rejected') {
          const w = walletSnap && walletSnap.exists ? walletSnap.data()! : {};
          const inv = invSnap?.exists ? invSnap.data()! : null;
          const refund = computeWithdrawalRejectionRefund({
            type: withdrawalType,
            currency,
            amount,
            pendingWithdrawals: Number(w[pendingField] ?? 0),
            eligibleProfit: Number(w[eligibleField] ?? 0),
            allocatedCapital: Number(w[allocatedField] ?? 0),
            eligibleCapitalRemaining: inv ? Number(inv.eligibleCapitalRemaining ?? 0) : undefined,
            initialCapital: inv ? Number(inv.initialCapital ?? 0) : undefined,
          });

          const walletUpdate: Record<string, unknown> = {
            [pendingField]: refund.nextPendingWithdrawals,
            updatedAt: nowTs,
          };
          if (withdrawalType === 'profit') {
            walletUpdate[eligibleField] = refund.nextEligibleProfit;
          } else {
            walletUpdate[allocatedField] = refund.nextAllocatedCapital;
            if (invRef && inv && refund.nextEligibleCapitalRemaining !== null) {
              trx.update(invRef, {
                eligibleCapitalRemaining: refund.nextEligibleCapitalRemaining,
                status: refund.nextInvestmentStatus,
                updatedAt: nowTs,
              });
            }
          }
          trx.set(walletRef, walletUpdate, { merge: true });

          if (txSnap.exists) {
            trx.update(txRef, { status: 'failed', updatedAt: nowTs });
          }
        } else if (nextStatus === 'paid') {
          trx.set(
            walletRef,
            {
              [pendingField]: FieldValue.increment(-amount),
              updatedAt: nowTs,
            },
            { merge: true }
          );
          if (txSnap.exists) {
            trx.update(txRef, {
              status: 'successful',
              updatedAt: nowTs,
            });
          }
        }
      }

      return {
        userId,
        reference,
        currency,
        withdrawalType,
        amount,
        destinationSummary,
        nextStatus,
      };
    });

    const amountLabel = `${outcome.currency} ${outcome.amount.toLocaleString('en-US', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    })}`;

    const sideEffects: Promise<unknown>[] = [
      writeNotification({
        userId: outcome.userId,
        title: `Withdrawal ${outcome.nextStatus.replace('_', ' ')}`,
        body:
          outcome.nextStatus === 'rejected'
            ? `Your ${outcome.withdrawalType} withdrawal of ${amountLabel} was rejected: ${reason}`
            : outcome.nextStatus === 'paid'
            ? `Your ${outcome.withdrawalType} withdrawal of ${amountLabel} has been paid.`
            : `Your ${outcome.withdrawalType} withdrawal of ${amountLabel} is now ${outcome.nextStatus.replace('_', ' ')}.`,
        category: 'financial',
        relatedRoute: '/withdrawals',
        relatedId: withdrawalId,
      }),
      writeAdminAuditLog({
        actorId: actorUid,
        actorRole,
        action: `withdrawal_${outcome.nextStatus}`,
        targetCollection: 'withdrawals',
        targetId: withdrawalId,
        reason: reason || null,
        metadata: {
          reference: outcome.reference,
          currency: outcome.currency,
          amount: outcome.amount,
          payoutReference: payoutReference || null,
        },
      }),
    ];

    if (outcome.nextStatus === 'paid' || outcome.nextStatus === 'rejected') {
      sideEffects.push(
        writeActivityFeed({
          userId: outcome.userId,
          title:
            outcome.nextStatus === 'paid' ? 'Withdrawal Paid' : 'Withdrawal Rejected & Refunded',
          subtitle: outcome.destinationSummary,
          category: 'withdrawal',
          amountLabel,
          relatedId: withdrawalId,
        })
      );
    }

    await Promise.all(sideEffects);

    if (outcome.nextStatus === 'paid' || outcome.nextStatus === 'rejected') {
      const userSnap = await db.collection('users').doc(outcome.userId).get();
      const email = userSnap.data()?.email as string | undefined;
      const firstName = (userSnap.data()?.firstName as string | undefined) ?? 'Investor';
      if (email) {
        await sendResendEmailSafe({
          to: email,
          subject:
            outcome.nextStatus === 'paid'
              ? 'XperienceFx Withdrawal Paid'
              : 'XperienceFx Withdrawal Rejected',
          html: buildTransactionalEmailHtml({
            heading:
              outcome.nextStatus === 'paid'
                ? 'Withdrawal Completed'
                : 'Withdrawal Request Rejected',
            greeting: `Hello ${firstName},`,
            bodyLines:
              outcome.nextStatus === 'paid'
                ? ['Your withdrawal has been processed and marked as paid.']
                : [
                    'Your withdrawal request was rejected and the funds have been returned to your eligible balance.',
                    `Reason: ${reason}`,
                  ],
            details: [
              { label: 'Reference', value: outcome.reference },
              { label: 'Amount', value: amountLabel },
              { label: 'Destination', value: outcome.destinationSummary },
            ],
          }),
        });
      }
    }

    return { ok: true as const, status: outcome.nextStatus };
  }
);

export const adminListPerformanceRecords = onCall(async (request) => {
  requireAdminPermission(request, 'submit_performance');
  const params = (request.data ?? {}) as { packageId?: string; status?: string };

  const snap = await db.collection('performance_records').orderBy('createdAt', 'desc').get();
  const items = snap.docs
    .map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        tradingDate: toIso(d.tradingDate),
        packageId: String(d.packageId ?? ''),
        packageName: String(d.packageName ?? d.packageId ?? ''),
        dailyPercentage: Number(d.dailyPercentage ?? 0),
        status: String(d.status ?? ''),
        notes: (d.notes as string | null) ?? null,
        submittedBy: (d.submittedBy as string | null) ?? null,
        approvedBy: (d.approvedBy as string | null) ?? null,
        revisionOf: (d.revisionOf as string | null) ?? null,
        createdAt: toIso(d.createdAt),
      };
    })
    .filter((item) => {
      if (params.packageId && item.packageId !== params.packageId) return false;
      if (params.status && item.status !== params.status) return false;
      return true;
    });

  return { items };
});
