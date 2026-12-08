"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminGetProviderStatus = exports.adminSavePlatformSettings = exports.adminGetPlatformSettings = void 0;
exports.buildNonSecretProviderStatus = buildNonSecretProviderStatus;
exports.validateMaintenanceAndSupportSettings = validateMaintenanceAndSupportSettings;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const flwSecrets_1 = require("../config/flwSecrets");
const rbac_1 = require("./rbac");
function buildNonSecretProviderStatus(env) {
    return {
        flutterwaveConfigured: Boolean((0, secrets_1.isLiveFlutterwaveV4Config)(env.flwClientId, env.flwClientSecret) && env.flwEncryptionKey),
        flutterwaveWebhookConfigured: Boolean(env.flwHash),
        resendConfigured: Boolean(env.resendKey && env.resendFrom),
        resendFromEmail: env.resendFrom ?? null,
        termiiConfigured: Boolean(env.termiiKey && env.termiiSender),
        termiiSenderId: env.termiiSender ?? null,
    };
}
function validateMaintenanceAndSupportSettings(data) {
    if (data.maintenanceMode !== undefined &&
        typeof data.maintenanceMode !== 'boolean') {
        throw new https_1.HttpsError('invalid-argument', 'maintenanceMode must be a boolean.');
    }
    const maintenanceMode = data.maintenanceMode === true;
    let maintenanceMessage = null;
    if (data.maintenanceMessage !== undefined && data.maintenanceMessage !== null) {
        if (typeof data.maintenanceMessage !== 'string') {
            throw new https_1.HttpsError('invalid-argument', 'maintenanceMessage must be a string or null.');
        }
        const trimmed = data.maintenanceMessage.trim();
        if (trimmed.length > 500) {
            throw new https_1.HttpsError('invalid-argument', 'maintenanceMessage must be 500 characters or fewer.');
        }
        maintenanceMessage = trimmed.length > 0 ? trimmed : null;
    }
    let supportEmail = null;
    if (data.supportEmail !== undefined && data.supportEmail !== null) {
        if (typeof data.supportEmail !== 'string') {
            throw new https_1.HttpsError('invalid-argument', 'supportEmail must be a string or null.');
        }
        const trimmed = data.supportEmail.trim().toLowerCase();
        if (trimmed.length > 0) {
            if (trimmed.length > 150 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmed)) {
                throw new https_1.HttpsError('invalid-argument', 'supportEmail must be a valid email address.');
            }
            supportEmail = trimmed;
        }
    }
    let supportPhone = null;
    if (data.supportPhone !== undefined && data.supportPhone !== null) {
        if (typeof data.supportPhone !== 'string') {
            throw new https_1.HttpsError('invalid-argument', 'supportPhone must be a string or null.');
        }
        const trimmed = data.supportPhone.trim();
        if (trimmed.length > 40) {
            throw new https_1.HttpsError('invalid-argument', 'supportPhone must be 40 characters or fewer.');
        }
        supportPhone = trimmed.length > 0 ? trimmed : null;
    }
    return { maintenanceMode, maintenanceMessage, supportEmail, supportPhone };
}
exports.adminGetPlatformSettings = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'manage_platform_settings');
    const snap = await firebase_1.db.collection('platform_settings').doc('global').get();
    if (!snap.exists) {
        return { settings: null };
    }
    const d = snap.data();
    return {
        settings: {
            paymentProviderConfigured: Boolean(d.paymentProviderConfigured),
            ngnEnabled: Boolean(d.ngnEnabled),
            usdEnabled: Boolean(d.usdEnabled),
            enabledPaymentMethods: Array.isArray(d.enabledPaymentMethods)
                ? d.enabledPaymentMethods
                : [],
            businessTimezone: String(d.businessTimezone ?? ''),
            saturdayWindowStartHour: typeof d.saturdayWindowStartHour === 'number' ? d.saturdayWindowStartHour : null,
            saturdayWindowStartMinute: typeof d.saturdayWindowStartMinute === 'number' ? d.saturdayWindowStartMinute : null,
            saturdayWindowEndHour: typeof d.saturdayWindowEndHour === 'number' ? d.saturdayWindowEndHour : null,
            saturdayWindowEndMinute: typeof d.saturdayWindowEndMinute === 'number' ? d.saturdayWindowEndMinute : null,
            minWithdrawalNgn: typeof d.minWithdrawalNgn === 'number' ? d.minWithdrawalNgn : null,
            minWithdrawalUsd: typeof d.minWithdrawalUsd === 'number' ? d.minWithdrawalUsd : null,
            maintenanceMode: Boolean(d.maintenanceMode),
            maintenanceMessage: d.maintenanceMessage ?? null,
            supportEmail: d.supportEmail ?? null,
            supportPhone: d.supportPhone ?? null,
            updatedAt: (0, rbac_1.toIso)(d.updatedAt),
            updatedBy: d.updatedBy ?? null,
        },
    };
});
exports.adminSavePlatformSettings = (0, https_1.onCall)(async (request) => {
    const { uid, role } = (0, rbac_1.requireAdminPermission)(request, 'manage_platform_settings');
    const data = (request.data ?? {});
    const reason = typeof data.reason === 'string' ? data.reason.trim() : '';
    if (!reason) {
        throw new https_1.HttpsError('invalid-argument', 'A reason is required to update platform settings.');
    }
    const businessTimezone = typeof data.businessTimezone === 'string' ? data.businessTimezone.trim() : '';
    if (!businessTimezone || businessTimezone.length > 100) {
        throw new https_1.HttpsError('invalid-argument', 'Valid businessTimezone is required.');
    }
    try {
        new Intl.DateTimeFormat('en-US', { timeZone: businessTimezone }).format(new Date());
    }
    catch {
        throw new https_1.HttpsError('invalid-argument', 'Invalid IANA businessTimezone.');
    }
    const startHour = Number(data.saturdayWindowStartHour);
    const startMinute = Number(data.saturdayWindowStartMinute);
    const endHour = Number(data.saturdayWindowEndHour);
    const endMinute = Number(data.saturdayWindowEndMinute);
    if (!Number.isInteger(startHour) ||
        startHour < 0 ||
        startHour > 23 ||
        !Number.isInteger(startMinute) ||
        startMinute < 0 ||
        startMinute > 59 ||
        !Number.isInteger(endHour) ||
        endHour < 0 ||
        endHour > 23 ||
        !Number.isInteger(endMinute) ||
        endMinute < 0 ||
        endMinute > 59) {
        throw new https_1.HttpsError('invalid-argument', 'Invalid Saturday withdrawal window hours or minutes.');
    }
    if (startHour * 60 + startMinute >= endHour * 60 + endMinute) {
        throw new https_1.HttpsError('invalid-argument', 'Saturday withdrawal window end time must be after start time.');
    }
    const minWithdrawalNgn = data.minWithdrawalNgn === null || data.minWithdrawalNgn === undefined
        ? null
        : Number(data.minWithdrawalNgn);
    const minWithdrawalUsd = data.minWithdrawalUsd === null || data.minWithdrawalUsd === undefined
        ? null
        : Number(data.minWithdrawalUsd);
    if (minWithdrawalNgn !== null && (!Number.isFinite(minWithdrawalNgn) || minWithdrawalNgn < 0)) {
        throw new https_1.HttpsError('invalid-argument', 'minWithdrawalNgn must be null or non-negative.');
    }
    if (minWithdrawalUsd !== null && (!Number.isFinite(minWithdrawalUsd) || minWithdrawalUsd < 0)) {
        throw new https_1.HttpsError('invalid-argument', 'minWithdrawalUsd must be null or non-negative.');
    }
    const enabledPaymentMethods = Array.isArray(data.enabledPaymentMethods)
        ? data.enabledPaymentMethods.map((m) => String(m).trim()).filter(Boolean).slice(0, 20)
        : [];
    const { maintenanceMode, maintenanceMessage, supportEmail, supportPhone } = validateMaintenanceAndSupportSettings(data);
    const payload = {
        paymentProviderConfigured: Boolean(data.paymentProviderConfigured),
        ngnEnabled: Boolean(data.ngnEnabled),
        usdEnabled: Boolean(data.usdEnabled),
        enabledPaymentMethods,
        businessTimezone,
        saturdayWindowStartHour: startHour,
        saturdayWindowStartMinute: startMinute,
        saturdayWindowEndHour: endHour,
        saturdayWindowEndMinute: endMinute,
        minWithdrawalNgn,
        minWithdrawalUsd,
        maintenanceMode,
        maintenanceMessage,
        supportEmail,
        supportPhone,
        updatedAt: firebase_1.Timestamp.now(),
        updatedBy: uid,
    };
    await firebase_1.db.collection('platform_settings').doc('global').set(payload, { merge: true });
    await (0, rbac_1.writeAdminAuditLog)({
        actorId: uid,
        actorRole: role,
        action: 'platform_settings_updated',
        targetCollection: 'platform_settings',
        targetId: 'global',
        reason,
        metadata: {
            ngnEnabled: payload.ngnEnabled,
            usdEnabled: payload.usdEnabled,
            businessTimezone,
            maintenanceMode: payload.maintenanceMode,
        },
    });
    return { ok: true };
});
exports.adminGetProviderStatus = (0, https_1.onCall)({
    secrets: [
        flwSecrets_1.flwClientId,
        flwSecrets_1.flwClientSecret,
        flwSecrets_1.flwEncryptionKey,
        flwSecrets_1.flwWebhookHash,
        secrets_1.resendApiKey,
        secrets_1.resendFromEmail,
        secrets_1.termiiApiKey,
        secrets_1.termiiSenderId,
    ],
}, async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_provider_status');
    return buildNonSecretProviderStatus({
        flwClientId: (0, secrets_1.getSecretValue)(flwSecrets_1.flwClientId, 'FLW_CLIENT_ID'),
        flwClientSecret: (0, secrets_1.getSecretValue)(flwSecrets_1.flwClientSecret, 'FLW_CLIENT_SECRET'),
        flwEncryptionKey: (0, secrets_1.getSecretValue)(flwSecrets_1.flwEncryptionKey, 'FLW_ENCRYPTION_KEY'),
        flwHash: (0, secrets_1.getSecretValue)(flwSecrets_1.flwWebhookHash, 'FLW_WEBHOOK_HASH'),
        resendKey: (0, secrets_1.getSecretValue)(secrets_1.resendApiKey, 'RESEND_API_KEY'),
        resendFrom: (0, secrets_1.getSecretValue)(secrets_1.resendFromEmail, 'RESEND_FROM_EMAIL'),
        termiiKey: (0, secrets_1.getSecretValue)(secrets_1.termiiApiKey, 'TERMII_API_KEY'),
        termiiSender: (0, secrets_1.getSecretValue)(secrets_1.termiiSenderId, 'TERMII_SENDER_ID'),
    });
});
//# sourceMappingURL=settings.js.map