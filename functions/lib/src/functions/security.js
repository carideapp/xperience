"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.submitKyc = exports.revokeSession = exports.regenerateRecoveryCodes = exports.disableTotp = exports.enrollTotp = exports.manageTransactionPin = void 0;
const crypto = __importStar(require("crypto"));
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
function generateRecoveryCodesList(count = 8) {
    const codes = [];
    for (let i = 0; i < count; i++) {
        const raw = crypto.randomBytes(4).toString('hex').toUpperCase();
        codes.push(`${raw.slice(0, 4)}-${raw.slice(4)}`);
    }
    return codes;
}
exports.manageTransactionPin = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const newPin = data.newPin?.trim();
    if (!newPin || !/^\d{4,6}$/.test(newPin)) {
        throw new https_1.HttpsError('invalid-argument', 'Transaction PIN must be 4 to 6 digits.');
    }
    const secRef = firebase_1.db.collection('user_security').doc(uid);
    const secSnap = await secRef.get();
    const existingHash = secSnap.data()?.transactionPinHash;
    if (existingHash) {
        const currentPin = data.currentPin?.trim();
        if (!currentPin || !(0, helpers_1.verifyHashedSecret)(currentPin, existingHash)) {
            throw new https_1.HttpsError('permission-denied', 'Current Transaction PIN is incorrect.');
        }
    }
    const newHash = (0, helpers_1.hashSecret)(newPin);
    await secRef.set({
        userId: uid,
        transactionPinHash: newHash,
        transactionPinEnabled: true,
        updatedAt: firebase_1.Timestamp.now(),
    }, { merge: true });
    await firebase_1.db.collection('users').doc(uid).set({
        securitySummary: {
            transactionPinEnabled: true,
        },
    }, { merge: true });
    await firebase_1.db.collection('security_events').add({
        userId: uid,
        eventType: existingHash ? 'pin_changed' : 'pin_created',
        description: existingHash ? 'Transaction PIN updated' : 'Transaction PIN enabled',
        createdAt: firebase_1.Timestamp.now(),
    });
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: 'investor',
        action: existingHash ? 'transaction_pin_changed' : 'transaction_pin_set',
        targetCollection: 'user_security',
        targetId: uid,
    });
    const userSnap = await firebase_1.db.collection('users').doc(uid).get();
    const email = userSnap.data()?.email;
    if (email) {
        await (0, resend_1.sendResendEmailSafe)({
            to: email,
            subject: 'XperienceFx Security Alert: Transaction PIN Updated',
            html: (0, resend_1.buildTransactionalEmailHtml)({
                heading: 'Transaction PIN Updated',
                greeting: 'Hello,',
                bodyLines: ['Your XperienceFx Transaction PIN was recently set or updated.'],
            }),
        });
    }
    return { updated: true };
});
exports.enrollTotp = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const secRef = firebase_1.db.collection('user_security').doc(uid);
    if (data.action === 'begin') {
        const userSnap = await firebase_1.db.collection('users').doc(uid).get();
        const email = userSnap.data()?.email || uid;
        const secretKey = (0, helpers_1.generateBase32Secret)(20);
        const issuer = 'XperienceFx';
        const otpAuthUri = `otpauth://totp/${encodeURIComponent(issuer)}:${encodeURIComponent(email)}` +
            `?secret=${secretKey}&issuer=${encodeURIComponent(issuer)}&algorithm=SHA1&digits=6&period=30`;
        await secRef.set({
            userId: uid,
            pendingTotpSecret: secretKey,
            updatedAt: firebase_1.Timestamp.now(),
        }, { merge: true });
        return { secretKey, otpAuthUri };
    }
    if (data.action === 'confirm') {
        const code = data.code?.trim();
        if (!code) {
            throw new https_1.HttpsError('invalid-argument', 'Verification code is required.');
        }
        const secSnap = await secRef.get();
        const pendingSecret = secSnap.data()?.pendingTotpSecret;
        if (!pendingSecret) {
            throw new https_1.HttpsError('failed-precondition', 'No pending 2FA enrollment found.');
        }
        if (!(0, helpers_1.verifyTotpCode)(pendingSecret, code)) {
            throw new https_1.HttpsError('invalid-argument', 'Invalid authenticator code.');
        }
        const recoveryCodes = generateRecoveryCodesList(8);
        const recoveryCodeHashes = recoveryCodes.map((c) => (0, helpers_1.hashSecret)(c));
        await secRef.set({
            totpSecret: pendingSecret,
            pendingTotpSecret: null,
            mfaEnabled: true,
            recoveryCodeHashes,
            updatedAt: firebase_1.Timestamp.now(),
        }, { merge: true });
        await firebase_1.db.collection('users').doc(uid).set({
            securitySummary: {
                mfaEnabled: true,
                unusedRecoveryCodesCount: recoveryCodes.length,
            },
        }, { merge: true });
        await firebase_1.db.collection('security_events').add({
            userId: uid,
            eventType: 'mfa_enabled',
            description: 'Two-factor authentication enabled',
            createdAt: firebase_1.Timestamp.now(),
        });
        return { recoveryCodes };
    }
    throw new https_1.HttpsError('invalid-argument', 'Action must be begin or confirm.');
});
exports.disableTotp = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const code = data.code?.trim();
    if (!code) {
        throw new https_1.HttpsError('invalid-argument', 'Authenticator or recovery code is required.');
    }
    const secRef = firebase_1.db.collection('user_security').doc(uid);
    const secSnap = await secRef.get();
    const sec = secSnap.data();
    if (!sec?.mfaEnabled || !sec?.totpSecret) {
        throw new https_1.HttpsError('failed-precondition', 'Two-factor authentication is not enabled.');
    }
    const totpValid = (0, helpers_1.verifyTotpCode)(String(sec.totpSecret), code);
    const hashes = Array.isArray(sec.recoveryCodeHashes)
        ? sec.recoveryCodeHashes
        : [];
    const recoveryValid = hashes.some((h) => (0, helpers_1.verifyHashedSecret)(code.toUpperCase(), h));
    if (!totpValid && !recoveryValid) {
        throw new https_1.HttpsError('permission-denied', 'Invalid verification code.');
    }
    await secRef.set({
        mfaEnabled: false,
        totpSecret: null,
        recoveryCodeHashes: [],
        updatedAt: firebase_1.Timestamp.now(),
    }, { merge: true });
    await firebase_1.db.collection('users').doc(uid).set({
        securitySummary: {
            mfaEnabled: false,
            unusedRecoveryCodesCount: 0,
        },
    }, { merge: true });
    await firebase_1.db.collection('security_events').add({
        userId: uid,
        eventType: 'mfa_disabled',
        description: 'Two-factor authentication disabled',
        createdAt: firebase_1.Timestamp.now(),
    });
    return { disabled: true };
});
exports.regenerateRecoveryCodes = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const secRef = firebase_1.db.collection('user_security').doc(uid);
    const secSnap = await secRef.get();
    if (!secSnap.data()?.mfaEnabled) {
        throw new https_1.HttpsError('failed-precondition', 'Enable 2FA before regenerating recovery codes.');
    }
    const recoveryCodes = generateRecoveryCodesList(8);
    const recoveryCodeHashes = recoveryCodes.map((c) => (0, helpers_1.hashSecret)(c));
    await secRef.set({
        recoveryCodeHashes,
        updatedAt: firebase_1.Timestamp.now(),
    }, { merge: true });
    await firebase_1.db.collection('users').doc(uid).set({
        securitySummary: {
            unusedRecoveryCodesCount: recoveryCodes.length,
        },
    }, { merge: true });
    return { recoveryCodes };
});
exports.revokeSession = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    if (data.revokeAllOthers) {
        const sessions = await firebase_1.db.collection('user_sessions').where('userId', '==', uid).get();
        const batch = firebase_1.db.batch();
        for (const doc of sessions.docs) {
            if (doc.data().isCurrent !== true) {
                batch.delete(doc.ref);
            }
        }
        await batch.commit();
        return { revoked: true };
    }
    const sessionId = data.sessionId?.trim();
    if (!sessionId) {
        throw new https_1.HttpsError('invalid-argument', 'sessionId is required.');
    }
    const snap = await firebase_1.db.collection('user_sessions').doc(sessionId).get();
    if (!snap.exists || snap.data().userId !== uid) {
        throw new https_1.HttpsError('not-found', 'Session not found.');
    }
    await snap.ref.delete();
    return { revoked: true };
});
exports.submitKyc = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const documentType = data.documentType?.trim();
    const frontPath = data.frontStoragePath?.trim();
    if (!documentType || !frontPath) {
        throw new https_1.HttpsError('invalid-argument', 'Document type and front document upload are required.');
    }
    const expectedPrefix = `kyc_documents/${uid}/`;
    if (!frontPath.startsWith(expectedPrefix)) {
        throw new https_1.HttpsError('permission-denied', 'Invalid KYC document path.');
    }
    const nowTs = firebase_1.Timestamp.now();
    await firebase_1.db.collection('kyc_records').doc(uid).set({
        userId: uid,
        status: 'under_review',
        documentType,
        frontStoragePath: frontPath,
        backStoragePath: data.backStoragePath?.trim() ?? null,
        selfieStoragePath: data.selfieStoragePath?.trim() ?? null,
        submittedAt: nowTs,
        reviewedAt: null,
        rejectionReason: null,
    });
    await firebase_1.db.collection('users').doc(uid).update({
        kycStatus: 'under_review',
    });
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: 'investor',
        action: 'kyc_submitted',
        targetCollection: 'kyc_records',
        targetId: uid,
        metadata: { documentType },
    });
    return { status: 'under_review' };
});
//# sourceMappingURL=security.js.map