"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminReverseReferralCommission = exports.adminUpdateReferralConfig = exports.adminListReferralCommissions = exports.adminListReferrals = exports.adminGetReferralOverview = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
const rbac_1 = require("./rbac");
const referralLogic_1 = require("../referrals/referralLogic");
const referralService_1 = require("../referrals/referralService");
async function getUsersSummaryMap() {
    const usersSnap = await firebase_1.db.collection('users').get();
    const map = new Map();
    for (const doc of usersSnap.docs) {
        const u = doc.data();
        const name = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim() || 'Investor';
        const email = String(u.email ?? '');
        map.set(doc.id, { name, email });
    }
    return map;
}
exports.adminGetReferralOverview = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_referrals');
    const [config, referralsSnap, commissionsSnap, walletsSnap] = await Promise.all([
        (0, referralService_1.getReferralConfig)(firebase_1.db),
        firebase_1.db.collection('referrals').get(),
        firebase_1.db.collection('referral_commissions').get(),
        firebase_1.db.collection('referral_wallets').get(),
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
        if (!Number.isFinite(amount))
            continue;
        if (type === 'direct_referral') {
            if (currency === 'USD') {
                totalDirectCommissionsUsd = (0, helpers_1.roundMoney)(totalDirectCommissionsUsd + amount);
            }
            else {
                totalDirectCommissionsNgn = (0, helpers_1.roundMoney)(totalDirectCommissionsNgn + amount);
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
        const direct = (0, referralLogic_1.normalizeReferralBucket)(d.directReferral);
        const profitShare = (0, referralLogic_1.normalizeReferralBucket)(d.profitShare);
        outstandingDirectLiabilityNgn = (0, helpers_1.roundMoney)(outstandingDirectLiabilityNgn + direct.availableNgn);
        outstandingDirectLiabilityUsd = (0, helpers_1.roundMoney)(outstandingDirectLiabilityUsd + direct.availableUsd);
        outstandingProfitShareLiabilityNgn = (0, helpers_1.roundMoney)(outstandingProfitShareLiabilityNgn + profitShare.availableNgn);
        outstandingProfitShareLiabilityUsd = (0, helpers_1.roundMoney)(outstandingProfitShareLiabilityUsd + profitShare.availableUsd);
        totalPendingWithdrawalsNgn = (0, helpers_1.roundMoney)(totalPendingWithdrawalsNgn +
            direct.pendingWithdrawalsNgn +
            profitShare.pendingWithdrawalsNgn);
        totalPendingWithdrawalsUsd = (0, helpers_1.roundMoney)(totalPendingWithdrawalsUsd +
            direct.pendingWithdrawalsUsd +
            profitShare.pendingWithdrawalsUsd);
        totalWithdrawnNgn = (0, helpers_1.roundMoney)(totalWithdrawnNgn + direct.totalWithdrawnNgn + profitShare.totalWithdrawnNgn);
        totalWithdrawnUsd = (0, helpers_1.roundMoney)(totalWithdrawnUsd + direct.totalWithdrawnUsd + profitShare.totalWithdrawnUsd);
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
exports.adminListReferrals = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_referrals');
    const params = (request.data ?? {});
    const search = params.search?.trim().toLowerCase() ?? '';
    const statusFilter = params.status?.trim().toLowerCase() ?? '';
    const [referralsSnap, usersMap] = await Promise.all([
        firebase_1.db.collection('referrals').orderBy('registeredAt', 'desc').limit(500).get(),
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
            registeredAt: (0, rbac_1.toIso)(d.registeredAt),
            subscriptionStatus: String(d.subscriptionStatus ?? 'none'),
            selectedPackageId: d.selectedPackageId ?? null,
            selectedPackageName: d.selectedPackageName ?? null,
            investmentStatus: String(d.investmentStatus ?? 'none'),
            totalEligibleProfitNgn: (0, helpers_1.roundMoney)(Number(d.totalEligibleProfitNgn ?? 0)),
            totalEligibleProfitUsd: (0, helpers_1.roundMoney)(Number(d.totalEligibleProfitUsd ?? 0)),
            totalDirectCommissionNgn: (0, helpers_1.roundMoney)(Number(d.totalDirectCommissionNgn ?? 0)),
            totalDirectCommissionUsd: (0, helpers_1.roundMoney)(Number(d.totalDirectCommissionUsd ?? 0)),
            totalProfitShareCommissionNgn: (0, helpers_1.roundMoney)(Number(d.totalProfitShareCommissionNgn ?? 0)),
            totalProfitShareCommissionUsd: (0, helpers_1.roundMoney)(Number(d.totalProfitShareCommissionUsd ?? 0)),
        };
    })
        .filter((item) => {
        if (statusFilter) {
            if (statusFilter === 'active' &&
                item.subscriptionStatus !== 'active' &&
                item.investmentStatus !== 'active') {
                return false;
            }
            if (statusFilter === 'subscribed' && item.subscriptionStatus !== 'active') {
                return false;
            }
            if (statusFilter === 'invested' && item.investmentStatus !== 'active') {
                return false;
            }
            if (statusFilter === 'registered' &&
                (item.subscriptionStatus === 'active' || item.investmentStatus === 'active')) {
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
            if (!haystack.includes(search))
                return false;
        }
        return true;
    });
    return { items };
});
exports.adminListReferralCommissions = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_referrals');
    const params = (request.data ?? {});
    const fromMs = params.fromDate ? Date.parse(params.fromDate) : Number.NaN;
    const toMs = params.toDate ? Date.parse(params.toDate) : Number.NaN;
    const [commSnap, usersMap] = await Promise.all([
        firebase_1.db.collection('referral_commissions').orderBy('createdAt', 'desc').limit(500).get(),
        getUsersSummaryMap(),
    ]);
    const items = commSnap.docs
        .map((doc) => {
        const d = doc.data();
        const referrerId = String(d.referrerId ?? '');
        const referredUserId = String(d.referredUserId ?? '');
        const referrerInfo = usersMap.get(referrerId);
        const referredInfo = usersMap.get(referredUserId);
        const createdAtIso = (0, rbac_1.toIso)(d.createdAt);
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
                : 'NGN'),
            baseAmount: (0, helpers_1.roundMoney)(Number(d.baseAmount ?? 0)),
            ratePercent: Number(d.ratePercent ?? 0),
            commissionAmount: (0, helpers_1.roundMoney)(Number(d.commissionAmount ?? 0)),
            shortfall: (0, helpers_1.roundMoney)(Number(d.shortfall ?? 0)),
            sourceCollection: String(d.sourceCollection ?? ''),
            sourceId: String(d.sourceId ?? ''),
            packageId: d.packageId ?? null,
            packageName: d.packageName ?? null,
            originalCommissionId: d.originalCommissionId ?? null,
            reversalReason: d.reversalReason ?? d.reason ?? null,
            createdAt: createdAtIso,
        };
    })
        .filter((item) => {
        if (params.type && item.type !== params.type)
            return false;
        if (params.currency && item.currency !== params.currency.toUpperCase())
            return false;
        if (params.status && item.status !== params.status)
            return false;
        if (params.userId) {
            const uidFilter = params.userId.trim();
            if (item.referrerId !== uidFilter && item.referredUserId !== uidFilter) {
                return false;
            }
        }
        if (!Number.isNaN(fromMs) && item.createdAt) {
            if (Date.parse(item.createdAt) < fromMs)
                return false;
        }
        if (!Number.isNaN(toMs) && item.createdAt) {
            if (Date.parse(item.createdAt) > toMs)
                return false;
        }
        return true;
    });
    return { items };
});
exports.adminUpdateReferralConfig = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_referrals');
    const data = (request.data ?? {});
    if (typeof data.enabled !== 'boolean') {
        throw new https_1.HttpsError('invalid-argument', 'enabled must be a boolean.');
    }
    const directCommissionPercent = Number(data.directCommissionPercent);
    if (!Number.isFinite(directCommissionPercent) ||
        directCommissionPercent < 0 ||
        directCommissionPercent > 100) {
        throw new https_1.HttpsError('invalid-argument', 'directCommissionPercent must be a number between 0 and 100.');
    }
    const profitSharePercent = Number(data.profitSharePercent);
    if (!Number.isFinite(profitSharePercent) ||
        profitSharePercent < 0 ||
        profitSharePercent > 100) {
        throw new https_1.HttpsError('invalid-argument', 'profitSharePercent must be a number between 0 and 100.');
    }
    let referralBaseUrl = null;
    if (typeof data.referralBaseUrl === 'string' && data.referralBaseUrl.trim().length > 0) {
        const trimmed = data.referralBaseUrl.trim();
        let parsed;
        try {
            parsed = new URL(trimmed);
        }
        catch {
            throw new https_1.HttpsError('invalid-argument', 'referralBaseUrl must be a valid https URL.');
        }
        if (parsed.protocol !== 'https:') {
            throw new https_1.HttpsError('invalid-argument', 'referralBaseUrl must use the https protocol.');
        }
        referralBaseUrl = trimmed.replace(/\/$/, '');
    }
    const reason = typeof data.reason === 'string' ? data.reason.trim() : '';
    if (reason.length < 3) {
        throw new https_1.HttpsError('invalid-argument', 'A reason (at least 3 characters) is required to update referral configuration.');
    }
    const nowTs = firebase_1.Timestamp.now();
    const payload = {
        enabled: data.enabled,
        directCommissionPercent: (0, helpers_1.roundMoney)(directCommissionPercent),
        profitSharePercent: (0, helpers_1.roundMoney)(profitSharePercent),
        referralBaseUrl,
        updatedAt: nowTs,
        updatedBy: actorUid,
    };
    await firebase_1.db
        .collection('platform_settings')
        .doc('referral_config')
        .set(payload, { merge: true });
    await (0, rbac_1.writeAdminAuditLog)({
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
        ok: true,
        config: (0, referralService_1.parseReferralConfig)(payload),
    };
});
exports.adminReverseReferralCommission = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_referrals');
    const data = (request.data ?? {});
    const commissionId = data.commissionId?.trim() ?? '';
    const reason = data.reason?.trim() ?? '';
    if (!commissionId) {
        throw new https_1.HttpsError('invalid-argument', 'commissionId is required.');
    }
    if (reason.length < 3) {
        throw new https_1.HttpsError('invalid-argument', 'A reversal reason (at least 3 characters) is required.');
    }
    const origRef = firebase_1.db.collection('referral_commissions').doc(commissionId);
    const revId = `rev_${commissionId}`;
    const revRef = firebase_1.db.collection('referral_commissions').doc(revId);
    const nowTs = firebase_1.Timestamp.now();
    const outcome = await firebase_1.db.runTransaction(async (trx) => {
        const [origSnap, revSnap] = await Promise.all([
            trx.get(origRef),
            trx.get(revRef),
        ]);
        if (!origSnap.exists) {
            throw new https_1.HttpsError('not-found', 'Commission record not found.');
        }
        if (revSnap.exists) {
            throw new https_1.HttpsError('failed-precondition', 'This commission has already been reversed.');
        }
        const orig = origSnap.data();
        if (orig.entryKind !== 'credit' || orig.status !== 'credited') {
            throw new https_1.HttpsError('failed-precondition', 'Only credited commission entries can be reversed.');
        }
        const referrerId = String(orig.referrerId ?? '').trim();
        const referredUserId = String(orig.referredUserId ?? '').trim();
        const commType = orig.type === 'profit_share' ? 'profit_share' : 'direct_referral';
        const currency = String(orig.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN';
        const amount = (0, helpers_1.roundMoney)(Number(orig.commissionAmount ?? 0));
        if (!referrerId || amount <= 0) {
            throw new https_1.HttpsError('failed-precondition', 'Invalid commission record for reversal.');
        }
        const referrerWalletRef = firebase_1.db.collection('referral_wallets').doc(referrerId);
        const referralRef = referredUserId
            ? firebase_1.db.collection('referrals').doc(referredUserId)
            : null;
        const [walletSnap, referralSnap] = await Promise.all([
            trx.get(referrerWalletRef),
            referralRef ? trx.get(referralRef) : Promise.resolve(null),
        ]);
        const baseWallet = walletSnap.exists
            ? walletSnap.data()
            : (0, referralLogic_1.buildInitialReferralWallet)(referrerId, nowTs);
        const currentDirect = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.directReferral);
        const currentProfitShare = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.profitShare);
        const targetBucket = commType === 'direct_referral' ? currentDirect : currentProfitShare;
        const revResult = (0, referralLogic_1.applyWalletReversal)(targetBucket, currency, amount);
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
            baseAmount: (0, helpers_1.roundMoney)(-Number(orig.baseAmount ?? 0)),
            ratePercent: Number(orig.ratePercent ?? 0),
            commissionAmount: (0, helpers_1.roundMoney)(-amount),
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
        trx.set(referrerWalletRef, {
            userId: referrerId,
            directReferral: commType === 'direct_referral' ? revResult.bucket : currentDirect,
            profitShare: commType === 'profit_share' ? revResult.bucket : currentProfitShare,
            updatedAt: nowTs,
        }, { merge: true });
        trx.set(firebase_1.db.collection('referral_wallet_transactions').doc(revId), {
            userId: referrerId,
            walletType: commType,
            kind: 'commission_reversal',
            currency,
            amount: (0, helpers_1.roundMoney)(-amount),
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
            const totalField = commType === 'direct_referral'
                ? currency === 'NGN'
                    ? 'totalDirectCommissionNgn'
                    : 'totalDirectCommissionUsd'
                : currency === 'NGN'
                    ? 'totalProfitShareCommissionNgn'
                    : 'totalProfitShareCommissionUsd';
            trx.update(referralRef, {
                [totalField]: firebase_1.FieldValue.increment((0, helpers_1.roundMoney)(-amount)),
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
    await (0, rbac_1.writeAdminAuditLog)({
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
        ok: true,
        reversalId: revId,
        shortfall: outcome.shortfall,
    };
});
//# sourceMappingURL=referrals.js.map