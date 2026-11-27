import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, Timestamp } from '../config/firebase';
import { requireAdminPermission, toIso, writeAdminAuditLog } from './rbac';

function optionalNonNegativeNumber(value: unknown, fieldName: string): number | null {
  if (value === null || value === undefined || value === '') return null;
  const num = Number(value);
  if (!Number.isFinite(num) || num < 0) {
    throw new HttpsError('invalid-argument', `${fieldName} must be null or a non-negative number.`);
  }
  return num;
}

export const adminListPackages = onCall(async (request) => {
  requireAdminPermission(request, 'view_overview');
  const snap = await db.collection('packages').get();

  const items = snap.docs.map((doc) => {
    const d = doc.data();
    return {
      id: doc.id,
      name: String(d.name ?? doc.id),
      description: String(d.description ?? ''),
      subscriptionPriceNgn: typeof d.subscriptionPriceNgn === 'number' ? d.subscriptionPriceNgn : null,
      subscriptionPriceUsd: typeof d.subscriptionPriceUsd === 'number' ? d.subscriptionPriceUsd : null,
      validityMonths: typeof d.validityMonths === 'number' ? d.validityMonths : null,
      indicativeMonthlyReturnMin:
        typeof d.indicativeMonthlyReturnMin === 'number' ? d.indicativeMonthlyReturnMin : null,
      indicativeMonthlyReturnMax:
        typeof d.indicativeMonthlyReturnMax === 'number' ? d.indicativeMonthlyReturnMax : null,
      riskClassification: String(d.riskClassification ?? ''),
      tradingApproach: String(d.tradingApproach ?? ''),
      availableDurationsMonths: Array.isArray(d.availableDurationsMonths)
        ? (d.availableDurationsMonths as number[])
        : [],
      isAvailable: Boolean(d.isAvailable),
      minInvestmentNgn: typeof d.minInvestmentNgn === 'number' ? d.minInvestmentNgn : null,
      maxInvestmentNgn: typeof d.maxInvestmentNgn === 'number' ? d.maxInvestmentNgn : null,
      minInvestmentUsd: typeof d.minInvestmentUsd === 'number' ? d.minInvestmentUsd : null,
      maxInvestmentUsd: typeof d.maxInvestmentUsd === 'number' ? d.maxInvestmentUsd : null,
      benefits: Array.isArray(d.benefits) ? (d.benefits as string[]) : [],
      updatedAt: toIso(d.updatedAt),
      updatedBy: (d.updatedBy as string | null) ?? null,
    };
  });

  return { items };
});

