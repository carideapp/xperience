"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.submitSupportRequest = exports.requestAccountClosure = exports.requestPhoneChange = exports.requestEmailChange = exports.bootstrapUserProfile = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
const termii_1 = require("../notifications/termii");
const referralLogic_1 = require("../referrals/referralLogic");
const support_1 = require("./support");
exports.bootstrapUserProfile = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const rawReferralCode = data.referralCode?.trim() ?? '';
    let normalizedInputCode = null;
    if (rawReferralCode.length > 0) {
        normalizedInputCode = (0, referralLogic_1.normalizeReferralCode)(rawReferralCode);
        if (!normalizedInputCode) {
            throw new https_1.HttpsError('invalid-argument', 'Please enter a valid referral code (6-16 letters or numbers).');
        }
    }
    const authUser = await firebase_1.auth.getUser(uid);
    const email = authUser.email ?? '';
    const firstName = data.firstName?.trim() || 'Investor';
    const lastName = data.lastName?.trim() || '';
    const phoneNumber = data.phoneNumber?.trim() || authUser.phoneNumber || '';
    const country = data.country?.trim() || 'Nigeria';
    const userRef = firebase_1.db.collection('users').doc(uid);
    const walletRef = firebase_1.db.collection('wallets').doc(uid);
    const referralWalletRef = firebase_1.db.collection('referral_wallets').doc(uid);
    const referralDocRef = firebase_1.db.collection('referrals').doc(uid);
    const candidates = Array.from({ length: 5 }, () => (0, referralLogic_1.generateReferralCodeCandidate)());
    const result = await firebase_1.db.runTransaction(async (trx) => {
        const reads = [
            trx.get(userRef),
            trx.get(walletRef),
            trx.get(referralWalletRef),
            ...candidates.map((c) => trx.get(firebase_1.db.collection('referral_codes').doc(c))),
        ];
        if (normalizedInputCode) {
            reads.push(trx.get(firebase_1.db.collection('referral_codes').doc(normalizedInputCode)));
        }
        const snapshots = await Promise.all(reads);
        const userSnap = snapshots[0];
        const walletSnap = snapshots[1];
        const referralWalletSnap = snapshots[2];
        const candidateSnaps = snapshots.slice(3, 3 + candidates.length);
        const inputCodeSnap = normalizedInputCode ? snapshots[3 + candidates.length] : null;
        let validatedReferrerId = null;
        if (!userSnap.exists && normalizedInputCode) {
            if (!inputCodeSnap || !inputCodeSnap.exists) {
                throw new https_1.HttpsError('invalid-argument', 'Referral code not found.');
            }
            const referrerUid = String(inputCodeSnap.data()?.userId ?? '').trim();
            const attribution = (0, referralLogic_1.validateReferralAttribution)({
                subscriberUid: uid,
                existingReferredBy: null,
                referrerUid,
            });
            if (!attribution.valid) {
                throw new https_1.HttpsError('invalid-argument', attribution.reason ?? 'Invalid referral code.');
            }
            const referrerUserSnap = await trx.get(firebase_1.db.collection('users').doc(referrerUid));
            if (!referrerUserSnap.exists) {
                throw new https_1.HttpsError('invalid-argument', 'Referrer account is unavailable.');
            }
            const refStatus = String(referrerUserSnap.data()?.accountStatus ?? 'active');
            if (refStatus === 'suspended' || refStatus === 'closed') {
                throw new https_1.HttpsError('invalid-argument', 'This referral code is currently inactive.');
            }
            validatedReferrerId = referrerUid;
        }
        const now = firebase_1.Timestamp.now();
        const freeIdx = candidateSnaps.findIndex((s) => !s.exists);
        let assignedReferralCode = null;
        if (!userSnap.exists) {
            if (freeIdx === -1) {
                throw new https_1.HttpsError('internal', 'Unable to assign a referral code. Please try again.');
            }
            assignedReferralCode = candidates[freeIdx];
            const userPayload = {
                uid,
                firstName,
                lastName,
                email,
                phoneNumber,
                country,
                address: null,
                emailVerified: authUser.emailVerified,
                phoneVerified: false,
                kycStatus: 'not_started',
                accountStatus: 'active',
                role: 'investor',
                preferredLanguage: 'en',
                referralCode: assignedReferralCode,
                referredBy: validatedReferrerId,
                referredByCode: validatedReferrerId ? normalizedInputCode : null,
                referredAt: validatedReferrerId ? now : null,
                notificationPreferences: {
                    pushEnabled: true,
                    emailEnabled: true,
                    performanceAlerts: true,
                    marketingEnabled: false,
                },
                createdAt: now,
            };
            trx.set(userRef, userPayload);
            trx.set(firebase_1.db.collection('referral_codes').doc(assignedReferralCode), {
                code: assignedReferralCode,
                userId: uid,
                createdAt: now,
            });
            if (validatedReferrerId && normalizedInputCode) {
                trx.set(referralDocRef, {
                    referrerId: validatedReferrerId,
                    referredUserId: uid,
                    referredDisplayName: `${firstName} ${lastName}`.trim() || 'Investor',
                    referralCodeUsed: normalizedInputCode,
                    registeredAt: now,
                    subscriptionStatus: 'none',
                    selectedPackageId: null,
                    selectedPackageName: null,
                    investmentStatus: 'none',
                    totalEligibleProfitNgn: 0,
                    totalEligibleProfitUsd: 0,
                    totalDirectCommissionNgn: 0,
                    totalDirectCommissionUsd: 0,
                    totalProfitShareCommissionNgn: 0,
                    totalProfitShareCommissionUsd: 0,
                    updatedAt: now,
                });
            }
        }
        else {
            // Existing user: NEVER overwrite referredBy/referredByCode/referredAt.
            // Lazily ensure referralCode exists for legacy users.
            const existingCode = userSnap.data()?.referralCode;
            if (existingCode) {
                assignedReferralCode = existingCode;
            }
            else {
                if (freeIdx === -1) {
                    throw new https_1.HttpsError('internal', 'Unable to assign a referral code. Please try again.');
                }
                assignedReferralCode = candidates[freeIdx];
                trx.update(userRef, { referralCode: assignedReferralCode });
                trx.set(firebase_1.db.collection('referral_codes').doc(assignedReferralCode), {
                    code: assignedReferralCode,
                    userId: uid,
                    createdAt: now,
                });
            }
        }
        if (!walletSnap.exists) {
            trx.set(walletRef, {
                userId: uid,
                availableNgn: 0,
                availableUsd: 0,
                allocatedCapitalNgn: 0,
                allocatedCapitalUsd: 0,
                currentEquityNgn: 0,
                currentEquityUsd: 0,
                reportedProfitLossNgn: 0,
                reportedProfitLossUsd: 0,
                eligibleProfitNgn: 0,
                eligibleProfitUsd: 0,
                pendingDepositsNgn: 0,
                pendingDepositsUsd: 0,
                pendingWithdrawalsNgn: 0,
                pendingWithdrawalsUsd: 0,
                updatedAt: now,
            });
        }
        if (!referralWalletSnap.exists) {
            trx.set(referralWalletRef, (0, referralLogic_1.buildInitialReferralWallet)(uid, now));
        }
        return { referralCode: assignedReferralCode };
    });
    return { initialized: true, referralCode: result.referralCode };
});
exports.requestEmailChange = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const newEmail = data.newEmail?.trim().toLowerCase();
    if (!newEmail || !newEmail.includes('@')) {
        throw new https_1.HttpsError('invalid-argument', 'Please provide a valid email address.');
    }
    const userSnap = await firebase_1.db.collection('users').doc(uid).get();
    const currentEmail = userSnap.data()?.email;
    await firebase_1.db.collection('account_requests').add({
        userId: uid,
        type: 'email_change',
        newEmail,
        status: 'pending_verification',
        createdAt: firebase_1.Timestamp.now(),
    });
    if (currentEmail) {
        await (0, resend_1.sendResendEmailSafe)({
            to: currentEmail,
            subject: 'XperienceFx Email Change Requested',
            html: (0, resend_1.buildTransactionalEmailHtml)({
                heading: 'Email Change Request',
                greeting: 'Hello,',
                bodyLines: [
                    `A request was submitted to change your XperienceFx email address to ${newEmail}.`,
                    'If you did not initiate this request, secure your account immediately.',
                ],
            }),
        });
    }
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: 'investor',
        action: 'email_change_requested',
        targetCollection: 'users',
        targetId: uid,
        metadata: { newEmail },
    });
    return { submitted: true };
});
exports.requestPhoneChange = (0, https_1.onCall)({ secrets: [secrets_1.termiiApiKey, secrets_1.termiiSenderId] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const newPhone = data.newPhone?.trim();
    if (!newPhone || newPhone.length < 8) {
        throw new https_1.HttpsError('invalid-argument', 'Please provide a valid phone number.');
    }
    return (0, termii_1.createAndSendPhoneOtpChallenge)({
        uid,
        phoneNumber: newPhone,
        purpose: 'phone_change',
    });
});
exports.requestAccountClosure = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const reason = data.reason?.trim() || 'User requested closure';
    const activeInvestments = await firebase_1.db
        .collection('investments')
        .where('userId', '==', uid)
        .where('status', 'in', ['pending', 'active', 'withdrawalRequested'])
        .limit(1)
        .get();
    if (!activeInvestments.empty) {
        throw new https_1.HttpsError('failed-precondition', 'Please settle active investments before requesting account closure.');
    }
    await firebase_1.db.collection('users').doc(uid).update({
        accountStatus: 'closure_pending',
    });
    await firebase_1.db.collection('account_requests').add({
        userId: uid,
        type: 'account_closure',
        reason,
        status: 'pending',
        createdAt: firebase_1.Timestamp.now(),
    });
    await (0, helpers_1.writeNotification)({
        userId: uid,
        title: 'Account Closure Requested',
        body: 'Your account closure request has been received for review.',
        category: 'security',
        relatedRoute: '/settings',
    });
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: 'investor',
        action: 'account_closure_requested',
        targetCollection: 'users',
        targetId: uid,
        metadata: { reason },
    });
    return { submitted: true };
});
exports.submitSupportRequest = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const subject = data.subject?.trim();
    const message = data.message?.trim();
    if (!subject || subject.length < 3 || !message || message.length < 5) {
        throw new https_1.HttpsError('invalid-argument', 'Please provide both a subject and message.');
    }
    const [ref, conversation] = await Promise.all([
        firebase_1.db.collection('support_requests').add({
            userId: uid,
            subject,
            message,
            status: 'open',
            createdAt: firebase_1.Timestamp.now(),
        }),
        (0, support_1.createSupportConversationRecord)({
            uid,
            subject: subject.slice(0, 150),
            message: message.slice(0, 2000),
            category: data.category ?? null,
            reference: data.reference ?? null,
        }),
    ]);
    return { ticketId: ref.id, conversationId: conversation.conversationId };
});
//# sourceMappingURL=user.js.map