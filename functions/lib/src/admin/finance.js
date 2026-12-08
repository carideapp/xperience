"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminListPerformanceRecords = exports.adminProcessWithdrawal = exports.adminListWithdrawals = exports.adminListDeposits = exports.adminListTransactions = exports.adminListInvestments = void 0;
exports.resolveWithdrawalTransition = resolveWithdrawalTransition;
exports.computeWithdrawalRejectionRefund = computeWithdrawalRejectionRefund;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
const rbac_1 = require("./rbac");
const referralLogic_1 = require("../referrals/referralLogic");
function normalizeWithdrawalType(raw) {
    if (raw === 'capital' ||
        raw === 'direct_referral' ||
        raw === 'profit_share') {
        return raw;
    }
    return 'profit';
}
const ACTION_TO_STATUS = {
    under_review: 'under_review',
    approve: 'approved',
    reject: 'rejected',
    processing: 'processing',
    paid: 'paid',
};
const VALID_TRANSITIONS = {
    requested: ['under_review', 'approved', 'rejected'],
    under_review: ['approved', 'rejected'],
    approved: ['processing', 'paid', 'rejected'],
    processing: ['paid', 'rejected'],
    paid: [],
    rejected: [],
};
function resolveWithdrawalTransition(currentStatus, action) {
    const nextStatus = ACTION_TO_STATUS[action];
    if (!nextStatus) {
        throw new https_1.HttpsError('invalid-argument', 'Unsupported withdrawal action.');
    }
    const allowed = VALID_TRANSITIONS[currentStatus];
    if (!allowed || !allowed.includes(nextStatus)) {
        throw new https_1.HttpsError('failed-precondition', `Cannot transition withdrawal from ${currentStatus} to ${nextStatus}.`);
    }
    return nextStatus;
}
function computeWithdrawalRejectionRefund(params) {
    const nextPending = Math.max(0, (0, helpers_1.roundMoney)(params.pendingWithdrawals - params.amount));
    if (params.type === 'profit') {
        return {
            nextPendingWithdrawals: nextPending,
            nextEligibleProfit: (0, helpers_1.roundMoney)(params.eligibleProfit + params.amount),
            nextAllocatedCapital: params.allocatedCapital,
            nextEligibleCapitalRemaining: params.eligibleCapitalRemaining ?? null,
            nextInvestmentStatus: null,
        };
    }
    const currentRemaining = params.eligibleCapitalRemaining ?? 0;
    const nextRemaining = (0, helpers_1.roundMoney)(currentRemaining + params.amount);
    const initial = params.initialCapital ?? nextRemaining;
    return {
        nextPendingWithdrawals: nextPending,
        nextEligibleProfit: params.eligibleProfit,
        nextAllocatedCapital: (0, helpers_1.roundMoney)(params.allocatedCapital + params.amount),
        nextEligibleCapitalRemaining: nextRemaining,
        nextInvestmentStatus: nextRemaining >= initial ? 'active' : 'partiallyWithdrawn',
    };
}
async function getUserNamesMap() {
    const usersSnap = await firebase_1.db.collection('users').get();
    const map = new Map();
    for (const doc of usersSnap.docs) {
        const u = doc.data();
        const fullName = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim();
        map.set(doc.id, fullName || String(u.email ?? doc.id));
    }
    return map;
}
exports.adminListInvestments = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_investments');
    const params = (request.data ?? {});
    const [invSnap, userNames] = await Promise.all([
        firebase_1.db.collection('investments').orderBy('createdAt', 'desc').get(),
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
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            initialCapital: Number(d.initialCapital ?? 0),
            currentEquity: Number(d.currentEquity ?? 0),
            reportedProfitLoss: Number(d.reportedProfitLoss ?? 0),
            eligibleCapitalRemaining: Number(d.eligibleCapitalRemaining ?? 0),
            durationMonths: Number(d.durationMonths ?? 0),
            startDate: (0, rbac_1.toIso)(d.startDate),
            maturityDate: (0, rbac_1.toIso)(d.maturityDate),
            status: String(d.status ?? ''),
        };
    })
        .filter((item) => {
        if (params.status && item.status !== params.status)
            return false;
        if (params.packageId && item.packageId !== params.packageId)
            return false;
        if (params.currency && item.currency !== params.currency.toUpperCase())
            return false;
        return true;
    });
    return { items };
});
exports.adminListTransactions = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_finance');
    const params = (request.data ?? {});
    const snap = await firebase_1.db.collection('wallet_transactions').orderBy('createdAt', 'desc').limit(500).get();
    const items = snap.docs
        .map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            userId: String(d.userId ?? ''),
            reference: String(d.reference ?? doc.id),
            type: String(d.type ?? ''),
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            amount: Number(d.amount ?? 0),
            status: String(d.status ?? ''),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
            description: String(d.description ?? ''),
            paymentProvider: d.paymentProvider ?? null,
            paymentMethod: d.paymentMethod ?? null,
        };
    })
        .filter((item) => {
        if (params.currency && item.currency !== params.currency.toUpperCase())
            return false;
        if (params.type && item.type !== params.type)
            return false;
        if (params.status && item.status !== params.status)
            return false;
        return true;
    });
    return { items };
});
exports.adminListDeposits = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_finance');
    const params = (request.data ?? {});
    const snap = await firebase_1.db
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
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            amount: Number(d.amount ?? 0),
            status: String(d.status ?? ''),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
            description: String(d.description ?? ''),
            paymentProvider: d.paymentProvider ?? null,
            paymentMethod: d.paymentMethod ?? null,
        };
    })
        .filter((item) => {
        if (params.status && item.status !== params.status)
            return false;
        if (params.currency && item.currency !== params.currency.toUpperCase())
            return false;
        return true;
    });
    return { items };
});
exports.adminListWithdrawals = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'manage_withdrawals');
    const params = (request.data ?? {});
    const fromMs = params.fromDate ? Date.parse(params.fromDate) : Number.NaN;
    const toMs = params.toDate ? Date.parse(params.toDate) : Number.NaN;
    const [wdSnap, userNames] = await Promise.all([
        firebase_1.db.collection('withdrawals').orderBy('requestedAt', 'desc').get(),
        getUserNamesMap(),
    ]);
    const bankIds = new Set();
    for (const doc of wdSnap.docs) {
        const bankAccountId = doc.data().bankAccountId;
        if (typeof bankAccountId === 'string' && bankAccountId.trim().length > 0) {
            bankIds.add(bankAccountId.trim());
        }
    }
    const bankDetailsMap = new Map();
    if (bankIds.size > 0) {
        const refs = Array.from(bankIds).map((id) => firebase_1.db.collection('bank_accounts').doc(id));
        const bankSnaps = await firebase_1.db.getAll(...refs);
        for (const snap of bankSnaps) {
            if (!snap.exists)
                continue;
            const b = snap.data();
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
        const bankAccountId = typeof d.bankAccountId === 'string' ? d.bankAccountId.trim() : '';
        return {
            id: doc.id,
            reference: String(d.reference ?? doc.id),
            userId: String(d.userId ?? ''),
            investorName: userNames.get(String(d.userId ?? '')) ?? undefined,
            type: normalizeWithdrawalType(d.type),
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            amount: Number(d.amount ?? 0),
            status: String(d.status ?? ''),
            destinationSummary: String(d.destinationSummary ?? ''),
            bankDetails: bankAccountId ? bankDetailsMap.get(bankAccountId) ?? null : null,
            requestedAt: (0, rbac_1.toIso)(d.requestedAt),
            paidAt: (0, rbac_1.toIso)(d.paidAt),
            rejectionReason: d.rejectionReason ?? null,
            investmentId: d.investmentId ?? null,
        };
    })
        .filter((item) => {
        if (params.status && item.status !== params.status)
            return false;
        if (params.type && item.type !== params.type)
            return false;
        if (params.currency && item.currency !== params.currency.toUpperCase())
            return false;
        if (!Number.isNaN(fromMs) && item.requestedAt) {
            if (Date.parse(item.requestedAt) < fromMs)
                return false;
        }
        if (!Number.isNaN(toMs) && item.requestedAt) {
            if (Date.parse(item.requestedAt) > toMs)
                return false;
        }
        return true;
    });
    return { items };
});
exports.adminProcessWithdrawal = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_withdrawals');
    const data = (request.data ?? {});
    const withdrawalId = data.withdrawalId?.trim() ?? '';
    const action = data.action;
    const reason = data.reason?.trim() ?? '';
    const payoutReference = data.payoutReference?.trim() ?? '';
    if (!withdrawalId) {
        throw new https_1.HttpsError('invalid-argument', 'withdrawalId is required.');
    }
    if (!action) {
        throw new https_1.HttpsError('invalid-argument', 'action is required.');
    }
    if (action === 'reject' && !reason) {
        throw new https_1.HttpsError('invalid-argument', 'A rejection reason is required.');
    }
    const wdRef = firebase_1.db.collection('withdrawals').doc(withdrawalId);
    const nowTs = firebase_1.Timestamp.now();
    const outcome = await firebase_1.db.runTransaction(async (trx) => {
        const wdSnap = await trx.get(wdRef);
        if (!wdSnap.exists) {
            throw new https_1.HttpsError('not-found', 'Withdrawal record not found.');
        }
        const wd = wdSnap.data();
        const currentStatus = String(wd.status ?? '');
        const nextStatus = resolveWithdrawalTransition(currentStatus, action);
        const userId = String(wd.userId ?? '');
        const reference = String(wd.reference ?? withdrawalId);
        const currency = (String(wd.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN');
        const withdrawalType = normalizeWithdrawalType(wd.type);
        const isReferralWithdrawal = withdrawalType === 'direct_referral' || withdrawalType === 'profit_share';
        const amount = (0, helpers_1.roundMoney)(Number(wd.amount ?? 0));
        const destinationSummary = String(wd.destinationSummary ?? '');
        const walletRef = firebase_1.db.collection('wallets').doc(userId);
        const referralWalletRef = firebase_1.db.collection('referral_wallets').doc(userId);
        const txRef = firebase_1.db.collection('wallet_transactions').doc(reference);
        const [walletSnap, txSnap, referralWalletSnap] = await Promise.all([
            isReferralWithdrawal ? Promise.resolve(null) : trx.get(walletRef),
            trx.get(txRef),
            isReferralWithdrawal ? trx.get(referralWalletRef) : Promise.resolve(null),
        ]);
        let invRef = null;
        let invSnap = null;
        if (nextStatus === 'rejected' && withdrawalType === 'capital' && wd.investmentId) {
            invRef = firebase_1.db.collection('investments').doc(String(wd.investmentId));
            invSnap = await trx.get(invRef);
        }
        const existingTimeline = Array.isArray(wd.statusTimeline) ? wd.statusTimeline : [];
        const timelineNote = nextStatus === 'rejected'
            ? `Rejected: ${reason}`
            : nextStatus === 'paid'
                ? `Paid${payoutReference ? ` (${payoutReference})` : ''}`
                : `Status updated to ${nextStatus}`;
        const wdUpdate = {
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
            const bucketKey = withdrawalType === 'direct_referral' ? 'directReferral' : 'profitShare';
            const baseRefWallet = referralWalletSnap && referralWalletSnap.exists
                ? referralWalletSnap.data()
                : (0, referralLogic_1.buildInitialReferralWallet)(userId, nowTs);
            const currentDirect = (0, referralLogic_1.normalizeReferralBucket)(baseRefWallet.directReferral);
            const currentProfitShare = (0, referralLogic_1.normalizeReferralBucket)(baseRefWallet.profitShare);
            const targetBucket = bucketKey === 'directReferral' ? currentDirect : currentProfitShare;
            if (nextStatus === 'rejected') {
                const refundedBucket = (0, referralLogic_1.applyWalletRejectionRefund)(targetBucket, currency, amount);
                trx.set(referralWalletRef, {
                    userId,
                    directReferral: bucketKey === 'directReferral' ? refundedBucket : currentDirect,
                    profitShare: bucketKey === 'profitShare' ? refundedBucket : currentProfitShare,
                    updatedAt: nowTs,
                }, { merge: true });
                if (txSnap.exists) {
                    trx.update(txRef, { status: 'failed', updatedAt: nowTs });
                }
                trx.set(firebase_1.db.collection('referral_wallet_transactions').doc(`${reference}_refunded`), {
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
                });
            }
            else if (nextStatus === 'paid') {
                const paidBucket = (0, referralLogic_1.applyWalletPayoutComplete)(targetBucket, currency, amount);
                trx.set(referralWalletRef, {
                    userId,
                    directReferral: bucketKey === 'directReferral' ? paidBucket : currentDirect,
                    profitShare: bucketKey === 'profitShare' ? paidBucket : currentProfitShare,
                    updatedAt: nowTs,
                }, { merge: true });
                if (txSnap.exists) {
                    trx.update(txRef, {
                        status: 'successful',
                        updatedAt: nowTs,
                    });
                }
                trx.set(firebase_1.db.collection('referral_wallet_transactions').doc(`${reference}_paid`), {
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
                });
            }
        }
        else {
            const pendingField = currency === 'NGN' ? 'pendingWithdrawalsNgn' : 'pendingWithdrawalsUsd';
            const eligibleField = currency === 'NGN' ? 'eligibleProfitNgn' : 'eligibleProfitUsd';
            const allocatedField = currency === 'NGN' ? 'allocatedCapitalNgn' : 'allocatedCapitalUsd';
            if (nextStatus === 'rejected') {
                const w = walletSnap && walletSnap.exists ? walletSnap.data() : {};
                const inv = invSnap?.exists ? invSnap.data() : null;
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
                const walletUpdate = {
                    [pendingField]: refund.nextPendingWithdrawals,
                    updatedAt: nowTs,
                };
                if (withdrawalType === 'profit') {
                    walletUpdate[eligibleField] = refund.nextEligibleProfit;
                }
                else {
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
            }
            else if (nextStatus === 'paid') {
                trx.set(walletRef, {
                    [pendingField]: firebase_1.FieldValue.increment(-amount),
                    updatedAt: nowTs,
                }, { merge: true });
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
    const sideEffects = [
        (0, helpers_1.writeNotification)({
            userId: outcome.userId,
            title: `Withdrawal ${outcome.nextStatus.replace('_', ' ')}`,
            body: outcome.nextStatus === 'rejected'
                ? `Your ${outcome.withdrawalType} withdrawal of ${amountLabel} was rejected: ${reason}`
                : outcome.nextStatus === 'paid'
                    ? `Your ${outcome.withdrawalType} withdrawal of ${amountLabel} has been paid.`
                    : `Your ${outcome.withdrawalType} withdrawal of ${amountLabel} is now ${outcome.nextStatus.replace('_', ' ')}.`,
            category: 'financial',
            relatedRoute: '/withdrawals',
            relatedId: withdrawalId,
        }),
        (0, rbac_1.writeAdminAuditLog)({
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
        sideEffects.push((0, helpers_1.writeActivityFeed)({
            userId: outcome.userId,
            title: outcome.nextStatus === 'paid' ? 'Withdrawal Paid' : 'Withdrawal Rejected & Refunded',
            subtitle: outcome.destinationSummary,
            category: 'withdrawal',
            amountLabel,
            relatedId: withdrawalId,
        }));
    }
    await Promise.all(sideEffects);
    if (outcome.nextStatus === 'paid' || outcome.nextStatus === 'rejected') {
        const userSnap = await firebase_1.db.collection('users').doc(outcome.userId).get();
        const email = userSnap.data()?.email;
        const firstName = userSnap.data()?.firstName ?? 'Investor';
        if (email) {
            await (0, resend_1.sendResendEmailSafe)({
                to: email,
                subject: outcome.nextStatus === 'paid'
                    ? 'XperienceFx Withdrawal Paid'
                    : 'XperienceFx Withdrawal Rejected',
                html: (0, resend_1.buildTransactionalEmailHtml)({
                    heading: outcome.nextStatus === 'paid'
                        ? 'Withdrawal Completed'
                        : 'Withdrawal Request Rejected',
                    greeting: `Hello ${firstName},`,
                    bodyLines: outcome.nextStatus === 'paid'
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
    return { ok: true, status: outcome.nextStatus };
});
exports.adminListPerformanceRecords = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'submit_performance');
    const params = (request.data ?? {});
    const snap = await firebase_1.db.collection('performance_records').orderBy('createdAt', 'desc').get();
    const items = snap.docs
        .map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            tradingDate: (0, rbac_1.toIso)(d.tradingDate),
            packageId: String(d.packageId ?? ''),
            packageName: String(d.packageName ?? d.packageId ?? ''),
            dailyPercentage: Number(d.dailyPercentage ?? 0),
            status: String(d.status ?? ''),
            notes: d.notes ?? null,
            submittedBy: d.submittedBy ?? null,
            approvedBy: d.approvedBy ?? null,
            revisionOf: d.revisionOf ?? null,
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    })
        .filter((item) => {
        if (params.packageId && item.packageId !== params.packageId)
            return false;
        if (params.status && item.status !== params.status)
            return false;
        return true;
    });
    return { items };
});
//# sourceMappingURL=finance.js.map