"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminResolveAccountRequest = exports.adminListAccountRequests = exports.adminReviewKyc = exports.adminListKycQueue = exports.adminUpdateInvestorStatus = exports.adminGetInvestorDetail = exports.adminListInvestors = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
const referralLogic_1 = require("../referrals/referralLogic");
const rbac_1 = require("./rbac");
async function getSignedUrlSafe(storagePath) {
    if (typeof storagePath !== 'string' || !storagePath.trim())
        return null;
    try {
        const bucket = firebase_1.admin.storage().bucket();
        const file = bucket.file(storagePath.trim());
        const [url] = await file.getSignedUrl({
            action: 'read',
            expires: Date.now() + 15 * 60 * 1000,
        });
        return url;
    }
    catch {
        return null;
    }
}
exports.adminListInvestors = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_investors');
    const params = (request.data ?? {});
    const [usersSnap, subsSnap] = await Promise.all([
        firebase_1.db.collection('users').orderBy('createdAt', 'desc').get(),
        firebase_1.db.collection('subscriptions').orderBy('createdAt', 'desc').get(),
    ]);
    const nowMs = Date.now();
    const latestSubByUser = new Map();
    for (const doc of subsSnap.docs) {
        const d = doc.data();
        const userId = String(d.userId ?? '');
        if (!userId || latestSubByUser.has(userId))
            continue;
        const expiryIso = (0, rbac_1.toIso)(d.expiryDate);
        const isExpired = d.status === 'expired' || (expiryIso ? new Date(expiryIso).getTime() <= nowMs : false);
        latestSubByUser.set(userId, {
            packageName: String(d.packageName ?? d.packageId ?? ''),
            status: d.status === 'active' && isExpired ? 'expired' : String(d.status ?? ''),
        });
    }
    const search = params.search?.trim().toLowerCase() ?? '';
    const items = usersSnap.docs
        .filter((doc) => String(doc.data().role ?? 'investor') === 'investor')
        .map((doc) => {
        const d = doc.data();
        const sub = latestSubByUser.get(doc.id);
        return {
            uid: doc.id,
            firstName: String(d.firstName ?? ''),
            lastName: String(d.lastName ?? ''),
            email: String(d.email ?? ''),
            phoneNumber: String(d.phoneNumber ?? ''),
            country: String(d.country ?? ''),
            kycStatus: String(d.kycStatus ?? 'not_submitted'),
            accountStatus: String(d.accountStatus ?? 'active'),
            activePackageName: sub?.packageName ?? null,
            subscriptionStatus: sub?.status ?? null,
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    })
        .filter((item) => {
        if (params.status && item.accountStatus !== params.status)
            return false;
        if (params.kycStatus && item.kycStatus !== params.kycStatus)
            return false;
        if (search) {
            const hay = `${item.uid} ${item.firstName} ${item.lastName} ${item.email} ${item.phoneNumber}`.toLowerCase();
            if (!hay.includes(search))
                return false;
        }
        return true;
    });
    return { items };
});
exports.adminGetInvestorDetail = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_investors');
    const data = (request.data ?? {});
    const uid = data.uid?.trim() ?? '';
    if (!uid) {
        throw new https_1.HttpsError('invalid-argument', 'Investor uid is required.');
    }
    const userSnap = await firebase_1.db.collection('users').doc(uid).get();
    if (!userSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Investor not found.');
    }
    const u = userSnap.data();
    const [walletSnap, subsSnap, invSnap, txSnap, wdSnap, kycSnap, secEventsSnap, bankAccountsSnap, referralWalletSnap, referralsSnap, accountRequestsSnap,] = await Promise.all([
        firebase_1.db.collection('wallets').doc(uid).get(),
        firebase_1.db.collection('subscriptions').where('userId', '==', uid).orderBy('createdAt', 'desc').get(),
        firebase_1.db.collection('investments').where('userId', '==', uid).orderBy('createdAt', 'desc').get(),
        firebase_1.db.collection('wallet_transactions').where('userId', '==', uid).orderBy('createdAt', 'desc').limit(100).get(),
        firebase_1.db.collection('withdrawals').where('userId', '==', uid).orderBy('requestedAt', 'desc').get(),
        firebase_1.db.collection('kyc_records').doc(uid).get(),
        firebase_1.db.collection('security_events').where('userId', '==', uid).orderBy('createdAt', 'desc').limit(50).get(),
        firebase_1.db.collection('bank_accounts').where('userId', '==', uid).get(),
        firebase_1.db.collection('referral_wallets').doc(uid).get(),
        firebase_1.db.collection('referrals').where('referrerId', '==', uid).get(),
        firebase_1.db.collection('account_requests').where('userId', '==', uid).get(),
    ]);
    const nowMs = Date.now();
    const subscriptions = subsSnap.docs.map((doc) => {
        const d = doc.data();
        const expiryIso = (0, rbac_1.toIso)(d.expiryDate);
        const status = d.status === 'active' && expiryIso && new Date(expiryIso).getTime() <= nowMs
            ? 'expired'
            : String(d.status ?? '');
        return {
            id: doc.id,
            userId: uid,
            packageId: String(d.packageId ?? ''),
            packageName: String(d.packageName ?? d.packageId ?? ''),
            pricePaid: Number(d.pricePaid ?? 0),
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            validityMonths: Number(d.validityMonths ?? 0),
            startDate: (0, rbac_1.toIso)(d.startDate),
            expiryDate: expiryIso,
            status,
            paymentReference: d.paymentReference ?? null,
        };
    });
    const activeSub = subscriptions.find((s) => s.status === 'active') ?? subscriptions[0] ?? null;
    const w = walletSnap.exists ? walletSnap.data() : null;
    const wallet = w
        ? {
            availableNgn: Number(w.availableNgn ?? 0),
            availableUsd: Number(w.availableUsd ?? 0),
            allocatedCapitalNgn: Number(w.allocatedCapitalNgn ?? 0),
            allocatedCapitalUsd: Number(w.allocatedCapitalUsd ?? 0),
            currentEquityNgn: Number(w.currentEquityNgn ?? 0),
            currentEquityUsd: Number(w.currentEquityUsd ?? 0),
            reportedProfitLossNgn: Number(w.reportedProfitLossNgn ?? 0),
            reportedProfitLossUsd: Number(w.reportedProfitLossUsd ?? 0),
            eligibleProfitNgn: Number(w.eligibleProfitNgn ?? 0),
            eligibleProfitUsd: Number(w.eligibleProfitUsd ?? 0),
            pendingDepositsNgn: Number(w.pendingDepositsNgn ?? 0),
            pendingDepositsUsd: Number(w.pendingDepositsUsd ?? 0),
            pendingWithdrawalsNgn: Number(w.pendingWithdrawalsNgn ?? 0),
            pendingWithdrawalsUsd: Number(w.pendingWithdrawalsUsd ?? 0),
        }
        : null;
    const investments = invSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            reference: String(d.reference ?? doc.id),
            userId: uid,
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
    });
    const transactions = txSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            userId: uid,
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
    });
    const withdrawals = wdSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            reference: String(d.reference ?? doc.id),
            userId: uid,
            type: (d.type === 'capital' ? 'capital' : 'profit'),
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            amount: Number(d.amount ?? 0),
            status: String(d.status ?? ''),
            destinationSummary: String(d.destinationSummary ?? ''),
            requestedAt: (0, rbac_1.toIso)(d.requestedAt),
            paidAt: (0, rbac_1.toIso)(d.paidAt),
            rejectionReason: d.rejectionReason ?? null,
            investmentId: d.investmentId ?? null,
        };
    });
    let kyc = null;
    if (kycSnap.exists) {
        const k = kycSnap.data();
        const [frontUrl, backUrl, selfieUrl] = await Promise.all([
            getSignedUrlSafe(k.frontStoragePath),
            getSignedUrlSafe(k.backStoragePath),
            getSignedUrlSafe(k.selfieStoragePath),
        ]);
        kyc = {
            uid,
            investorName: `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim() || String(u.email ?? uid),
            investorEmail: String(u.email ?? ''),
            status: String(k.status ?? 'not_submitted'),
            documentType: k.documentType ?? null,
            submittedAt: (0, rbac_1.toIso)(k.submittedAt),
            reviewedAt: (0, rbac_1.toIso)(k.reviewedAt),
            rejectionReason: k.rejectionReason ?? null,
            frontUrl,
            backUrl,
            selfieUrl,
        };
    }
    const securityEvents = secEventsSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            eventType: String(d.eventType ?? ''),
            description: String(d.description ?? ''),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    });
    const bankAccounts = bankAccountsSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            bankCode: String(d.bankCode ?? ''),
            bankName: String(d.bankName ?? ''),
            accountNumber: String(d.accountNumber ?? ''),
            accountName: String(d.accountName ?? ''),
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            isDefault: Boolean(d.isDefault),
            isVerified: Boolean(d.isVerified),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    });
    const rw = referralWalletSnap.exists ? referralWalletSnap.data() : null;
    const referralWallets = rw
        ? {
            directReferral: (0, referralLogic_1.normalizeReferralBucket)(rw.directReferral),
            profitShare: (0, referralLogic_1.normalizeReferralBucket)(rw.profitShare),
        }
        : null;
    let activeReferralsCount = 0;
    for (const doc of referralsSnap.docs) {
        const rd = doc.data();
        if (rd.subscriptionStatus === 'active' || rd.investmentStatus === 'active') {
            activeReferralsCount += 1;
        }
    }
    const referralStats = {
        totalReferrals: referralsSnap.size,
        activeReferrals: activeReferralsCount,
        referralCode: u.referralCode ?? null,
        referredBy: u.referredBy ?? null,
        referredByCode: u.referredByCode ?? null,
    };
    const accountRequests = accountRequestsSnap.docs
        .map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            userId: uid,
            type: String(d.type ?? ''),
            newEmail: d.newEmail ?? null,
            reason: d.reason ?? null,
            status: String(d.status ?? 'pending'),
            resolutionReason: d.resolutionReason ?? null,
            resolvedBy: d.resolvedBy ?? null,
            resolvedAt: (0, rbac_1.toIso)(d.resolvedAt),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    })
        .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));
    return {
        profile: {
            uid,
            firstName: String(u.firstName ?? ''),
            lastName: String(u.lastName ?? ''),
            email: String(u.email ?? ''),
            phoneNumber: String(u.phoneNumber ?? ''),
            country: String(u.country ?? ''),
            kycStatus: String(u.kycStatus ?? 'not_submitted'),
            accountStatus: String(u.accountStatus ?? 'active'),
            activePackageName: activeSub?.packageName ?? null,
            subscriptionStatus: activeSub?.status ?? null,
            createdAt: (0, rbac_1.toIso)(u.createdAt),
            address: u.address ?? null,
            emailVerified: Boolean(u.emailVerified),
            phoneVerified: Boolean(u.phoneVerified),
        },
        wallet,
        subscriptions,
        investments,
        transactions,
        withdrawals,
        kyc,
        securityEvents,
        bankAccounts,
        referralWallets,
        referralStats,
        accountRequests,
    };
});
exports.adminUpdateInvestorStatus = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_investor_status');
    const data = (request.data ?? {});
    const uid = data.uid?.trim() ?? '';
    const accountStatus = data.accountStatus;
    const reason = data.reason?.trim() ?? '';
    if (!uid) {
        throw new https_1.HttpsError('invalid-argument', 'Investor uid is required.');
    }
    if (accountStatus !== 'active' && accountStatus !== 'suspended') {
        throw new https_1.HttpsError('invalid-argument', 'accountStatus must be active or suspended.');
    }
    if (!reason) {
        throw new https_1.HttpsError('invalid-argument', 'A reason is required to update account status.');
    }
    const userRef = firebase_1.db.collection('users').doc(uid);
    const userSnap = await userRef.get();
    if (!userSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Investor not found.');
    }
    const previousStatus = String(userSnap.data()?.accountStatus ?? 'active');
    await userRef.update({
        accountStatus,
        updatedAt: firebase_1.Timestamp.now(),
    });
    try {
        await firebase_1.auth.updateUser(uid, { disabled: accountStatus === 'suspended' });
    }
    catch (err) {
        console.warn('Unable to sync Auth disabled state for investor:', uid, err);
    }
    await Promise.all([
        (0, helpers_1.writeNotification)({
            userId: uid,
            title: accountStatus === 'suspended' ? 'Account Suspended' : 'Account Reactivated',
            body: accountStatus === 'suspended'
                ? `Your account has been suspended. Reason: ${reason}`
                : 'Your account has been reactivated and is now in good standing.',
            category: 'security',
            relatedRoute: '/profile',
            relatedId: uid,
        }),
        (0, rbac_1.writeAdminAuditLog)({
            actorId: actorUid,
            actorRole,
            action: accountStatus === 'suspended' ? 'investor_suspended' : 'investor_reactivated',
            targetCollection: 'users',
            targetId: uid,
            reason,
            metadata: { previousStatus, newStatus: accountStatus },
        }),
    ]);
    return { ok: true };
});
exports.adminListKycQueue = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'review_kyc');
    const params = (request.data ?? {});
    const [kycSnap, usersSnap] = await Promise.all([
        firebase_1.db.collection('kyc_records').orderBy('submittedAt', 'desc').get(),
        firebase_1.db.collection('users').get(),
    ]);
    const userMap = new Map();
    for (const doc of usersSnap.docs) {
        const u = doc.data();
        const name = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim() || String(u.email ?? doc.id);
        userMap.set(doc.id, { name, email: String(u.email ?? '') });
    }
    const filteredDocs = kycSnap.docs.filter((doc) => {
        if (!params.status)
            return true;
        return String(doc.data().status ?? '') === params.status;
    });
    const items = await Promise.all(filteredDocs.map(async (doc) => {
        const d = doc.data();
        const user = userMap.get(doc.id);
        const [frontUrl, backUrl, selfieUrl] = await Promise.all([
            getSignedUrlSafe(d.frontStoragePath),
            getSignedUrlSafe(d.backStoragePath),
            getSignedUrlSafe(d.selfieStoragePath),
        ]);
        return {
            uid: doc.id,
            investorName: user?.name ?? doc.id,
            investorEmail: user?.email ?? '',
            status: String(d.status ?? 'under_review'),
            documentType: d.documentType ?? null,
            submittedAt: (0, rbac_1.toIso)(d.submittedAt),
            reviewedAt: (0, rbac_1.toIso)(d.reviewedAt),
            rejectionReason: d.rejectionReason ?? null,
            frontUrl,
            backUrl,
            selfieUrl,
        };
    }));
    return { items };
});
exports.adminReviewKyc = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'review_kyc');
    const data = (request.data ?? {});
    const uid = data.uid?.trim() ?? '';
    const decision = data.decision;
    const rejectionReason = data.rejectionReason?.trim() ?? '';
    if (!uid) {
        throw new https_1.HttpsError('invalid-argument', 'Investor uid is required.');
    }
    if (decision !== 'verified' && decision !== 'rejected') {
        throw new https_1.HttpsError('invalid-argument', 'Decision must be verified or rejected.');
    }
    if (decision === 'rejected' && !rejectionReason) {
        throw new https_1.HttpsError('invalid-argument', 'Rejection reason is required when rejecting KYC.');
    }
    const kycRef = firebase_1.db.collection('kyc_records').doc(uid);
    const userRef = firebase_1.db.collection('users').doc(uid);
    const nowTs = firebase_1.Timestamp.now();
    const userSnap = await firebase_1.db.runTransaction(async (trx) => {
        const [kycSnap, uSnap] = await Promise.all([trx.get(kycRef), trx.get(userRef)]);
        if (!kycSnap.exists) {
            throw new https_1.HttpsError('not-found', 'KYC submission not found.');
        }
        if (!uSnap.exists) {
            throw new https_1.HttpsError('not-found', 'Investor user record not found.');
        }
        trx.update(kycRef, {
            status: decision,
            reviewedAt: nowTs,
            reviewedBy: actorUid,
            rejectionReason: decision === 'rejected' ? rejectionReason : null,
        });
        trx.update(userRef, {
            kycStatus: decision,
            updatedAt: nowTs,
        });
        return uSnap;
    });
    await Promise.all([
        (0, helpers_1.writeNotification)({
            userId: uid,
            title: decision === 'verified' ? 'KYC Verification Approved' : 'KYC Verification Rejected',
            body: decision === 'verified'
                ? 'Your identity verification has been approved.'
                : `Your KYC submission was rejected: ${rejectionReason}`,
            category: 'security',
            relatedRoute: '/kyc',
            relatedId: uid,
        }),
        (0, rbac_1.writeAdminAuditLog)({
            actorId: actorUid,
            actorRole,
            action: decision === 'verified' ? 'kyc_approved' : 'kyc_rejected',
            targetCollection: 'kyc_records',
            targetId: uid,
            reason: decision === 'rejected' ? rejectionReason : null,
            metadata: { decision },
        }),
    ]);
    const email = userSnap.data()?.email;
    const firstName = userSnap.data()?.firstName ?? 'Investor';
    if (email) {
        await (0, resend_1.sendResendEmailSafe)({
            to: email,
            subject: decision === 'verified'
                ? 'XperienceFx Identity Verification Approved'
                : 'XperienceFx Identity Verification Update',
            html: (0, resend_1.buildTransactionalEmailHtml)({
                heading: decision === 'verified' ? 'KYC Verification Approved' : 'KYC Verification Rejected',
                greeting: `Hello ${firstName},`,
                bodyLines: decision === 'verified'
                    ? ['Your identity verification has been reviewed and approved.']
                    : [
                        'Your identity verification submission could not be approved at this time.',
                        `Reason: ${rejectionReason}`,
                        'Please submit updated documents from your profile.',
                    ],
            }),
        });
    }
    return { ok: true };
});
exports.adminListAccountRequests = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_investors');
    const params = (request.data ?? {});
    const [reqSnap, usersSnap] = await Promise.all([
        firebase_1.db.collection('account_requests').orderBy('createdAt', 'desc').limit(200).get(),
        firebase_1.db.collection('users').get(),
    ]);
    const userMap = new Map();
    for (const doc of usersSnap.docs) {
        const u = doc.data();
        const name = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim() || String(u.email ?? doc.id);
        userMap.set(doc.id, { name, email: String(u.email ?? '') });
    }
    const items = reqSnap.docs
        .map((doc) => {
        const d = doc.data();
        const userId = String(d.userId ?? '');
        const user = userMap.get(userId);
        return {
            id: doc.id,
            userId,
            investorName: user?.name ?? userId,
            investorEmail: user?.email ?? '',
            type: String(d.type ?? ''),
            newEmail: d.newEmail ?? null,
            reason: d.reason ?? null,
            status: String(d.status ?? 'pending'),
            resolutionReason: d.resolutionReason ?? null,
            resolvedBy: d.resolvedBy ?? null,
            resolvedAt: (0, rbac_1.toIso)(d.resolvedAt),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    })
        .filter((item) => {
        if (params.status && item.status !== params.status)
            return false;
        if (params.type && item.type !== params.type)
            return false;
        return true;
    });
    return { items };
});
exports.adminResolveAccountRequest = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_investor_status');
    const data = (request.data ?? {});
    const requestId = data.requestId?.trim() ?? '';
    const decision = data.decision;
    const reason = data.reason?.trim() ?? '';
    if (!requestId) {
        throw new https_1.HttpsError('invalid-argument', 'requestId is required.');
    }
    if (decision !== 'approved' && decision !== 'rejected') {
        throw new https_1.HttpsError('invalid-argument', 'decision must be approved or rejected.');
    }
    if (!reason) {
        throw new https_1.HttpsError('invalid-argument', 'Audit reason is required.');
    }
    const reqRef = firebase_1.db.collection('account_requests').doc(requestId);
    const reqSnap = await reqRef.get();
    if (!reqSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Account request not found.');
    }
    const reqData = reqSnap.data();
    const currentStatus = String(reqData.status ?? 'pending');
    if (currentStatus === 'approved' || currentStatus === 'rejected') {
        throw new https_1.HttpsError('failed-precondition', 'This account request has already been resolved.');
    }
    const targetUserId = String(reqData.userId ?? '');
    const reqType = String(reqData.type ?? '');
    const nowTs = firebase_1.Timestamp.now();
    await reqRef.update({
        status: decision,
        resolutionReason: reason,
        resolvedBy: actorUid,
        resolvedAt: nowTs,
        updatedAt: nowTs,
    });
    if (targetUserId && reqType === 'account_closure') {
        if (decision === 'approved') {
            await firebase_1.db.collection('users').doc(targetUserId).update({
                accountStatus: 'closed',
                updatedAt: nowTs,
            });
            try {
                await firebase_1.auth.updateUser(targetUserId, { disabled: true });
            }
            catch (err) {
                console.warn('Unable to disable Auth user for closed account:', targetUserId, err);
            }
        }
        else {
            await firebase_1.db.collection('users').doc(targetUserId).update({
                accountStatus: 'active',
                updatedAt: nowTs,
            });
        }
    }
    const sideEffects = [
        (0, rbac_1.writeAdminAuditLog)({
            actorId: actorUid,
            actorRole,
            action: `account_request_${decision}`,
            targetCollection: 'account_requests',
            targetId: requestId,
            reason,
            metadata: { targetUserId, type: reqType, decision },
        }),
    ];
    if (targetUserId) {
        sideEffects.push((0, helpers_1.writeNotification)({
            userId: targetUserId,
            title: decision === 'approved'
                ? 'Account Request Approved'
                : 'Account Request Declined',
            body: decision === 'approved'
                ? `Your ${reqType.replace('_', ' ')} request has been approved.`
                : `Your ${reqType.replace('_', ' ')} request was declined: ${reason}`,
            category: 'security',
            relatedRoute: '/settings',
            relatedId: requestId,
        }));
    }
    await Promise.all(sideEffects);
    return { ok: true, status: decision };
});
//# sourceMappingURL=investors.js.map