import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { admin, auth, db, Timestamp } from '../config/firebase';
import { resendApiKey, resendFromEmail } from '../config/secrets';
import { writeNotification } from '../utils/helpers';
import { buildTransactionalEmailHtml, sendResendEmailSafe } from '../notifications/resend';
import { normalizeReferralBucket } from '../referrals/referralLogic';
import { requireAdminPermission, toIso, writeAdminAuditLog } from './rbac';

async function getSignedUrlSafe(storagePath: unknown): Promise<string | null> {
  if (typeof storagePath !== 'string' || !storagePath.trim()) return null;
  try {
    const bucket = admin.storage().bucket();
    const file = bucket.file(storagePath.trim());
    const [url] = await file.getSignedUrl({
      action: 'read',
      expires: Date.now() + 15 * 60 * 1000,
    });
    return url;
  } catch {
    return null;
  }
}

export const adminListInvestors = onCall(async (request) => {
  requireAdminPermission(request, 'view_investors');
  const params = (request.data ?? {}) as {
    search?: string;
    status?: string;
    kycStatus?: string;
  };

  const [usersSnap, subsSnap] = await Promise.all([
    db.collection('users').orderBy('createdAt', 'desc').get(),
    db.collection('subscriptions').orderBy('createdAt', 'desc').get(),
  ]);

  const nowMs = Date.now();
  const latestSubByUser = new Map<string, { packageName: string; status: string }>();
  for (const doc of subsSnap.docs) {
    const d = doc.data();
    const userId = String(d.userId ?? '');
    if (!userId || latestSubByUser.has(userId)) continue;
    const expiryIso = toIso(d.expiryDate);
    const isExpired =
      d.status === 'expired' || (expiryIso ? new Date(expiryIso).getTime() <= nowMs : false);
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
        createdAt: toIso(d.createdAt),
      };
    })
    .filter((item) => {
      if (params.status && item.accountStatus !== params.status) return false;
      if (params.kycStatus && item.kycStatus !== params.kycStatus) return false;
      if (search) {
        const hay = `${item.uid} ${item.firstName} ${item.lastName} ${item.email} ${item.phoneNumber}`.toLowerCase();
        if (!hay.includes(search)) return false;
      }
      return true;
    });

  return { items };
});

