import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { auth, db, Timestamp } from '../config/firebase';
import { resendApiKey, resendFromEmail, termiiApiKey, termiiSenderId } from '../config/secrets';
import { requireAuth, writeAuditLog, writeNotification } from '../utils/helpers';
import { buildTransactionalEmailHtml, sendResendEmailSafe } from '../notifications/resend';
import { createAndSendPhoneOtpChallenge } from '../notifications/termii';

export const bootstrapUserProfile = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as {
    firstName?: string;
    lastName?: string;
    phoneNumber?: string;
    country?: string;
  };

  const authUser = await auth.getUser(uid);
  const email = authUser.email ?? '';
  const firstName = data.firstName?.trim() || 'Investor';
  const lastName = data.lastName?.trim() || '';
  const phoneNumber = data.phoneNumber?.trim() || authUser.phoneNumber || '';
  const country = data.country?.trim() || 'Nigeria';

  const userRef = db.collection('users').doc(uid);
  const walletRef = db.collection('wallets').doc(uid);

  await db.runTransaction(async (trx) => {
    const [userSnap, walletSnap] = await Promise.all([trx.get(userRef), trx.get(walletRef)]);
    const now = Timestamp.now();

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

export const requestEmailChange = onCall(
  { secrets: [resendApiKey, resendFromEmail] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as { newEmail?: string };
    const newEmail = data.newEmail?.trim().toLowerCase();
    if (!newEmail || !newEmail.includes('@')) {
      throw new HttpsError('invalid-argument', 'Please provide a valid email address.');
    }

    const userSnap = await db.collection('users').doc(uid).get();
    const currentEmail = userSnap.data()?.email as string | undefined;

    await db.collection('account_requests').add({
      userId: uid,
      type: 'email_change',
      newEmail,
      status: 'pending_verification',
      createdAt: Timestamp.now(),
    });

    if (currentEmail) {
      await sendResendEmailSafe({
        to: currentEmail,
        subject: 'XperienceFx Email Change Requested',
        html: buildTransactionalEmailHtml({
          heading: 'Email Change Request',
          greeting: 'Hello,',
          bodyLines: [
            `A request was submitted to change your XperienceFx email address to ${newEmail}.`,
            'If you did not initiate this request, secure your account immediately.',
          ],
        }),
      });
    }

    await writeAuditLog({
      actorId: uid,
      actorRole: 'investor',
      action: 'email_change_requested',
      targetCollection: 'users',
      targetId: uid,
      metadata: { newEmail },
    });

    return { submitted: true };
  }
);

export const requestPhoneChange = onCall(
  { secrets: [termiiApiKey, termiiSenderId] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as { newPhone?: string };
    const newPhone = data.newPhone?.trim();
    if (!newPhone || newPhone.length < 8) {
      throw new HttpsError('invalid-argument', 'Please provide a valid phone number.');
    }

    return createAndSendPhoneOtpChallenge({
      uid,
      phoneNumber: newPhone,
      purpose: 'phone_change',
    });
  }
);

export const requestAccountClosure = onCall(
  { secrets: [resendApiKey, resendFromEmail] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as { reason?: string };
    const reason = data.reason?.trim() || 'User requested closure';

    const activeInvestments = await db
      .collection('investments')
      .where('userId', '==', uid)
      .where('status', 'in', ['pending', 'active', 'withdrawalRequested'])
      .limit(1)
      .get();

    if (!activeInvestments.empty) {
      throw new HttpsError(
        'failed-precondition',
        'Please settle active investments before requesting account closure.'
      );
    }

    await db.collection('users').doc(uid).update({
      accountStatus: 'closure_pending',
    });

    await db.collection('account_requests').add({
      userId: uid,
      type: 'account_closure',
      reason,
      status: 'pending',
      createdAt: Timestamp.now(),
    });

    await writeNotification({
      userId: uid,
      title: 'Account Closure Requested',
      body: 'Your account closure request has been received for review.',
      category: 'security',
      relatedRoute: '/settings',
    });

    await writeAuditLog({
      actorId: uid,
      actorRole: 'investor',
      action: 'account_closure_requested',
      targetCollection: 'users',
      targetId: uid,
      metadata: { reason },
    });

    return { submitted: true };
  }
);

export const submitSupportRequest = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as { subject?: string; message?: string };
  const subject = data.subject?.trim();
  const message = data.message?.trim();

  if (!subject || subject.length < 3 || !message || message.length < 5) {
    throw new HttpsError('invalid-argument', 'Please provide both a subject and message.');
  }

  const ref = await db.collection('support_requests').add({
    userId: uid,
    subject,
    message,
    status: 'open',
    createdAt: Timestamp.now(),
  });

  return { ticketId: ref.id };
});
