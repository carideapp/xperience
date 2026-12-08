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
exports.verifyEmailOtp = exports.sendEmailOtp = void 0;
exports.sendResendEmail = sendResendEmail;
exports.sendResendEmailSafe = sendResendEmailSafe;
exports.buildTransactionalEmailHtml = buildTransactionalEmailHtml;
exports.createAndSendEmailOtpChallenge = createAndSendEmailOtpChallenge;
const crypto = __importStar(require("crypto"));
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const helpers_1 = require("../utils/helpers");
const EMAIL_OTP_TTL_MS = 10 * 60 * 1000;
const MAX_EMAIL_OTP_ATTEMPTS = 5;
async function sendResendEmail(payload) {
    const apiKey = (0, secrets_1.getSecretValue)(secrets_1.resendApiKey, 'RESEND_API_KEY');
    const fromEmail = (0, secrets_1.getSecretValue)(secrets_1.resendFromEmail, 'RESEND_FROM_EMAIL');
    if (!apiKey || !fromEmail) {
        throw new https_1.HttpsError('failed-precondition', 'Email service is not configured yet.');
    }
    const response = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
            Authorization: `Bearer ${apiKey}`,
            'Content-Type': 'application/json',
        },
        body: JSON.stringify({
            from: fromEmail,
            to: [payload.to],
            subject: payload.subject,
            html: payload.html,
            text: payload.text,
        }),
    });
    if (!response.ok) {
        const errorBody = await response.text().catch(() => '');
        console.error('Resend API error:', response.status, errorBody);
        throw new https_1.HttpsError('internal', 'Unable to send email at this time.');
    }
    const json = (await response.json());
    return { id: json.id ?? '' };
}
/**
 * Non-blocking email sender for post-transaction notifications.
 * Logs unconfigured state without failing already-committed financial operations.
 */