export const adminGetInvestorDetail = onCall(async (request) => {
  requireAdminPermission(request, 'view_investors');
  const data = (request.data ?? {}) as { uid?: string };
  const uid = data.uid?.trim() ?? '';
  if (!uid) {
    throw new HttpsError('invalid-argument', 'Investor uid is required.');
  }

  const userSnap = await db.collection('users').doc(uid).get();
  if (!userSnap.exists) {
    throw new HttpsError('not-found', 'Investor not found.');
  }
  const u = userSnap.data()!;

  const [
    walletSnap,
    subsSnap,
    invSnap,
    txSnap,
    wdSnap,
    kycSnap,
    secEventsSnap,
    bankAccountsSnap,
    referralWalletSnap,
    referralsSnap,
    accountRequestsSnap,
  ] = await Promise.all([
    db.collection('wallets').doc(uid).get(),
    db.collection('subscriptions').where('userId', '==', uid).orderBy('createdAt', 'desc').get(),
    db.collection('investments').where('userId', '==', uid).orderBy('createdAt', 'desc').get(),
    db.collection('wallet_transactions').where('userId', '==', uid).orderBy('createdAt', 'desc').limit(100).get(),
    db.collection('withdrawals').where('userId', '==', uid).orderBy('requestedAt', 'desc').get(),
    db.collection('kyc_records').doc(uid).get(),
    db.collection('security_events').where('userId', '==', uid).orderBy('createdAt', 'desc').limit(50).get(),
    db.collection('bank_accounts').where('userId', '==', uid).get(),
    db.collection('referral_wallets').doc(uid).get(),
    db.collection('referrals').where('referrerId', '==', uid).get(),
    db.collection('account_requests').where('userId', '==', uid).get(),
  ]);

  const nowMs = Date.now();
  const subscriptions = subsSnap.docs.map((doc) => {
    const d = doc.data();
    const expiryIso = toIso(d.expiryDate);
    const status =
      d.status === 'active' && expiryIso && new Date(expiryIso).getTime() <= nowMs
        ? 'expired'
        : String(d.status ?? '');
    return {
      id: doc.id,
      userId: uid,
      packageId: String(d.packageId ?? ''),
      packageName: String(d.packageName ?? d.packageId ?? ''),
      pricePaid: Number(d.pricePaid ?? 0),
      currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
      validityMonths: Number(d.validityMonths ?? 0),
      startDate: toIso(d.startDate),
      expiryDate: expiryIso,
      status,
      paymentReference: (d.paymentReference as string | null) ?? null,
    };
  });

  const activeSub = subscriptions.find((s) => s.status === 'active') ?? subscriptions[0] ?? null;

  const w = walletSnap.exists ? walletSnap.data()! : null;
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
      currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
      initialCapital: Number(d.initialCapital ?? 0),
      currentEquity: Number(d.currentEquity ?? 0),
      reportedProfitLoss: Number(d.reportedProfitLoss ?? 0),
      eligibleCapitalRemaining: Number(d.eligibleCapitalRemaining ?? 0),
      durationMonths: Number(d.durationMonths ?? 0),
      startDate: toIso(d.startDate),
      maturityDate: toIso(d.maturityDate),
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
      currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
      amount: Number(d.amount ?? 0),
      status: String(d.status ?? ''),
      createdAt: toIso(d.createdAt),
      description: String(d.description ?? ''),
      paymentProvider: (d.paymentProvider as string | null) ?? null,
      paymentMethod: (d.paymentMethod as string | null) ?? null,
    };
  });

  const withdrawals = wdSnap.docs.map((doc) => {
    const d = doc.data();
    return {
      id: doc.id,
      reference: String(d.reference ?? doc.id),
      userId: uid,
      type: (d.type === 'capital' ? 'capital' : 'profit') as 'profit' | 'capital',
      currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
      amount: Number(d.amount ?? 0),
      status: String(d.status ?? ''),
      destinationSummary: String(d.destinationSummary ?? ''),
      requestedAt: toIso(d.requestedAt),
      paidAt: toIso(d.paidAt),
      rejectionReason: (d.rejectionReason as string | null) ?? null,
      investmentId: (d.investmentId as string | null) ?? null,
    };
  });

  let kyc = null;
  if (kycSnap.exists) {
    const k = kycSnap.data()!;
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
      documentType: (k.documentType as string | null) ?? null,
      submittedAt: toIso(k.submittedAt),
      reviewedAt: toIso(k.reviewedAt),
      rejectionReason: (k.rejectionReason as string | null) ?? null,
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
      createdAt: toIso(d.createdAt),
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
      currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
      isDefault: Boolean(d.isDefault),
      isVerified: Boolean(d.isVerified),
      createdAt: toIso(d.createdAt),
    };
  });

  const rw = referralWalletSnap.exists ? referralWalletSnap.data()! : null;
  const referralWallets = rw
    ? {
        directReferral: normalizeReferralBucket(rw.directReferral),
        profitShare: normalizeReferralBucket(rw.profitShare),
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
    referralCode: (u.referralCode as string | null) ?? null,
    referredBy: (u.referredBy as string | null) ?? null,
    referredByCode: (u.referredByCode as string | null) ?? null,
  };

  const accountRequests = accountRequestsSnap.docs
    .map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        userId: uid,
        type: String(d.type ?? ''),
        newEmail: (d.newEmail as string | null) ?? null,
        reason: (d.reason as string | null) ?? null,
        status: String(d.status ?? 'pending'),
        resolutionReason: (d.resolutionReason as string | null) ?? null,
        resolvedBy: (d.resolvedBy as string | null) ?? null,
        resolvedAt: toIso(d.resolvedAt),
        createdAt: toIso(d.createdAt),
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
      createdAt: toIso(u.createdAt),
      address: (u.address as string | null) ?? null,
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

