import * as crypto from 'crypto';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, Timestamp } from '../config/firebase';
import { getSecretValue, termiiApiKey, termiiSenderId } from '../config/secrets';
import { hashSecret, requireAuth, verifyHashedSecret, writeAuditLog } from '../utils/helpers';

const OTP_TTL_MS = 10 * 60 * 1000;
const MAX_OTP_ATTEMPTS = 5;

export async function sendTermiiSms(params: { to: string; message: string }): Promise<void> {
  const apiKey = getSecretValue(termiiApiKey, 'TERMII_API_KEY');
  const senderId = getSecretValue(termiiSenderId, 'TERMII_SENDER_ID');

  if (!apiKey || !senderId) {
    throw new HttpsError('failed-precondition', 'SMS OTP service is not configured yet.');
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
    throw new HttpsError('internal', 'Unable to send SMS verification code right now.');
  }
}

export async function createAndSendPhoneOtpChallenge(params: {
  uid: string;
  phoneNumber: string;
  purpose: 'phone_verification' | 'phone_change';
}): Promise<{ challengeId: string; expiresAt: string }> {
  const cleanPhone = params.phoneNumber.trim();
  if (cleanPhone.length < 8 || cleanPhone.length > 20) {
    throw new HttpsError('invalid-argument', 'Please provide a valid phone number.');
  }

  const otpCode = String(crypto.randomInt(100000, 999999));
  const otpHash = hashSecret(otpCode);
  const expiresAt = new Date(Date.now() + OTP_TTL_MS);

  // Send SMS first so missing Termii secrets fail before persisting challenge.
  await sendTermiiSms({
    to: cleanPhone,
    message: `Your XperienceFx verification code is ${otpCode}. It expires in 10 minutes. Do not share this code.`,
  });

  const challengeRef = db.collection('otp_challenges').doc();
  await challengeRef.set({
    userId: params.uid,
    channel: 'sms',
    purpose: params.purpose,
    target: cleanPhone,
    otpHash,
    attempts: 0,
    used: false,
    createdAt: Timestamp.now(),
    expiresAt: Timestamp.fromDate(expiresAt),
  });

  return {
    challengeId: challengeRef.id,
    expiresAt: expiresAt.toISOString(),
  };
}

export const sendPhoneOtp = onCall(
  { secrets: [termiiApiKey, termiiSenderId] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as { phoneNumber?: string; purpose?: string };
    const userSnap = await db.collection('users').doc(uid).get();
    const userPhone = userSnap.data()?.phoneNumber as string | undefined;
    const targetPhone = data.phoneNumber?.trim() || userPhone;

    if (!targetPhone) {
      throw new HttpsError('invalid-argument', 'Phone number is required.');
    }

    const purpose = data.purpose === 'phone_change' ? 'phone_change' : 'phone_verification';
    return createAndSendPhoneOtpChallenge({
      uid,
      phoneNumber: targetPhone,
      purpose,
    });
  }
);

export const verifyPhoneOtp = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as { otpCode?: string; challengeId?: string };
  const otpCode = data.otpCode?.trim();

  if (!otpCode || !/^\d{6}$/.test(otpCode)) {
    throw new HttpsError('invalid-argument', 'Enter a valid 6-digit verification code.');
  }

  let challengeSnap: FirebaseFirestore.DocumentSnapshot;
  if (data.challengeId) {
    challengeSnap = await db.collection('otp_challenges').doc(data.challengeId).get();
  } else {
    const activeSnap = await db
      .collection('otp_challenges')
      .where('userId', '==', uid)
      .where('channel', '==', 'sms')
      .where('used', '==', false)
      .get();
    if (activeSnap.empty) {
      throw new HttpsError('not-found', 'No active verification code found. Please request a new one.');
    }
    const sorted = [...activeSnap.docs].sort((a, b) => {
      const aMs = (a.data().createdAt as FirebaseFirestore.Timestamp | undefined)?.toMillis?.() ?? 0;
      const bMs = (b.data().createdAt as FirebaseFirestore.Timestamp | undefined)?.toMillis?.() ?? 0;
      return bMs - aMs;
    });
    challengeSnap = sorted[0];
  }

  if (!challengeSnap.exists) {
    throw new HttpsError('not-found', 'Verification challenge not found.');
  }

  const challenge = challengeSnap.data()!;
  if (challenge.userId !== uid) {
    throw new HttpsError('permission-denied', 'You cannot verify this challenge.');
  }
  if (challenge.used === true) {
    throw new HttpsError('failed-precondition', 'This verification code has already been used.');
  }

  const expiresAt = (challenge.expiresAt as FirebaseFirestore.Timestamp).toDate();
  if (Date.now() > expiresAt.getTime()) {
    throw new HttpsError('deadline-exceeded', 'This verification code has expired. Please request a new one.');
  }

  const attempts = Number(challenge.attempts ?? 0);
  if (attempts >= MAX_OTP_ATTEMPTS) {
    throw new HttpsError('resource-exhausted', 'Too many failed attempts. Please request a new code.');
  }

  const isMatch = verifyHashedSecret(otpCode, String(challenge.otpHash));
  if (!isMatch) {
    await challengeSnap.ref.update({ attempts: attempts + 1 });
    throw new HttpsError('invalid-argument', 'Invalid verification code.');
  }

  const batch = db.batch();
  batch.update(challengeSnap.ref, {
    used: true,
    verifiedAt: Timestamp.now(),
  });

  const userUpdate: Record<string, unknown> = {
    phoneVerified: true,
  };
  if (challenge.purpose === 'phone_change' && typeof challenge.target === 'string') {
    userUpdate.phoneNumber = challenge.target;
  }
  batch.update(db.collection('users').doc(uid), userUpdate);
  await batch.commit();

  await writeAuditLog({
    actorId: uid,
    actorRole: 'investor',
    action: 'phone_otp_verified',
    targetCollection: 'users',
    targetId: uid,
    metadata: { purpose: challenge.purpose },
  });

  return { verified: true };
});
