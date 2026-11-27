"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.submitSupportRequest = exports.requestAccountClosure = exports.requestPhoneChange = exports.requestEmailChange = exports.bootstrapUserProfile = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
const termii_1 = require("../notifications/termii");
exports.bootstrapUserProfile = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const authUser = await firebase_1.auth.getUser(uid);
    const email = authUser.email ?? '';
    const firstName = data.firstName?.trim() || 'Investor';
    const lastName = data.lastName?.trim() || '';
    const phoneNumber = data.phoneNumber?.trim() || authUser.phoneNumber || '';
    const country = data.country?.trim() || 'Nigeria';
    const userRef = firebase_1.db.collection('users').doc(uid);
    const walletRef = firebase_1.db.collection('wallets').doc(uid);
    await firebase_1.db.runTransaction(async (trx) => {
        const [userSnap, walletSnap] = await Promise.all([trx.get(userRef), trx.get(walletRef)]);
        const now = firebase_1.Timestamp.now();
        if (!userSnap.exists) {
            trx.set(userRef, {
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
                notificationPreferences: {
                    pushEnabled: true,
                    emailEnabled: true,
                    performanceAlerts: true,
                    marketingEnabled: false,
                },
                createdAt: now,
            });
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
    });
    return { initialized: true };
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
    const ref = await firebase_1.db.collection('support_requests').add({
        userId: uid,
        subject,
        message,
        status: 'open',
        createdAt: firebase_1.Timestamp.now(),
    });
    return { ticketId: ref.id };
});
//# sourceMappingURL=user.js.map