export const adminUpdateInvestorStatus = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(
    request,
    'manage_investor_status'
  );
  const data = (request.data ?? {}) as {
    uid?: string;
    accountStatus?: 'active' | 'suspended';
    reason?: string;
  };

  const uid = data.uid?.trim() ?? '';
  const accountStatus = data.accountStatus;
  const reason = data.reason?.trim() ?? '';

  if (!uid) {
    throw new HttpsError('invalid-argument', 'Investor uid is required.');
  }
  if (accountStatus !== 'active' && accountStatus !== 'suspended') {
    throw new HttpsError('invalid-argument', 'accountStatus must be active or suspended.');
  }
  if (!reason) {
    throw new HttpsError('invalid-argument', 'A reason is required to update account status.');
  }

  const userRef = db.collection('users').doc(uid);
  const userSnap = await userRef.get();
  if (!userSnap.exists) {
    throw new HttpsError('not-found', 'Investor not found.');
  }

  const previousStatus = String(userSnap.data()?.accountStatus ?? 'active');
  await userRef.update({
    accountStatus,
    updatedAt: Timestamp.now(),
  });

  try {
    await auth.updateUser(uid, { disabled: accountStatus === 'suspended' });
  } catch (err) {
    console.warn('Unable to sync Auth disabled state for investor:', uid, err);
  }

  await Promise.all([
    writeNotification({
      userId: uid,
      title: accountStatus === 'suspended' ? 'Account Suspended' : 'Account Reactivated',
      body:
        accountStatus === 'suspended'
          ? `Your account has been suspended. Reason: ${reason}`
          : 'Your account has been reactivated and is now in good standing.',
      category: 'security',
      relatedRoute: '/profile',
      relatedId: uid,
    }),
    writeAdminAuditLog({
      actorId: actorUid,
      actorRole,
      action:
        accountStatus === 'suspended' ? 'investor_suspended' : 'investor_reactivated',
      targetCollection: 'users',
      targetId: uid,
      reason,
      metadata: { previousStatus, newStatus: accountStatus },
    }),
  ]);

  return { ok: true as const };
});

export const adminListKycQueue = onCall(async (request) => {
  requireAdminPermission(request, 'review_kyc');
  const params = (request.data ?? {}) as { status?: string };

  const [kycSnap, usersSnap] = await Promise.all([
    db.collection('kyc_records').orderBy('submittedAt', 'desc').get(),
    db.collection('users').get(),
  ]);

  const userMap = new Map<string, { name: string; email: string }>();
  for (const doc of usersSnap.docs) {
    const u = doc.data();
    const name = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim() || String(u.email ?? doc.id);
    userMap.set(doc.id, { name, email: String(u.email ?? '') });
  }

  const filteredDocs = kycSnap.docs.filter((doc) => {
    if (!params.status) return true;
    return String(doc.data().status ?? '') === params.status;
  });

  const items = await Promise.all(
    filteredDocs.map(async (doc) => {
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
        documentType: (d.documentType as string | null) ?? null,
        submittedAt: toIso(d.submittedAt),
        reviewedAt: toIso(d.reviewedAt),
        rejectionReason: (d.rejectionReason as string | null) ?? null,
        frontUrl,
        backUrl,
        selfieUrl,
      };
    })
  );

  return { items };
});

export const adminReviewKyc = onCall(
  { secrets: [resendApiKey, resendFromEmail] },
  async (request) => {
    const { uid: actorUid, role: actorRole } = requireAdminPermission(request, 'review_kyc');
    const data = (request.data ?? {}) as {
      uid?: string;
      decision?: 'verified' | 'rejected';
      rejectionReason?: string;
    };

    const uid = data.uid?.trim() ?? '';
    const decision = data.decision;
    const rejectionReason = data.rejectionReason?.trim() ?? '';

    if (!uid) {
      throw new HttpsError('invalid-argument', 'Investor uid is required.');
    }
    if (decision !== 'verified' && decision !== 'rejected') {
      throw new HttpsError('invalid-argument', 'Decision must be verified or rejected.');
    }
    if (decision === 'rejected' && !rejectionReason) {
      throw new HttpsError('invalid-argument', 'Rejection reason is required when rejecting KYC.');
    }

    const kycRef = db.collection('kyc_records').doc(uid);
    const userRef = db.collection('users').doc(uid);
    const nowTs = Timestamp.now();

    const userSnap = await db.runTransaction(async (trx) => {
      const [kycSnap, uSnap] = await Promise.all([trx.get(kycRef), trx.get(userRef)]);
      if (!kycSnap.exists) {
        throw new HttpsError('not-found', 'KYC submission not found.');
      }
      if (!uSnap.exists) {
        throw new HttpsError('not-found', 'Investor user record not found.');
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
      writeNotification({
        userId: uid,
        title: decision === 'verified' ? 'KYC Verification Approved' : 'KYC Verification Rejected',
        body:
          decision === 'verified'
            ? 'Your identity verification has been approved.'
            : `Your KYC submission was rejected: ${rejectionReason}`,
        category: 'security',
        relatedRoute: '/kyc',
        relatedId: uid,
      }),
      writeAdminAuditLog({
        actorId: actorUid,
        actorRole,
        action: decision === 'verified' ? 'kyc_approved' : 'kyc_rejected',
        targetCollection: 'kyc_records',
        targetId: uid,
        reason: decision === 'rejected' ? rejectionReason : null,
        metadata: { decision },
      }),
    ]);

    const email = userSnap.data()?.email as string | undefined;
    const firstName = (userSnap.data()?.firstName as string | undefined) ?? 'Investor';
    if (email) {
      await sendResendEmailSafe({
        to: email,
        subject:
          decision === 'verified'
            ? 'XperienceFx Identity Verification Approved'
            : 'XperienceFx Identity Verification Update',
        html: buildTransactionalEmailHtml({
          heading:
            decision === 'verified' ? 'KYC Verification Approved' : 'KYC Verification Rejected',
          greeting: `Hello ${firstName},`,
          bodyLines:
            decision === 'verified'
              ? ['Your identity verification has been reviewed and approved.']
              : [
                  'Your identity verification submission could not be approved at this time.',
                  `Reason: ${rejectionReason}`,
                  'Please submit updated documents from your profile.',
                ],
        }),
      });
    }

    return { ok: true as const };
  }
);

export const adminListAccountRequests = onCall(async (request) => {
  requireAdminPermission(request, 'view_investors');
  const params = (request.data ?? {}) as { status?: string; type?: string };

  const [reqSnap, usersSnap] = await Promise.all([
    db.collection('account_requests').orderBy('createdAt', 'desc').limit(200).get(),
    db.collection('users').get(),
  ]);

  const userMap = new Map<string, { name: string; email: string }>();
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
        newEmail: (d.newEmail as string | null) ?? null,
        reason: (d.reason as string | null) ?? null,
        status: String(d.status ?? 'pending'),
        resolutionReason: (d.resolutionReason as string | null) ?? null,
        resolvedBy: (d.resolvedBy as string | null) ?? null,
        resolvedAt: toIso(d.resolvedAt),
        createdAt: toIso(d.createdAt),
      };
    })
    .filter((item) => {
      if (params.status && item.status !== params.status) return false;
      if (params.type && item.type !== params.type) return false;
      return true;
    });

  return { items };
});