export const adminSavePackageConfig = onCall(async (request) => {
  const { uid, role } = requireAdminPermission(request, 'manage_packages');
  const data = (request.data ?? {}) as Record<string, unknown>;

  const id = typeof data.id === 'string' ? data.id.trim() : '';
  if (!id || !/^[a-z0-9_]{2,64}$/i.test(id)) {
    throw new HttpsError('invalid-argument', 'Valid package id is required.');
  }

  const name = typeof data.name === 'string' ? data.name.trim() : '';
  if (!name || name.length > 100) {
    throw new HttpsError('invalid-argument', 'Package name must be between 1 and 100 characters.');
  }

  const description = typeof data.description === 'string' ? data.description.trim() : '';
  if (description.length > 2000) {
    throw new HttpsError('invalid-argument', 'Description must be 2000 characters or fewer.');
  }

  const validityMonths = Number(data.validityMonths);
  if (!Number.isInteger(validityMonths) || validityMonths <= 0 || validityMonths > 120) {
    throw new HttpsError('invalid-argument', 'validityMonths must be an integer between 1 and 120.');
  }

  const subscriptionPriceNgn = optionalNonNegativeNumber(data.subscriptionPriceNgn, 'subscriptionPriceNgn');
  const subscriptionPriceUsd = optionalNonNegativeNumber(data.subscriptionPriceUsd, 'subscriptionPriceUsd');
  const indicativeMonthlyReturnMin = optionalNonNegativeNumber(
    data.indicativeMonthlyReturnMin,
    'indicativeMonthlyReturnMin'
  );
  const indicativeMonthlyReturnMax = optionalNonNegativeNumber(
    data.indicativeMonthlyReturnMax,
    'indicativeMonthlyReturnMax'
  );
  if (
    indicativeMonthlyReturnMin !== null &&
    indicativeMonthlyReturnMax !== null &&
    indicativeMonthlyReturnMin > indicativeMonthlyReturnMax
  ) {
    throw new HttpsError(
      'invalid-argument',
      'Minimum indicative return cannot exceed maximum indicative return.'
    );
  }

  const minInvestmentNgn = optionalNonNegativeNumber(data.minInvestmentNgn, 'minInvestmentNgn');
  const maxInvestmentNgn = optionalNonNegativeNumber(data.maxInvestmentNgn, 'maxInvestmentNgn');
  if (minInvestmentNgn !== null && maxInvestmentNgn !== null && minInvestmentNgn > maxInvestmentNgn) {
    throw new HttpsError('invalid-argument', 'minInvestmentNgn cannot exceed maxInvestmentNgn.');
  }

  const minInvestmentUsd = optionalNonNegativeNumber(data.minInvestmentUsd, 'minInvestmentUsd');
  const maxInvestmentUsd = optionalNonNegativeNumber(data.maxInvestmentUsd, 'maxInvestmentUsd');
  if (minInvestmentUsd !== null && maxInvestmentUsd !== null && minInvestmentUsd > maxInvestmentUsd) {
    throw new HttpsError('invalid-argument', 'minInvestmentUsd cannot exceed maxInvestmentUsd.');
  }

  const rawDurations = Array.isArray(data.availableDurationsMonths) ? data.availableDurationsMonths : [];
  const availableDurationsMonths = rawDurations.map((d) => Number(d));
  if (
    availableDurationsMonths.length > 24 ||
    availableDurationsMonths.some((m) => !Number.isInteger(m) || m <= 0 || m > validityMonths)
  ) {
    throw new HttpsError(
      'invalid-argument',
      'All investment durations must be positive integers not exceeding validityMonths.'
    );
  }

  const benefits = Array.isArray(data.benefits)
    ? data.benefits.map((b) => String(b).trim()).filter(Boolean).slice(0, 30)
    : [];

  const riskClassification =
    typeof data.riskClassification === 'string' ? data.riskClassification.trim().slice(0, 100) : '';
  const tradingApproach =
    typeof data.tradingApproach === 'string' ? data.tradingApproach.trim().slice(0, 200) : '';

  if (typeof data.isAvailable !== 'boolean') {
    throw new HttpsError('invalid-argument', 'isAvailable must be a boolean.');
  }

  const pkgRef = db.collection('packages').doc(id);
  const existing = await pkgRef.get();
  const nowTs = Timestamp.now();

  await pkgRef.set(
    {
      name,
      description,
      subscriptionPriceNgn,
      subscriptionPriceUsd,
      validityMonths,
      indicativeMonthlyReturnMin,
      indicativeMonthlyReturnMax,
      riskClassification,
      tradingApproach,
      availableDurationsMonths,
      isAvailable: data.isAvailable,
      minInvestmentNgn,
      maxInvestmentNgn,
      minInvestmentUsd,
      maxInvestmentUsd,
      benefits,
      createdAt: existing.exists ? existing.data()?.createdAt ?? nowTs : nowTs,
      updatedAt: nowTs,
      updatedBy: uid,
    },
    { merge: true }
  );

  // Historical subscriptions in `subscriptions` remain untouched to preserve original terms.
  await writeAdminAuditLog({
    actorId: uid,
    actorRole: role,
    action: 'package_config_saved',
    targetCollection: 'packages',
    targetId: id,
    metadata: {
      subscriptionPriceNgn,
      subscriptionPriceUsd,
      validityMonths,
      isAvailable: data.isAvailable,
    },
  });

  return { ok: true as const };
});

export const adminListSubscriptions = onCall(async (request) => {
  requireAdminPermission(request, 'view_subscriptions');
  const params = (request.data ?? {}) as {
    packageId?: string;
    status?: string;
    currency?: string;
  };

  const [subsSnap, usersSnap] = await Promise.all([
    db.collection('subscriptions').orderBy('createdAt', 'desc').get(),
    db.collection('users').get(),
  ]);

  const userNames = new Map<string, string>();
  for (const doc of usersSnap.docs) {
    const u = doc.data();
    const fullName = `${u.firstName ?? ''} ${u.lastName ?? ''}`.trim();
    userNames.set(doc.id, fullName || String(u.email ?? doc.id));
  }

  const nowMs = Date.now();
  const items = subsSnap.docs
    .map((doc) => {
      const d = doc.data();
      const expiryIso = toIso(d.expiryDate);
      const computedStatus =
        d.status === 'active' && expiryIso && new Date(expiryIso).getTime() <= nowMs
          ? 'expired'
          : String(d.status ?? 'unknown');

      return {
        id: doc.id,
        userId: String(d.userId ?? ''),
        investorName: userNames.get(String(d.userId ?? '')) ?? undefined,
        packageId: String(d.packageId ?? ''),
        packageName: String(d.packageName ?? d.packageId ?? ''),
        pricePaid: Number(d.pricePaid ?? 0),
        currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
        validityMonths: Number(d.validityMonths ?? 0),
        startDate: toIso(d.startDate),
        expiryDate: expiryIso,
        status: computedStatus,
        paymentReference: (d.paymentReference as string | null) ?? null,
      };
    })
    .filter((item) => {
      if (params.packageId && item.packageId !== params.packageId) return false;
      if (params.status && item.status !== params.status) return false;
      if (params.currency && item.currency !== params.currency.toUpperCase()) return false;
      return true;
    });

  return { items };
});
