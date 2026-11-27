import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, Timestamp } from '../config/firebase';
import { normalizeCurrency, roundMoney } from '../utils/helpers';
import { requireAdminPermission, toIso, writeAdminAuditLog } from './rbac';

export function calculateCommissionAmount(
  subscriptionAmount: number,
  ratePercent: number
): number {
  return roundMoney((subscriptionAmount * ratePercent) / 100);
}

export const adminGetCommissionsOverview = onCall(async (request) => {
  requireAdminPermission(request, 'view_commissions');

  const [configSnap, recordsSnap, payoutsSnap] = await Promise.all([
    db.collection('platform_settings').doc('commission_config').get(),
    db.collection('commissions').orderBy('createdAt', 'desc').get(),
    db.collection('commission_payouts').orderBy('createdAt', 'desc').get(),
  ]);

  const cfg = configSnap.exists ? configSnap.data()! : null;
  const rates = (cfg?.rates ?? {}) as Record<string, unknown>;

  const settings = {
    smartPercentage:
      typeof cfg?.smartPercentage === 'number'
        ? cfg.smartPercentage
        : typeof rates.xfx_smart === 'number'
        ? rates.xfx_smart
        : null,
    smartproPercentage:
      typeof cfg?.smartproPercentage === 'number'
        ? cfg.smartproPercentage
        : typeof rates.xfx_smartpro === 'number'
        ? rates.xfx_smartpro
        : null,
    basis: typeof cfg?.basis === 'string' ? cfg.basis : null,
    updatedAt: toIso(cfg?.updatedAt),
    updatedBy: (cfg?.updatedBy as string | null) ?? null,
  };

  const records = recordsSnap.docs.map((doc) => {
    const d = doc.data();
    return {
      id: doc.id,
      subscriptionId: String(d.subscriptionId ?? doc.id),
      packageId: String(d.packageId ?? ''),
      packageName: String(d.packageName ?? d.packageId ?? ''),
      currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
      subscriptionAmount: Number(d.subscriptionAmount ?? 0),
      commissionPercentage: Number(d.commissionRatePercent ?? d.commissionPercentage ?? 0),
      commissionAmount: Number(d.commissionAmount ?? 0),
      status: String(d.status ?? 'pending'),
      createdAt: toIso(d.createdAt),
    };
  });

  const payouts = payoutsSnap.docs.map((doc) => {
    const d = doc.data();
    return {
      id: doc.id,
      currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN') as 'NGN' | 'USD',
      amount: Number(d.amount ?? 0),
      status: String(d.status ?? 'paid'),
      reference: String(d.reference ?? ''),
      notes: (d.notes as string | null) ?? null,
      createdAt: toIso(d.createdAt),
      paidAt: toIso(d.paidAt),
    };
  });

  return { settings, records, payouts };
});

export const adminUpdateCommissionSettings = onCall(async (request) => {
  const { uid, role } = requireAdminPermission(request, 'manage_commissions');
  const data = (request.data ?? {}) as {
    smartPercentage?: number;
    smartproPercentage?: number;
    basis?: string;
    reason?: string;
  };

  const smartPercentage = Number(data.smartPercentage);
  const smartproPercentage = Number(data.smartproPercentage);
  const basis = data.basis?.trim() ?? '';
  const reason = data.reason?.trim() ?? '';

  if (
    !Number.isFinite(smartPercentage) ||
    smartPercentage < 0 ||
    smartPercentage > 100 ||
    !Number.isFinite(smartproPercentage) ||
    smartproPercentage < 0 ||
    smartproPercentage > 100
  ) {
    throw new HttpsError('invalid-argument', 'Commission percentages must be between 0 and 100.');
  }
  if (!basis) {
    throw new HttpsError('invalid-argument', 'Commission basis is required.');
  }
  if (!reason) {
    throw new HttpsError('invalid-argument', 'Audit reason is required.');
  }

  // Updates future rate config only; existing `commissions` docs retain their recorded rates.
  await db
    .collection('platform_settings')
    .doc('commission_config')
    .set(
      {
        rates: {
          xfx_smart: smartPercentage,
          xfx_smartpro: smartproPercentage,
        },
        smartPercentage,
        smartproPercentage,
        basis,
        updatedAt: Timestamp.now(),
        updatedBy: uid,
      },
      { merge: true }
    );

  await writeAdminAuditLog({
    actorId: uid,
    actorRole: role,
    action: 'commission_settings_updated',
    targetCollection: 'platform_settings',
    targetId: 'commission_config',
    reason,
    metadata: { smartPercentage, smartproPercentage, basis },
  });

  return { ok: true as const };
});

export const adminRecordCommissionPayout = onCall(async (request) => {
  const { uid, role } = requireAdminPermission(request, 'manage_commissions');
  const data = (request.data ?? {}) as {
    currency?: string;
    amount?: number;
    reference?: string;
    notes?: string;
  };

  const currency = normalizeCurrency(data.currency);
  const amount = roundMoney(Number(data.amount));
  const reference = data.reference?.trim() ?? '';
  if (!Number.isFinite(amount) || amount <= 0) {
    throw new HttpsError('invalid-argument', 'Payout amount must be greater than zero.');
  }
  if (!reference) {
    throw new HttpsError('invalid-argument', 'Payout reference is required.');
  }

  const nowTs = Timestamp.now();
  const payoutRef = db.collection('commission_payouts').doc();
  await payoutRef.set({
    currency,
    amount,
    status: 'paid',
    reference,
    notes: data.notes?.trim() ?? null,
    recordedBy: uid,
    createdAt: nowTs,
    paidAt: nowTs,
  });

  await writeAdminAuditLog({
    actorId: uid,
    actorRole: role,
    action: 'commission_payout_recorded',
    targetCollection: 'commission_payouts',
    targetId: payoutRef.id,
    metadata: { currency, amount, reference },
  });

  return { id: payoutRef.id };
});
