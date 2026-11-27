"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminGetOverviewMetrics = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
const rbac_1 = require("./rbac");
const PENDING_WITHDRAWAL_STATUSES = new Set([
    'requested',
    'under_review',
    'approved',
    'processing',
]);
exports.adminGetOverviewMetrics = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_overview');
    const [usersSnap, subsSnap, txSnap, invSnap, wdSnap, commSnap, kycSnap, perfSnap, auditSnap,] = await Promise.all([
        firebase_1.db.collection('users').get(),
        firebase_1.db.collection('subscriptions').get(),
        firebase_1.db.collection('wallet_transactions').get(),
        firebase_1.db.collection('investments').get(),
        firebase_1.db.collection('withdrawals').get(),
        firebase_1.db.collection('commissions').get(),
        firebase_1.db.collection('kyc_records').get(),
        firebase_1.db.collection('performance_records').orderBy('createdAt', 'desc').get(),
        firebase_1.db.collection('audit_logs').orderBy('createdAt', 'desc').limit(10).get(),
    ]);
    let totalInvestors = 0;
    for (const doc of usersSnap.docs) {
        const role = String(doc.data().role ?? 'investor');
        if (role === 'investor') {
            totalInvestors += 1;
        }
    }
    let activeSubscribers = 0;
    let expiredSubscriptions = 0;
    let smartSubscribers = 0;
    let smartproSubscribers = 0;
    let subscriptionRevenueNgn = 0;
    let subscriptionRevenueUsd = 0;
    const nowMs = Date.now();
    for (const doc of subsSnap.docs) {
        const d = doc.data();
        const currency = String(d.currency ?? '').toUpperCase();
        const pricePaid = Number(d.pricePaid ?? 0);
        if (currency === 'NGN')
            subscriptionRevenueNgn += pricePaid;
        if (currency === 'USD')
            subscriptionRevenueUsd += pricePaid;
        const expiryIso = (0, rbac_1.toIso)(d.expiryDate);
        const isExpired = d.status === 'expired' || (expiryIso ? new Date(expiryIso).getTime() <= nowMs : false);
        if (d.status === 'active' && !isExpired) {
            activeSubscribers += 1;
            if (d.packageId === 'xfx_smart')
                smartSubscribers += 1;
            if (d.packageId === 'xfx_smartpro')
                smartproSubscribers += 1;
        }
        else if (isExpired) {
            expiredSubscriptions += 1;
        }
    }
    let verifiedDepositsNgn = 0;
    let verifiedDepositsUsd = 0;
    for (const doc of txSnap.docs) {
        const d = doc.data();
        if (d.type === 'deposit' && d.status === 'successful') {
            const currency = String(d.currency ?? '').toUpperCase();
            const amount = Number(d.amount ?? 0);
            if (currency === 'NGN')
                verifiedDepositsNgn += amount;
            if (currency === 'USD')
                verifiedDepositsUsd += amount;
        }
    }
    let activeCapitalNgn = 0;
    let activeCapitalUsd = 0;
    for (const doc of invSnap.docs) {
        const d = doc.data();
        if (d.status === 'active') {
            const currency = String(d.currency ?? '').toUpperCase();
            const capital = Number(d.eligibleCapitalRemaining ?? d.initialCapital ?? 0);
            if (currency === 'NGN')
                activeCapitalNgn += capital;
            if (currency === 'USD')
                activeCapitalUsd += capital;
        }
    }
    let pendingWithdrawalsCount = 0;
    let pendingWithdrawalsNgn = 0;
    let pendingWithdrawalsUsd = 0;
    let completedWithdrawalsNgn = 0;
    let completedWithdrawalsUsd = 0;
    for (const doc of wdSnap.docs) {
        const d = doc.data();
        const status = String(d.status ?? '');
        const currency = String(d.currency ?? '').toUpperCase();
        const amount = Number(d.amount ?? 0);
        if (PENDING_WITHDRAWAL_STATUSES.has(status)) {
            pendingWithdrawalsCount += 1;
            if (currency === 'NGN')
                pendingWithdrawalsNgn += amount;
            if (currency === 'USD')
                pendingWithdrawalsUsd += amount;
        }
        else if (status === 'paid') {
            if (currency === 'NGN')
                completedWithdrawalsNgn += amount;
            if (currency === 'USD')
                completedWithdrawalsUsd += amount;
        }
    }
    let pendingCommissionNgn = 0;
    let pendingCommissionUsd = 0;
    for (const doc of commSnap.docs) {
        const d = doc.data();
        if (d.status === 'pending') {
            const currency = String(d.currency ?? '').toUpperCase();
            const amount = Number(d.commissionAmount ?? 0);
            if (currency === 'NGN')
                pendingCommissionNgn += amount;
            if (currency === 'USD')
                pendingCommissionUsd += amount;
        }
    }
    let pendingKycCount = 0;
    for (const doc of kycSnap.docs) {
        const status = String(doc.data().status ?? '');
        if (status === 'pending' || status === 'under_review') {
            pendingKycCount += 1;
        }
    }
    let pendingPerformanceCount = 0;
    let latestPerformance = null;
    for (const doc of perfSnap.docs) {
        const d = doc.data();
        if (d.status === 'pending_approval') {
            pendingPerformanceCount += 1;
        }
        if (!latestPerformance && (d.status === 'approved' || d.status === 'revised')) {
            latestPerformance = {
                packageName: String(d.packageName ?? d.packageId ?? ''),
                dailyPercentage: Number(d.dailyPercentage ?? 0),
                tradingDate: (0, rbac_1.toIso)(d.tradingDate) ?? (0, rbac_1.toIso)(d.createdAt) ?? '',
            };
        }
    }
    const recentAuditLogs = auditSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            actorId: String(d.actorId ?? ''),
            actorRole: String(d.actorRole ?? ''),
            action: String(d.action ?? ''),
            targetCollection: String(d.targetCollection ?? ''),
            targetId: String(d.targetId ?? ''),
            reason: d.reason ?? null,
            metadata: d.metadata ?? {},
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    });
    return {
        totalInvestors,
        activeSubscribers,
        expiredSubscriptions,
        smartSubscribers,
        smartproSubscribers,
        verifiedDepositsNgn: (0, helpers_1.roundMoney)(verifiedDepositsNgn),
        verifiedDepositsUsd: (0, helpers_1.roundMoney)(verifiedDepositsUsd),
        activeCapitalNgn: (0, helpers_1.roundMoney)(activeCapitalNgn),
        activeCapitalUsd: (0, helpers_1.roundMoney)(activeCapitalUsd),
        pendingWithdrawalsCount,
        pendingWithdrawalsNgn: (0, helpers_1.roundMoney)(pendingWithdrawalsNgn),
        pendingWithdrawalsUsd: (0, helpers_1.roundMoney)(pendingWithdrawalsUsd),
        completedWithdrawalsNgn: (0, helpers_1.roundMoney)(completedWithdrawalsNgn),
        completedWithdrawalsUsd: (0, helpers_1.roundMoney)(completedWithdrawalsUsd),
        subscriptionRevenueNgn: (0, helpers_1.roundMoney)(subscriptionRevenueNgn),
        subscriptionRevenueUsd: (0, helpers_1.roundMoney)(subscriptionRevenueUsd),
        pendingCommissionNgn: (0, helpers_1.roundMoney)(pendingCommissionNgn),
        pendingCommissionUsd: (0, helpers_1.roundMoney)(pendingCommissionUsd),
        pendingKycCount,
        pendingPerformanceCount,
        latestPerformance,
        recentAuditLogs,
    };
});
//# sourceMappingURL=overview.js.map