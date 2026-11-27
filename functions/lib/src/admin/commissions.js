"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminRecordCommissionPayout = exports.adminUpdateCommissionSettings = exports.adminGetCommissionsOverview = void 0;
exports.calculateCommissionAmount = calculateCommissionAmount;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
const rbac_1 = require("./rbac");
function calculateCommissionAmount(subscriptionAmount, ratePercent) {
    return (0, helpers_1.roundMoney)((subscriptionAmount * ratePercent) / 100);
}
exports.adminGetCommissionsOverview = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_commissions');
    const [configSnap, recordsSnap, payoutsSnap] = await Promise.all([
        firebase_1.db.collection('platform_settings').doc('commission_config').get(),
        firebase_1.db.collection('commissions').orderBy('createdAt', 'desc').get(),
        firebase_1.db.collection('commission_payouts').orderBy('createdAt', 'desc').get(),
    ]);
    const cfg = configSnap.exists ? configSnap.data() : null;
    const rates = (cfg?.rates ?? {});
    const settings = {
        smartPercentage: typeof cfg?.smartPercentage === 'number'
            ? cfg.smartPercentage
            : typeof rates.xfx_smart === 'number'
                ? rates.xfx_smart
                : null,
        smartproPercentage: typeof cfg?.smartproPercentage === 'number'
            ? cfg.smartproPercentage
            : typeof rates.xfx_smartpro === 'number'
                ? rates.xfx_smartpro
                : null,
        basis: typeof cfg?.basis === 'string' ? cfg.basis : null,
        updatedAt: (0, rbac_1.toIso)(cfg?.updatedAt),
        updatedBy: cfg?.updatedBy ?? null,
    };
    const records = recordsSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            subscriptionId: String(d.subscriptionId ?? doc.id),
            packageId: String(d.packageId ?? ''),
            packageName: String(d.packageName ?? d.packageId ?? ''),
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            subscriptionAmount: Number(d.subscriptionAmount ?? 0),
            commissionPercentage: Number(d.commissionRatePercent ?? d.commissionPercentage ?? 0),
            commissionAmount: Number(d.commissionAmount ?? 0),
            status: String(d.status ?? 'pending'),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    });
    const payouts = payoutsSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            currency: (String(d.currency ?? 'NGN').toUpperCase() === 'USD' ? 'USD' : 'NGN'),
            amount: Number(d.amount ?? 0),
            status: String(d.status ?? 'paid'),
            reference: String(d.reference ?? ''),
            notes: d.notes ?? null,
            createdAt: (0, rbac_1.toIso)(d.createdAt),
            paidAt: (0, rbac_1.toIso)(d.paidAt),
        };
    });
    return { settings, records, payouts };
});
exports.adminUpdateCommissionSettings = (0, https_1.onCall)(async (request) => {
    const { uid, role } = (0, rbac_1.requireAdminPermission)(request, 'manage_commissions');
    const data = (request.data ?? {});
    const smartPercentage = Number(data.smartPercentage);
    const smartproPercentage = Number(data.smartproPercentage);
    const basis = data.basis?.trim() ?? '';
    const reason = data.reason?.trim() ?? '';
    if (!Number.isFinite(smartPercentage) ||
        smartPercentage < 0 ||
        smartPercentage > 100 ||
        !Number.isFinite(smartproPercentage) ||
        smartproPercentage < 0 ||
        smartproPercentage > 100) {
        throw new https_1.HttpsError('invalid-argument', 'Commission percentages must be between 0 and 100.');
    }
    if (!basis) {
        throw new https_1.HttpsError('invalid-argument', 'Commission basis is required.');
    }
    if (!reason) {
        throw new https_1.HttpsError('invalid-argument', 'Audit reason is required.');
    }
    // Updates future rate config only; existing `commissions` docs retain their recorded rates.
    await firebase_1.db
        .collection('platform_settings')
        .doc('commission_config')
        .set({
        rates: {
            xfx_smart: smartPercentage,
            xfx_smartpro: smartproPercentage,
        },
        smartPercentage,
        smartproPercentage,
        basis,
        updatedAt: firebase_1.Timestamp.now(),
        updatedBy: uid,
    }, { merge: true });
    await (0, rbac_1.writeAdminAuditLog)({
        actorId: uid,
        actorRole: role,
        action: 'commission_settings_updated',
        targetCollection: 'platform_settings',
        targetId: 'commission_config',
        reason,
        metadata: { smartPercentage, smartproPercentage, basis },
    });
    return { ok: true };
});
exports.adminRecordCommissionPayout = (0, https_1.onCall)(async (request) => {
    const { uid, role } = (0, rbac_1.requireAdminPermission)(request, 'manage_commissions');
    const data = (request.data ?? {});
    const currency = (0, helpers_1.normalizeCurrency)(data.currency);
    const amount = (0, helpers_1.roundMoney)(Number(data.amount));
    const reference = data.reference?.trim() ?? '';
    if (!Number.isFinite(amount) || amount <= 0) {
        throw new https_1.HttpsError('invalid-argument', 'Payout amount must be greater than zero.');
    }
    if (!reference) {
        throw new https_1.HttpsError('invalid-argument', 'Payout reference is required.');
    }
    const nowTs = firebase_1.Timestamp.now();
    const payoutRef = firebase_1.db.collection('commission_payouts').doc();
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
    await (0, rbac_1.writeAdminAuditLog)({
        actorId: uid,
        actorRole: role,
        action: 'commission_payout_recorded',
        targetCollection: 'commission_payouts',
        targetId: payoutRef.id,
        metadata: { currency, amount, reference },
    });
    return { id: payoutRef.id };
});
//# sourceMappingURL=commissions.js.map