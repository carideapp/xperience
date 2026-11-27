import * as crypto from 'crypto';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, Timestamp } from '../config/firebase';
import { resendApiKey, resendFromEmail } from '../config/secrets';
import {
  generateBase32Secret,
  hashSecret,
  requireAuth,
  verifyHashedSecret,
  verifyTotpCode,
  writeAuditLog,
} from '../utils/helpers';
import { buildTransactionalEmailHtml, sendResendEmailSafe } from '../notifications/resend';

function generateRecoveryCodesList(count = 8): string[] {
  const codes: string[] = [];
  for (let i = 0; i < count; i++) {
    const raw = crypto.randomBytes(4).toString('hex').toUpperCase();
    codes.push(`${raw.slice(0, 4)}-${raw.slice(4)}`);
  }
  return codes;
}

export const manageTransactionPin = onCall(
  { secrets: [resendApiKey, resendFromEmail] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as {
      currentPin?: string;
      newPin?: string;
    };

    const newPin = data.newPin?.trim();
    if (!newPin || !/^\d{4,6}$/.test(newPin)) {
      throw new HttpsError('invalid-argument', 'Transaction PIN must be 4 to 6 digits.');
    }

    const secRef = db.collection('user_security').doc(uid);
    const secSnap = await secRef.get();
    const existingHash = secSnap.data()?.transactionPinHash as string | undefined;

    if (existingHash) {
      const currentPin = data.currentPin?.trim();
      if (!currentPin || !verifyHashedSecret(currentPin, existingHash)) {
        throw new HttpsError('permission-denied', 'Current Transaction PIN is incorrect.');
      }
    }

    const newHash = hashSecret(newPin);
    await secRef.set(
      {
        userId: uid,
        transactionPinHash: newHash,
        transactionPinEnabled: true,
        updatedAt: Timestamp.now(),
      },
      { merge: true }
    );

    await db.collection('users').doc(uid).set(
      {
        securitySummary: {
          transactionPinEnabled: true,
        },
      },
      { merge: true }
    );

    await db.collection('security_events').add({
      userId: uid,
      eventType: existingHash ? 'pin_changed' : 'pin_created',
      description: existingHash ? 'Transaction PIN updated' : 'Transaction PIN enabled',
      createdAt: Timestamp.now(),
    });

    await writeAuditLog({
      actorId: uid,
      actorRole: 'investor',
      action: existingHash ? 'transaction_pin_changed' : 'transaction_pin_set',
      targetCollection: 'user_security',
      targetId: uid,
    });

    const userSnap = await db.collection('users').doc(uid).get();
    const email = userSnap.data()?.email as string | undefined;
    if (email) {
      await sendResendEmailSafe({
        to: email,
        subject: 'XperienceFx Security Alert: Transaction PIN Updated',
        html: buildTransactionalEmailHtml({
          heading: 'Transaction PIN Updated',
          greeting: 'Hello,',
          bodyLines: ['Your XperienceFx Transaction PIN was recently set or updated.'],
        }),
      });
    }

    return { updated: true };
  }
);

export const enrollTotp = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as { action?: 'begin' | 'confirm'; code?: string };
  const secRef = db.collection('user_security').doc(uid);

  if (data.action === 'begin') {
    const userSnap = await db.collection('users').doc(uid).get();
    const email = (userSnap.data()?.email as string | undefined) || uid;
    const secretKey = generateBase32Secret(20);
    const issuer = 'XperienceFx';
    const otpAuthUri =
      `otpauth://totp/${encodeURIComponent(issuer)}:${encodeURIComponent(email)}` +
      `?secret=${secretKey}&issuer=${encodeURIComponent(issuer)}&algorithm=SHA1&digits=6&period=30`;

    await secRef.set(
      {
        userId: uid,
        pendingTotpSecret: secretKey,
        updatedAt: Timestamp.now(),
      },
      { merge: true }
    );

    return { secretKey, otpAuthUri };
  }

  if (data.action === 'confirm') {
    const code = data.code?.trim();
    if (!code) {
      throw new HttpsError('invalid-argument', 'Verification code is required.');
    }
    const secSnap = await secRef.get();
    const pendingSecret = secSnap.data()?.pendingTotpSecret as string | undefined;
    if (!pendingSecret) {
      throw new HttpsError('failed-precondition', 'No pending 2FA enrollment found.');
    }

    if (!verifyTotpCode(pendingSecret, code)) {
      throw new HttpsError('invalid-argument', 'Invalid authenticator code.');
    }

    const recoveryCodes = generateRecoveryCodesList(8);
    const recoveryCodeHashes = recoveryCodes.map((c) => hashSecret(c));

    await secRef.set(
      {
        totpSecret: pendingSecret,
        pendingTotpSecret: null,
        mfaEnabled: true,
        recoveryCodeHashes,
        updatedAt: Timestamp.now(),
      },
      { merge: true }
    );

    await db.collection('users').doc(uid).set(
      {
        securitySummary: {
          mfaEnabled: true,
          unusedRecoveryCodesCount: recoveryCodes.length,
        },
      },
      { merge: true }
    );

    await db.collection('security_events').add({
      userId: uid,
      eventType: 'mfa_enabled',
      description: 'Two-factor authentication enabled',
      createdAt: Timestamp.now(),
    });

    return { recoveryCodes };
  }

  throw new HttpsError('invalid-argument', 'Action must be begin or confirm.');
});