async function sendResendEmailSafe(payload) {
    try {
        await sendResendEmail(payload);
    }
    catch (err) {
        if (err instanceof https_1.HttpsError && err.code === 'failed-precondition') {
            console.warn('Skipping email notification: Email service is not configured yet.');
            return;
        }
        console.error('Failed to send notification email:', err);
    }
}
function buildTransactionalEmailHtml(params) {
    const detailsRows = (params.details ?? [])
        .map((d) => `<tr><td style="padding:8px 12px;border-bottom:1px solid #e2e8f0;color:#475569;font-size:13px;">${d.label}</td>` +
        `<td style="padding:8px 12px;border-bottom:1px solid #e2e8f0;color:#0f172a;font-size:13px;font-weight:600;text-align:right;">${d.value}</td></tr>`)
        .join('');
    const bodyHtml = params.bodyLines
        .map((line) => `<p style="margin:0 0 12px;color:#334155;font-size:14px;line-height:1.6;">${line}</p>`)
        .join('');
    const detailsTable = detailsRows
        ? `<table style="width:100%;border-collapse:collapse;margin:16px 0;background:#f8fafc;border-radius:8px;">${detailsRows}</table>`
        : '';
    return `
    <div style="font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;max-width:560px;margin:0 auto;padding:24px;background:#ffffff;border:1px solid #e2e8f0;border-radius:12px;">
      <div style="margin-bottom:20px;padding-bottom:14px;border-bottom:1px solid #e2e8f0;">
        <span style="font-size:18px;font-weight:700;color:#0f172a;letter-spacing:-0.02em;">XperienceFx</span>
      </div>
      <h2 style="margin:0 0 14px;color:#0f172a;font-size:18px;">${params.heading}</h2>
      <p style="margin:0 0 12px;color:#334155;font-size:14px;">${params.greeting}</p>
      ${bodyHtml}
      ${detailsTable}
      <p style="margin:20px 0 0;color:#64748b;font-size:12px;line-height:1.5;">
        ${params.footerNote ?? 'If you did not authorize this activity, please contact XperienceFx support immediately.'}
      </p>
    </div>
  `.trim();
}
async function createAndSendEmailOtpChallenge(params) {
    const cleanEmail = params.email.trim().toLowerCase();
    if (!cleanEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
        throw new https_1.HttpsError('invalid-argument', 'Please provide a valid email address.');
    }
    const otpCode = String(crypto.randomInt(100000, 999999));
    const otpHash = (0, helpers_1.hashSecret)(otpCode);
    const expiresAt = new Date(Date.now() + EMAIL_OTP_TTL_MS);
    const greetingName = params.firstName?.trim() || 'Investor';
    const html = buildTransactionalEmailHtml({
        heading: 'Verify Your Email Address',
        greeting: `Hello ${greetingName},`,
        bodyLines: [
            'Use the 6-digit verification code below to verify your XperienceFx email address:',
            `<div style="margin:18px 0;padding:16px;background:#f8fafc;border:1px solid #e2e8f0;border-radius:10px;text-align:center;font-size:28px;font-weight:700;letter-spacing:6px;color:#0f172a;">${otpCode}</div>`,
            'This code expires in 10 minutes. Do not share this code with anyone.',
        ],
    });
    // Send email first so missing Resend secrets fail before persisting challenge.
    await sendResendEmail({
        to: cleanEmail,
        subject: `${otpCode} is your XperienceFx verification code`,
        html,
        text: `Your XperienceFx email verification code is ${otpCode}. It expires in 10 minutes. Do not share this code.`,
    });
    const challengeRef = firebase_1.db.collection('otp_challenges').doc();
    await challengeRef.set({
        userId: params.uid,
        channel: 'email',
        purpose: params.purpose,
        target: cleanEmail,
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
exports.sendEmailOtp = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const [authUser, userSnap] = await Promise.all([
        firebase_1.auth.getUser(uid),
        firebase_1.db.collection('users').doc(uid).get(),
    ]);
    const userData = userSnap.data();
    const targetEmail = data.email?.trim() ||
        userData?.email ||
        authUser.email ||
        '';
    if (!targetEmail) {
        throw new https_1.HttpsError('invalid-argument', 'Email address is required.');
    }
    const purpose = data.purpose === 'email_change' ? 'email_change' : 'email_verification';
    return createAndSendEmailOtpChallenge({
        uid,
        email: targetEmail,
        firstName: userData?.firstName || authUser.displayName || undefined,
        purpose,
    });
});
exports.verifyEmailOtp = (0, https_1.onCall)(async (request) => {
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
            .where('channel', '==', 'email')
            .where('used', '==', false)
            .get();
        if (activeSnap.empty) {
            throw new https_1.HttpsError('not-found', 'No active email verification code found. Please request a new code.');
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
        throw new https_1.HttpsError('deadline-exceeded', 'This verification code has expired. Please request a new code.');
    }
    const attempts = Number(challenge.attempts ?? 0);
    if (attempts >= MAX_EMAIL_OTP_ATTEMPTS) {
        throw new https_1.HttpsError('resource-exhausted', 'Too many failed attempts. Please request a new code.');
    }
    const isMatch = (0, helpers_1.verifyHashedSecret)(otpCode, String(challenge.otpHash));
    if (!isMatch) {
        await challengeSnap.ref.update({ attempts: attempts + 1 });
        throw new https_1.HttpsError('invalid-argument', 'Incorrect verification code. Please try again.');
    }
    const now = firebase_1.Timestamp.now();
    const targetEmail = String(challenge.target ?? '').trim().toLowerCase();
    await challengeSnap.ref.update({ used: true, verifiedAt: now });
    if (challenge.purpose === 'email_change' && targetEmail) {
        await firebase_1.auth.updateUser(uid, { email: targetEmail, emailVerified: true });
        await firebase_1.db.collection('users').doc(uid).set({ email: targetEmail, emailVerified: true, updatedAt: now }, { merge: true });
    }
    else {
        await firebase_1.auth.updateUser(uid, { emailVerified: true });
        await firebase_1.db.collection('users').doc(uid).set({ emailVerified: true, updatedAt: now }, { merge: true });
    }
    await (0, helpers_1.writeAuditLog)({
        actorId: uid,
        actorRole: 'investor',
        action: 'email_verified_otp',
        targetCollection: 'users',
        targetId: uid,
        metadata: { purpose: challenge.purpose, email: targetEmail },
    });
    return { verified: true };
});
//# sourceMappingURL=resend.js.map