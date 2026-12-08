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
exports.verifyPhoneOtp = exports.sendPhoneOtp = void 0;
exports.sendTermiiSms = sendTermiiSms;
exports.createAndSendPhoneOtpChallenge = createAndSendPhoneOtpChallenge;
const crypto = __importStar(require("crypto"));
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const helpers_1 = require("../utils/helpers");
const OTP_TTL_MS = 10 * 60 * 1000;
const MAX_OTP_ATTEMPTS = 5;
async function sendTermiiSms(params) {
    const apiKey = (0, secrets_1.getSecretValue)(secrets_1.termiiApiKey, 'TERMII_API_KEY');
    const senderId = (0, secrets_1.getSecretValue)(secrets_1.termiiSenderId, 'TERMII_SENDER_ID');
    if (!apiKey || !senderId) {
        throw new https_1.HttpsError('failed-precondition', 'SMS OTP service is not configured yet.');
    }
    const normalizedPhone = params.to.replace(/^\+/, '').replace(/\s+/g, '');
    const channel = senderId.toLowerCase() === 'n-alert' ? 'dnd' : 'generic';
    const response = await fetch('https://v3.api.termii.com/api/sms/send', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
            to: normalizedPhone,
            from: senderId,
            sms: params.message,
            type: 'plain',
            channel,
            api_key: apiKey,
        }),
    });
    if (!response.ok) {
        const errText = await response.text().catch(() => '');
        console.error('Termii SMS error:', response.status, errText);
        throw new https_1.HttpsError('internal', 'Unable to send SMS verification code right now.');
    }
}
async function createAndSendPhoneOtpChallenge(params) {
    const cleanPhone = params.phoneNumber.trim();
    if (cleanPhone.length < 8 || cleanPhone.length > 20) {
        throw new https_1.HttpsError('invalid-argument', 'Please provide a valid phone number.');
    }
    const otpCode = String(crypto.randomInt(100000, 999999));
    const otpHash = (0, helpers_1.hashSecret)(otpCode);
    const expiresAt = new Date(Date.now() + OTP_TTL_MS);
    // Send SMS first so missing Termii secrets fail before persisting challenge.
    await sendTermiiSms({
        to: cleanPhone,
        message: `Your XperienceFx verification code is ${otpCode}. It expires in 10 minutes. Do not share this code.`,
    });
    const challengeRef = firebase_1.db.collection('otp_challenges').doc();
    await challengeRef.set({
        userId: params.uid,
        channel: 'sms',
        purpose: params.purpose,
        target: cleanPhone,
        otpHash,
        attempts: 0,
        used: false,
        createdAt: firebase_1.Timestamp.now(),
        expiresAt: firebase_1.Timestamp.fromDate(expiresAt),
    });
    return {
        challengeId: challengeRef.id,
        expiresAt: expiresAt.toISOString(),
    };
}
exports.sendPhoneOtp = (0, https_1.onCall)({ secrets: [secrets_1.termiiApiKey, secrets_1.termiiSenderId] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const userSnap = await firebase_1.db.collection('users').doc(uid).get();
    const userPhone = userSnap.data()?.phoneNumber;
    const targetPhone = data.phoneNumber?.trim() || userPhone;
    if (!targetPhone) {
        throw new https_1.HttpsError('invalid-argument', 'Phone number is required.');
    }
    const purpose = data.purpose === 'phone_change' ? 'phone_change' : 'phone_verification';
    return createAndSendPhoneOtpChallenge({
        uid,
        phoneNumber: targetPhone,
        purpose,
    });
});
exports.verifyPhoneOtp = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const otpCode = data.otpCode?.trim();
    if (!otpCode || !/^\d{6}$/.test(otpCode)) {
        throw new https_1.HttpsError('invalid-argument', 'Enter a valid 6-digit verification code.');
    }
    let challengeSnap;
    if (data.challengeId) {
        challengeSnap = await firebase_1.db.collection('otp_challenges').doc(data.challengeId).get();
    }
    else {
        const activeSnap = await firebase_1.db
            .collection('otp_challenges')
            .where('userId', '==', uid)
            .where('channel', '==', 'sms')
            .where('used', '==', false)
            .get();
        if (activeSnap.empty) {
            throw new https_1.HttpsError('not-found', 'No active verification code found. Please request a new one.');
        }
        const sorted = [...activeSnap.docs].sort((a, b) => {
            const aMs = a.data().createdAt?.toMillis?.() ?? 0;
            const bMs = b.data().createdAt?.toMillis?.() ?? 0;
            return bMs - aMs;
        });
        challengeSnap = sorted[0];
    }
    if (!challengeSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Verification challenge not found.');
    }
    const challenge = challengeSnap.data();
    if (challenge.userId !== uid) {
        throw new https_1.HttpsError('permission-denied', 'You cannot verify this challenge.');
    }
    if (challenge.used === true) {
        throw new https_1.HttpsError('failed-precondition', 'This verification code has already been used.');
    }
    const expiresAt = challenge.expiresAt.toDate();
    if (Date.now() > expiresAt.getTime()) {
        throw new https_1.HttpsError('deadline-exceeded', 'This verification code has expired. Please request a new one.');
    }
    const attempts = Number(challenge.attempts ?? 0);
    if (attempts >= MAX_OTP_ATTEMPTS) {
        throw new https_1.HttpsError('resource-exhausted', 'Too many failed attempts. Please request a new code.');
    }
    const isMatch = (0, helpers_1.verifyHashedSecret)(otpCode, String(challenge.otpHash));
    if (!isMatch) {
        await challengeSnap.ref.update({ attempts: attempts + 1 });
        throw new https_1.HttpsError('invalid-argument', 'Invalid verification code.');
    }
    const batch = firebase_1.db.batch();
    batch.update(challengeSnap.ref, {
        used: true,
        verifiedAt: firebase_1.Timestamp.now(),
    });
    const userUpdate = {
        phoneVerified: true,
    };
    if (challenge.purpose === 'phone_change' && typeof challenge.target === 'string') {
        userUpdate.phoneNumber = challenge.target;
    }
    batch.update(firebase_1.db.collection('users').doc(uid), userUpdate);
    await batch.commit();
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: 'investor',
        action: 'phone_otp_verified',
        targetCollection: 'users',
        targetId: uid,
        metadata: { purpose: challenge.purpose },
    });
    return { verified: true };
});
//# sourceMappingURL=termii.js.map