export const disableTotp = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as { code?: string };
  const code = data.code?.trim();
  if (!code) {
    throw new HttpsError('invalid-argument', 'Authenticator or recovery code is required.');
  }

  const secRef = db.collection('user_security').doc(uid);
  const secSnap = await secRef.get();
  const sec = secSnap.data();
  if (!sec?.mfaEnabled || !sec?.totpSecret) {
    throw new HttpsError('failed-precondition', 'Two-factor authentication is not enabled.');
  }

  const totpValid = verifyTotpCode(String(sec.totpSecret), code);
  const hashes = Array.isArray(sec.recoveryCodeHashes)
    ? (sec.recoveryCodeHashes as string[])
    : [];
  const recoveryValid = hashes.some((h) => verifyHashedSecret(code.toUpperCase(), h));

  if (!totpValid && !recoveryValid) {
    throw new HttpsError('permission-denied', 'Invalid verification code.');
  }

  await secRef.set(
    {
      mfaEnabled: false,
      totpSecret: null,
      recoveryCodeHashes: [],
      updatedAt: Timestamp.now(),
    },
    { merge: true }
  );

  await db.collection('users').doc(uid).set(
    {
      securitySummary: {
        mfaEnabled: false,
        unusedRecoveryCodesCount: 0,
      },
    },
    { merge: true }
  );

  await db.collection('security_events').add({
    userId: uid,
    eventType: 'mfa_disabled',
    description: 'Two-factor authentication disabled',
    createdAt: Timestamp.now(),
  });

  return { disabled: true };
});

export const regenerateRecoveryCodes = onCall(async (request) => {
  const uid = requireAuth(request);
  const secRef = db.collection('user_security').doc(uid);
  const secSnap = await secRef.get();
  if (!secSnap.data()?.mfaEnabled) {
    throw new HttpsError('failed-precondition', 'Enable 2FA before regenerating recovery codes.');
  }

  const recoveryCodes = generateRecoveryCodesList(8);
  const recoveryCodeHashes = recoveryCodes.map((c) => hashSecret(c));

  await secRef.set(
    {
      recoveryCodeHashes,
      updatedAt: Timestamp.now(),
    },
    { merge: true }
  );

  await db.collection('users').doc(uid).set(
    {
      securitySummary: {
        unusedRecoveryCodesCount: recoveryCodes.length,
      },
    },
    { merge: true }
  );

  return { recoveryCodes };
});

export const revokeSession = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as { sessionId?: string; revokeAllOthers?: boolean };

  if (data.revokeAllOthers) {
    const sessions = await db.collection('user_sessions').where('userId', '==', uid).get();
    const batch = db.batch();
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
    throw new HttpsError('invalid-argument', 'sessionId is required.');
  }
  const snap = await db.collection('user_sessions').doc(sessionId).get();
  if (!snap.exists || snap.data()!.userId !== uid) {
    throw new HttpsError('not-found', 'Session not found.');
  }
  await snap.ref.delete();
  return { revoked: true };
});

export const submitKyc = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as {
    documentType?: string;
    frontStoragePath?: string;
    backStoragePath?: string;
    selfieStoragePath?: string;
  };

  const documentType = data.documentType?.trim();
  const frontPath = data.frontStoragePath?.trim();
  if (!documentType || !frontPath) {
    throw new HttpsError('invalid-argument', 'Document type and front document upload are required.');
  }

  const expectedPrefix = `kyc_documents/${uid}/`;
  if (!frontPath.startsWith(expectedPrefix)) {
    throw new HttpsError('permission-denied', 'Invalid KYC document path.');
  }

  const nowTs = Timestamp.now();
  await db.collection('kyc_records').doc(uid).set({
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

  await db.collection('users').doc(uid).update({
    kycStatus: 'under_review',
  });

  await writeAuditLog({
    actorId: uid,
    actorRole: 'investor',
    action: 'kyc_submitted',
    targetCollection: 'kyc_records',
    targetId: uid,
    metadata: { documentType },
  });

  return { status: 'under_review' };
});