export const adminResolveAccountRequest = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(
    request,
    'manage_investor_status'
  );
  const data = (request.data ?? {}) as {
    requestId?: string;
    decision?: 'approved' | 'rejected';
    reason?: string;
  };

  const requestId = data.requestId?.trim() ?? '';
  const decision = data.decision;
  const reason = data.reason?.trim() ?? '';

  if (!requestId) {
    throw new HttpsError('invalid-argument', 'requestId is required.');
  }
  if (decision !== 'approved' && decision !== 'rejected') {
    throw new HttpsError('invalid-argument', 'decision must be approved or rejected.');
  }
  if (!reason) {
    throw new HttpsError('invalid-argument', 'Audit reason is required.');
  }

  const reqRef = db.collection('account_requests').doc(requestId);
  const reqSnap = await reqRef.get();
  if (!reqSnap.exists) {
    throw new HttpsError('not-found', 'Account request not found.');
  }

  const reqData = reqSnap.data()!;
  const currentStatus = String(reqData.status ?? 'pending');
  if (currentStatus === 'approved' || currentStatus === 'rejected') {
    throw new HttpsError('failed-precondition', 'This account request has already been resolved.');
  }

  const targetUserId = String(reqData.userId ?? '');
  const reqType = String(reqData.type ?? '');
  const nowTs = Timestamp.now();

  await reqRef.update({
    status: decision,
    resolutionReason: reason,
    resolvedBy: actorUid,
    resolvedAt: nowTs,
    updatedAt: nowTs,
  });

  if (targetUserId && reqType === 'account_closure') {
    if (decision === 'approved') {
      await db.collection('users').doc(targetUserId).update({
        accountStatus: 'closed',
        updatedAt: nowTs,
      });
      try {
        await auth.updateUser(targetUserId, { disabled: true });
      } catch (err) {
        console.warn('Unable to disable Auth user for closed account:', targetUserId, err);
      }
    } else {
      await db.collection('users').doc(targetUserId).update({
        accountStatus: 'active',
        updatedAt: nowTs,
      });
    }
  }

  const sideEffects: Promise<unknown>[] = [
    writeAdminAuditLog({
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
    sideEffects.push(
      writeNotification({
        userId: targetUserId,
        title:
          decision === 'approved'
            ? 'Account Request Approved'
            : 'Account Request Declined',
        body:
          decision === 'approved'
            ? `Your ${reqType.replace('_', ' ')} request has been approved.`
            : `Your ${reqType.replace('_', ' ')} request was declined: ${reason}`,
        category: 'security',
        relatedRoute: '/settings',
        relatedId: requestId,
      })
    );
  }

  await Promise.all(sideEffects);

  return { ok: true as const, status: decision };
});
