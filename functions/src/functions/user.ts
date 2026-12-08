import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { auth, db, Timestamp } from '../config/firebase';
import { resendApiKey, resendFromEmail, termiiApiKey, termiiSenderId } from '../config/secrets';
import { requireAuth, writeAuditLog, writeNotification } from '../utils/helpers';
import { buildTransactionalEmailHtml, sendResendEmailSafe } from '../notifications/resend';
import { createAndSendPhoneOtpChallenge } from '../notifications/termii';
import {
  buildInitialReferralWallet,
  generateReferralCodeCandidate,
  normalizeReferralCode,
  validateReferralAttribution,
} from '../referrals/referralLogic';
import { createSupportConversationRecord } from './support';

export const bootstrapUserProfile = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as {
    firstName?: string;
    lastName?: string;
    phoneNumber?: string;
    country?: string;
    referralCode?: string;
  };

  const rawReferralCode = data.referralCode?.trim() ?? '';
  let normalizedInputCode: string | null = null;
  if (rawReferralCode.length > 0) {
    normalizedInputCode = normalizeReferralCode(rawReferralCode);
    if (!normalizedInputCode) {
      throw new HttpsError(
        'invalid-argument',
        'Please enter a valid referral code (6-16 letters or numbers).'
      );
    }
  }

  const authUser = await auth.getUser(uid);
  const email = authUser.email ?? '';
  const firstName = data.firstName?.trim() || 'Investor';
  const lastName = data.lastName?.trim() || '';
  const phoneNumber = data.phoneNumber?.trim() || authUser.phoneNumber || '';
  const country = data.country?.trim() || 'Nigeria';

  const userRef = db.collection('users').doc(uid);
  const walletRef = db.collection('wallets').doc(uid);
  const referralWalletRef = db.collection('referral_wallets').doc(uid);
  const referralDocRef = db.collection('referrals').doc(uid);

  const candidates = Array.from({ length: 5 }, () => generateReferralCodeCandidate());

  const result = await db.runTransaction(async (trx) => {
    const reads: Promise<FirebaseFirestore.DocumentSnapshot>[] = [
      trx.get(userRef),
      trx.get(walletRef),
      trx.get(referralWalletRef),
      ...candidates.map((c) => trx.get(db.collection('referral_codes').doc(c))),
    ];
    if (normalizedInputCode) {
      reads.push(trx.get(db.collection('referral_codes').doc(normalizedInputCode)));
    }

    const snapshots = await Promise.all(reads);
    const userSnap = snapshots[0];
    const walletSnap = snapshots[1];
    const referralWalletSnap = snapshots[2];
    const candidateSnaps = snapshots.slice(3, 3 + candidates.length);
    const inputCodeSnap = normalizedInputCode ? snapshots[3 + candidates.length] : null;

    let validatedReferrerId: string | null = null;

    if (!userSnap.exists && normalizedInputCode) {
      if (!inputCodeSnap || !inputCodeSnap.exists) {
        throw new HttpsError('invalid-argument', 'Referral code not found.');
      }
      const referrerUid = String(inputCodeSnap.data()?.userId ?? '').trim();
      const attribution = validateReferralAttribution({
        subscriberUid: uid,
        existingReferredBy: null,
        referrerUid,
      });
      if (!attribution.valid) {
        throw new HttpsError('invalid-argument', attribution.reason ?? 'Invalid referral code.');
      }
      const referrerUserSnap = await trx.get(db.collection('users').doc(referrerUid));
      if (!referrerUserSnap.exists) {
        throw new HttpsError('invalid-argument', 'Referrer account is unavailable.');
      }
      const refStatus = String(referrerUserSnap.data()?.accountStatus ?? 'active');
      if (refStatus === 'suspended' || refStatus === 'closed') {
        throw new HttpsError('invalid-argument', 'This referral code is currently inactive.');
      }
      validatedReferrerId = referrerUid;
    }

    const now = Timestamp.now();
    const freeIdx = candidateSnaps.findIndex((s) => !s.exists);
    let assignedReferralCode: string | null = null;

    if (!userSnap.exists) {
      if (freeIdx === -1) {
        throw new HttpsError('internal', 'Unable to assign a referral code. Please try again.');
      }
      assignedReferralCode = candidates[freeIdx];

      const userPayload: Record<string, unknown> = {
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
      trx.set(db.collection('referral_codes').doc(assignedReferralCode), {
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
    } else {
      // Existing user: NEVER overwrite referredBy/referredByCode/referredAt.
      // Lazily ensure referralCode exists for legacy users.
      const existingCode = userSnap.data()?.referralCode as string | undefined;
      if (existingCode) {
        assignedReferralCode = existingCode;
      } else {
        if (freeIdx === -1) {
          throw new HttpsError('internal', 'Unable to assign a referral code. Please try again.');
        }
        assignedReferralCode = candidates[freeIdx];
        trx.update(userRef, { referralCode: assignedReferralCode });
        trx.set(db.collection('referral_codes').doc(assignedReferralCode), {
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
      trx.set(referralWalletRef, buildInitialReferralWallet(uid, now));
    }

    return { referralCode: assignedReferralCode };
  });

  return { initialized: true, referralCode: result.referralCode };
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
  const data = (request.data ?? {}) as {
    subject?: string;
    message?: string;
    category?: string;
    reference?: string;
  };
  const subject = data.subject?.trim();
  const message = data.message?.trim();

  if (!subject || subject.length < 3 || !message || message.length < 5) {
    throw new HttpsError('invalid-argument', 'Please provide both a subject and message.');
  }

  const [ref, conversation] = await Promise.all([
    db.collection('support_requests').add({
      userId: uid,
      subject,
      message,
      status: 'open',
      createdAt: Timestamp.now(),
    }),
    createSupportConversationRecord({
      uid,
      subject: subject.slice(0, 150),
      message: message.slice(0, 2000),
      category: data.category ?? null,
      reference: data.reference ?? null,
    }),
  ]);

  return { ticketId: ref.id, conversationId: conversation.conversationId };
});
