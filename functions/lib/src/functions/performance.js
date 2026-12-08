"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.reviseDailyPerformance = exports.approveDailyPerformance = exports.submitDailyPerformance = void 0;
exports.calculateInvestorImpact = calculateInvestorImpact;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
const referralLogic_1 = require("../referrals/referralLogic");
const referralService_1 = require("../referrals/referralService");
const PERFORMANCE_ROLES = ['super_admin', 'investment_manager'];
function calculateInvestorImpact(currentEquity, dailyPercentage) {
    return (0, helpers_1.roundMoney)(currentEquity * (dailyPercentage / 100));
}
exports.submitDailyPerformance = (0, https_1.onCall)(async (request) => {
    const { uid, role } = (0, helpers_1.requireAdminRole)(request, PERFORMANCE_ROLES);
    const data = (request.data ?? {});
    const packageId = data.packageId?.trim();
    const dailyPercentage = Number(data.dailyPercentage);
    if (!packageId || !Number.isFinite(dailyPercentage) || dailyPercentage < -100 || dailyPercentage > 100) {
        throw new https_1.HttpsError('invalid-argument', 'Valid packageId and dailyPercentage are required.');
    }
    const tradingDate = data.tradingDate ? new Date(data.tradingDate) : new Date();
    if (Number.isNaN(tradingDate.getTime())) {
        throw new https_1.HttpsError('invalid-argument', 'Invalid tradingDate.');
    }
    const pkgSnap = await firebase_1.db.collection('packages').doc(packageId).get();
    if (!pkgSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Package not found.');
    }
    const packageName = String(pkgSnap.data().name ?? packageId);
    const recRef = firebase_1.db.collection('performance_records').doc();
    await recRef.set({
        tradingDate: firebase_1.Timestamp.fromDate(tradingDate),
        packageId,
        packageName,
        dailyPercentage,
        status: 'pending_approval',
        notes: data.notes?.trim() ?? null,
        submittedBy: uid,
        approvedBy: null,
        revisionOf: null,
        createdAt: firebase_1.Timestamp.now(),
    });
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: role,
        action: 'performance_submitted',
        targetCollection: 'performance_records',
        targetId: recRef.id,
        metadata: { packageId, dailyPercentage, tradingDate: tradingDate.toISOString() },
    });
    return { id: recRef.id, status: 'pending_approval' };
});
exports.approveDailyPerformance = (0, https_1.onCall)(async (request) => {
    const { uid, role } = (0, helpers_1.requireAdminRole)(request, PERFORMANCE_ROLES);
    const data = (request.data ?? {});
    const recordId = data.recordId?.trim();
    if (!recordId) {
        throw new https_1.HttpsError('invalid-argument', 'recordId is required.');
    }
    const recRef = firebase_1.db.collection('performance_records').doc(recordId);
    const recSnap = await recRef.get();
    if (!recSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Performance record not found.');
    }
    const rec = recSnap.data();
    if (rec.status !== 'pending_approval') {
        throw new https_1.HttpsError('failed-precondition', 'Only pending performance records can be approved.');
    }
    const packageId = String(rec.packageId);
    const packageName = String(rec.packageName ?? packageId);
    const dailyPercentage = Number(rec.dailyPercentage);
    const tradingDate = rec.tradingDate;
    const notes = rec.notes ?? null;
    const activeInvestments = await firebase_1.db
        .collection('investments')
        .where('packageId', '==', packageId)
        .where('status', '==', 'active')
        .get();
    const nowTs = firebase_1.Timestamp.now();
    const ops = [];
    ops.push({
        type: 'update',
        ref: recRef,
        data: {
            status: 'approved',
            approvedBy: uid,
            approvedAt: nowTs,
        },
    });
    const affectedUsers = new Set();
    const approvedItems = [];
    for (const invDoc of activeInvestments.docs) {
        const inv = invDoc.data();
        const userId = String(inv.userId);
        const currency = (0, helpers_1.normalizeCurrency)(inv.currency);
        const currentEquity = Number(inv.currentEquity ?? 0);
        const impact = calculateInvestorImpact(currentEquity, dailyPercentage);
        affectedUsers.add(userId);
        approvedItems.push({
            userId,
            investmentId: invDoc.id,
            impact,
            currency,
        });
        const invPerfRef = firebase_1.db.collection('investor_performance').doc();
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
                currentEquity: firebase_1.FieldValue.increment(impact),
                reportedProfitLoss: firebase_1.FieldValue.increment(impact),
                updatedAt: nowTs,
            },
        });
        const walletRef = firebase_1.db.collection('wallets').doc(userId);
        const equityField = currency === 'NGN' ? 'currentEquityNgn' : 'currentEquityUsd';
        const plField = currency === 'NGN' ? 'reportedProfitLossNgn' : 'reportedProfitLossUsd';
        const eligibleField = currency === 'NGN' ? 'eligibleProfitNgn' : 'eligibleProfitUsd';
        const walletUpdate = {
            [equityField]: firebase_1.FieldValue.increment(impact),
            [plField]: firebase_1.FieldValue.increment(impact),
            updatedAt: nowTs,
        };
        if (impact > 0) {
            walletUpdate[eligibleField] = firebase_1.FieldValue.increment(impact);
        }
        ops.push({
            type: 'set',
            ref: walletRef,
            data: walletUpdate,
            options: { merge: true },
        });
    }
    await (0, referralLogic_1.commitInChunks)(firebase_1.db, ops);
    // Company-funded referral profit-share credit (never deducts from investor profit/wallet).
    const profitShareSummary = await (0, referralService_1.processProfitShareForPerformance)({
        performanceRecordId: recordId,
        packageId,
        packageName,
        tradingDate,
        approvedItems,
    });
    await Promise.all([
        ...Array.from(affectedUsers).map((userId) => Promise.all([
            (0, helpers_1.writeNotification)({
                userId,
                title: 'Daily Performance Update',
                body: `${packageName} recorded ${dailyPercentage >= 0 ? '+' : ''}${dailyPercentage.toFixed(2)}% for the trading session.`,
                category: 'investment',
                relatedRoute: '/performance',
                relatedId: recordId,
            }),
            (0, helpers_1.writeActivityFeed)({
                userId,
                title: 'Trading Performance Recorded',
                subtitle: `${packageName} · ${dailyPercentage >= 0 ? '+' : ''}${dailyPercentage.toFixed(2)}%`,
                category: 'performance',
                relatedId: recordId,
            }),
        ])),
        (0, helpers_1.writeAuditLog)({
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
exports.reviseDailyPerformance = (0, https_1.onCall)(async (request) => {
    const { uid, role } = (0, helpers_1.requireAdminRole)(request, PERFORMANCE_ROLES);
    const data = (request.data ?? {});
    const recordId = data.recordId?.trim();
    const newDailyPercentage = Number(data.newDailyPercentage);
    if (!recordId || !Number.isFinite(newDailyPercentage) || newDailyPercentage < -100 || newDailyPercentage > 100) {
        throw new https_1.HttpsError('invalid-argument', 'Valid recordId and newDailyPercentage are required.');
    }
    const origRef = firebase_1.db.collection('performance_records').doc(recordId);
    const origSnap = await origRef.get();
    if (!origSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Original performance record not found.');
    }
    const orig = origSnap.data();
    if (orig.status !== 'approved' && orig.status !== 'revised') {
        throw new https_1.HttpsError('failed-precondition', 'Only approved records can be revised.');
    }
    const oldPercentage = Number(orig.dailyPercentage);
    const deltaPercentage = (0, helpers_1.roundMoney)(newDailyPercentage - oldPercentage);
    const packageId = String(orig.packageId);
    const packageName = String(orig.packageName ?? packageId);
    const tradingDate = orig.tradingDate;
    const nowTs = firebase_1.Timestamp.now();
    // Immutable revision: create a new performance_records document referencing the original.
    const revisionRef = firebase_1.db.collection('performance_records').doc();
    const priorImpacts = await firebase_1.db
        .collection('investor_performance')
        .where('performanceRecordId', '==', recordId)
        .get();
    const ops = [];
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
    const revisedItems = [];
    for (const impactDoc of priorImpacts.docs) {
        const imp = impactDoc.data();
        const userId = String(imp.userId);
        const investmentId = String(imp.investmentId);
        const currency = (0, helpers_1.normalizeCurrency)(imp.currency);
        const oldImpact = Number(imp.investmentImpactAmount ?? 0);
        const baseEquity = oldPercentage !== 0 ? oldImpact / (oldPercentage / 100) : 0;
        const newImpact = calculateInvestorImpact(baseEquity, newDailyPercentage);
        const deltaImpact = (0, helpers_1.roundMoney)(newImpact - oldImpact);
        revisedItems.push({
            userId,
            investmentId,
            oldImpact,
            newImpact,
            currency,
        });
        const revImpactRef = firebase_1.db.collection('investor_performance').doc();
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
                ref: firebase_1.db.collection('investments').doc(investmentId),
                data: {
                    currentEquity: firebase_1.FieldValue.increment(deltaImpact),
                    reportedProfitLoss: firebase_1.FieldValue.increment(deltaImpact),
                    updatedAt: nowTs,
                },
            });
            const equityField = currency === 'NGN' ? 'currentEquityNgn' : 'currentEquityUsd';
            const plField = currency === 'NGN' ? 'reportedProfitLossNgn' : 'reportedProfitLossUsd';
            ops.push({
                type: 'set',
                ref: firebase_1.db.collection('wallets').doc(userId),
                data: {
                    [equityField]: firebase_1.FieldValue.increment(deltaImpact),
                    [plField]: firebase_1.FieldValue.increment(deltaImpact),
                    updatedAt: nowTs,
                },
                options: { merge: true },
            });
        }
    }
    await (0, referralLogic_1.commitInChunks)(firebase_1.db, ops);
    await (0, referralService_1.processProfitShareRevision)({
        originalRecordId: recordId,
        revisionRecordId: revisionRef.id,
        packageId,
        packageName,
        tradingDate,
        revisedItems,
    });
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: role,
        action: 'performance_revised',
        targetCollection: 'performance_records',
        targetId: revisionRef.id,
        metadata: { revisionOf: recordId, oldPercentage, newDailyPercentage, deltaPercentage },
    });
    return { id: revisionRef.id, status: 'revised' };
});
//# sourceMappingURL=performance.js.map