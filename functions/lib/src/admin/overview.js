"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminGetOverviewMetrics = void 0;
exports.buildDailyCashflowSeries = buildDailyCashflowSeries;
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
function buildDailyCashflowSeries(params) {
    const days = Math.max(1, Math.min(90, Math.floor(params.days ?? 14)));
    const buckets = new Map();
    const orderedKeys = [];
    const utcToday = Date.UTC(params.now.getUTCFullYear(), params.now.getUTCMonth(), params.now.getUTCDate());
    for (let i = days - 1; i >= 0; i--) {
        const key = new Date(utcToday - i * 86_400_000).toISOString().slice(0, 10);
        orderedKeys.push(key);
        buckets.set(key, {
            date: key,
            depositsNgn: 0,
            withdrawalsNgn: 0,
            depositsUsd: 0,
            withdrawalsUsd: 0,
        });
    }
    for (const dep of params.deposits) {
        if (!dep.dateIso || !Number.isFinite(dep.amount) || dep.amount <= 0)
            continue;
        const key = dep.dateIso.slice(0, 10);
        const point = buckets.get(key);
        if (!point)
            continue;
        const cur = dep.currency.toUpperCase();
        if (cur === 'NGN')
            point.depositsNgn = (0, helpers_1.roundMoney)(point.depositsNgn + dep.amount);
        if (cur === 'USD')
            point.depositsUsd = (0, helpers_1.roundMoney)(point.depositsUsd + dep.amount);
    }
    for (const wd of params.withdrawals) {
        if (!wd.dateIso || !Number.isFinite(wd.amount) || wd.amount <= 0)
            continue;
        const key = wd.dateIso.slice(0, 10);
        const point = buckets.get(key);
        if (!point)
            continue;
        const cur = wd.currency.toUpperCase();
        if (cur === 'NGN')
            point.withdrawalsNgn = (0, helpers_1.roundMoney)(point.withdrawalsNgn + wd.amount);
        if (cur === 'USD')
            point.withdrawalsUsd = (0, helpers_1.roundMoney)(point.withdrawalsUsd + wd.amount);
    }
    return orderedKeys.map((k) => buckets.get(k));
}
exports.adminGetOverviewMetrics = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_overview');
    const [usersSnap, subsSnap, txSnap, invSnap, wdSnap, commSnap, kycSnap, perfSnap, auditSnap, openSupportSnap, refCommSnap, activitySnap,] = await Promise.all([
        firebase_1.db.collection('users').get(),
        firebase_1.db.collection('subscriptions').get(),
        firebase_1.db.collection('wallet_transactions').orderBy('createdAt', 'desc').get(),
        firebase_1.db.collection('investments').get(),
        firebase_1.db.collection('withdrawals').get(),
        firebase_1.db.collection('commissions').get(),
        firebase_1.db.collection('kyc_records').get(),
        firebase_1.db.collection('performance_records').orderBy('createdAt', 'desc').get(),
        firebase_1.db.collection('audit_logs').orderBy('createdAt', 'desc').limit(10).get(),
        firebase_1.db.collection('support_conversations').where('status', '==', 'open').get(),
        firebase_1.db.collection('referral_commissions').get(),
        firebase_1.db.collection('activity_feed').orderBy('createdAt', 'desc').limit(10).get(),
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
    const now = new Date();
    const nowMs = now.getTime();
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
    const depositPoints = [];
    for (const doc of txSnap.docs) {
        const d = doc.data();
        if (d.type === 'deposit' && d.status === 'successful') {
            const currency = String(d.currency ?? '').toUpperCase();
            const amount = Number(d.amount ?? 0);
            if (currency === 'NGN')
                verifiedDepositsNgn += amount;
            if (currency === 'USD')
                verifiedDepositsUsd += amount;
            depositPoints.push({
                dateIso: (0, rbac_1.toIso)(d.verifiedAt ?? d.createdAt),
                currency,
                amount,
            });
        }
    }
    const recentTransactions = txSnap.docs.slice(0, 10).map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            userId: String(d.userId ?? ''),
            reference: String(d.reference ?? doc.id),
            type: String(d.type ?? ''),
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            amount: (0, helpers_1.roundMoney)(Number(d.amount ?? 0)),
            status: String(d.status ?? ''),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
            description: String(d.description ?? ''),
        };
    });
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
    const withdrawalPoints = [];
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
            withdrawalPoints.push({
                dateIso: (0, rbac_1.toIso)(d.paidAt ?? d.requestedAt),
                currency,
                amount,
            });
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
    let totalDirectReferralCommissionsNgn = 0;
    let totalDirectReferralCommissionsUsd = 0;
    let totalProfitShareCommissionsNgn = 0;
    let totalProfitShareCommissionsUsd = 0;
    for (const doc of refCommSnap.docs) {
        const d = doc.data();
        const type = String(d.type ?? '');
        const currency = String(d.currency ?? 'NGN').toUpperCase();
        const amount = Number(d.commissionAmount ?? 0);
        if (!Number.isFinite(amount))
            continue;
        if (type === 'direct_referral') {
            if (currency === 'USD') {
                totalDirectReferralCommissionsUsd = (0, helpers_1.roundMoney)(totalDirectReferralCommissionsUsd + amount);
            }
            else {
                totalDirectReferralCommissionsNgn = (0, helpers_1.roundMoney)(totalDirectReferralCommissionsNgn + amount);
            }
        }
        else if (type === 'profit_share') {
            if (currency === 'USD') {
                totalProfitShareCommissionsUsd = (0, helpers_1.roundMoney)(totalProfitShareCommissionsUsd + amount);
            }
            else {
                totalProfitShareCommissionsNgn = (0, helpers_1.roundMoney)(totalProfitShareCommissionsNgn + amount);
            }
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
    const approvedPerformanceList = [];
    for (const doc of perfSnap.docs) {
        const d = doc.data();
        if (d.status === 'pending_approval') {
            pendingPerformanceCount += 1;
        }
        if (d.status === 'approved' || d.status === 'revised') {
            const tradingDateIso = (0, rbac_1.toIso)(d.tradingDate) ?? (0, rbac_1.toIso)(d.createdAt) ?? '';
            const packageName = String(d.packageName ?? d.packageId ?? '');
            const dailyPercentage = Number(d.dailyPercentage ?? 0);
            if (!latestPerformance) {
                latestPerformance = {
                    packageName,
                    dailyPercentage,
                    tradingDate: tradingDateIso,
                };
            }
            if (approvedPerformanceList.length < 14) {
                approvedPerformanceList.push({
                    date: tradingDateIso.slice(0, 10),
                    packageName,
                    dailyPercentage,
                });
            }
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
    const recentActivities = activitySnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            userId: String(d.userId ?? ''),
            title: String(d.title ?? ''),
            subtitle: String(d.subtitle ?? ''),
            category: String(d.category ?? ''),
            amountLabel: d.amountLabel ?? null,
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    });
    const dailyCashflow = buildDailyCashflowSeries({
        now,
        days: 14,
        deposits: depositPoints,
        withdrawals: withdrawalPoints,
    });
    const dailyPerformance = approvedPerformanceList.reverse();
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
        totalDirectReferralCommissionsNgn: (0, helpers_1.roundMoney)(totalDirectReferralCommissionsNgn),
        totalDirectReferralCommissionsUsd: (0, helpers_1.roundMoney)(totalDirectReferralCommissionsUsd),
        totalProfitShareCommissionsNgn: (0, helpers_1.roundMoney)(totalProfitShareCommissionsNgn),
        totalProfitShareCommissionsUsd: (0, helpers_1.roundMoney)(totalProfitShareCommissionsUsd),
        openSupportCount: openSupportSnap.size,
        pendingKycCount,
        pendingPerformanceCount,
        latestPerformance,
        recentAuditLogs,
        recentTransactions,
        recentActivities,
        charts: {
            dailyCashflow,
            dailyPerformance,
        },
    };
});
//# sourceMappingURL=overview.js.map