import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, Timestamp } from '../config/firebase';
import {
  getSecretValue,
  isLiveFlutterwaveV4Config,
  resendApiKey,
  resendFromEmail,
  termiiApiKey,
  termiiSenderId,
} from '../config/secrets';
import {
  flwClientId,
  flwClientSecret,
  flwEncryptionKey,
  flwWebhookHash,
} from '../config/flwSecrets';
import { requireAdminPermission, toIso, writeAdminAuditLog } from './rbac';

export function buildNonSecretProviderStatus(env: {
  flwClientId: string | null;
  flwClientSecret: string | null;
  flwEncryptionKey: string | null;
  flwHash: string | null;
  resendKey: string | null;
  resendFrom: string | null;
  termiiKey: string | null;
  termiiSender: string | null;
}) {
  return {
    flutterwaveConfigured: Boolean(
      isLiveFlutterwaveV4Config(env.flwClientId, env.flwClientSecret) && env.flwEncryptionKey
    ),
    flutterwaveWebhookConfigured: Boolean(env.flwHash),
    resendConfigured: Boolean(env.resendKey && env.resendFrom),
    resendFromEmail: env.resendFrom ?? null,
    termiiConfigured: Boolean(env.termiiKey && env.termiiSender),
    termiiSenderId: env.termiiSender ?? null,
  };
}

export function validateMaintenanceAndSupportSettings(
  data: Record<string, unknown>
): {
  maintenanceMode: boolean;
  maintenanceMessage: string | null;
  supportEmail: string | null;
  supportPhone: string | null;
} {
  if (
    data.maintenanceMode !== undefined &&
    typeof data.maintenanceMode !== 'boolean'
  ) {
    throw new HttpsError('invalid-argument', 'maintenanceMode must be a boolean.');
  }
  const maintenanceMode = data.maintenanceMode === true;

  let maintenanceMessage: string | null = null;
  if (data.maintenanceMessage !== undefined && data.maintenanceMessage !== null) {
    if (typeof data.maintenanceMessage !== 'string') {
      throw new HttpsError('invalid-argument', 'maintenanceMessage must be a string or null.');
    }
    const trimmed = data.maintenanceMessage.trim();
    if (trimmed.length > 500) {
      throw new HttpsError(
        'invalid-argument',
        'maintenanceMessage must be 500 characters or fewer.'
      );
    }
    maintenanceMessage = trimmed.length > 0 ? trimmed : null;
  }

  let supportEmail: string | null = null;
  if (data.supportEmail !== undefined && data.supportEmail !== null) {
    if (typeof data.supportEmail !== 'string') {
      throw new HttpsError('invalid-argument', 'supportEmail must be a string or null.');
    }
    const trimmed = data.supportEmail.trim().toLowerCase();
    if (trimmed.length > 0) {
      if (trimmed.length > 150 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmed)) {
        throw new HttpsError('invalid-argument', 'supportEmail must be a valid email address.');
      }
      supportEmail = trimmed;
    }
  }

  let supportPhone: string | null = null;
  if (data.supportPhone !== undefined && data.supportPhone !== null) {
    if (typeof data.supportPhone !== 'string') {
      throw new HttpsError('invalid-argument', 'supportPhone must be a string or null.');
    }
    const trimmed = data.supportPhone.trim();
    if (trimmed.length > 40) {
      throw new HttpsError('invalid-argument', 'supportPhone must be 40 characters or fewer.');
    }
    supportPhone = trimmed.length > 0 ? trimmed : null;
  }

  return { maintenanceMode, maintenanceMessage, supportEmail, supportPhone };
}

export const adminGetPlatformSettings = onCall(async (request) => {
  requireAdminPermission(request, 'manage_platform_settings');
  const snap = await db.collection('platform_settings').doc('global').get();
  if (!snap.exists) {
    return { settings: null };
  }
  const d = snap.data()!;
  return {
    settings: {
      paymentProviderConfigured: Boolean(d.paymentProviderConfigured),
      ngnEnabled: Boolean(d.ngnEnabled),
      usdEnabled: Boolean(d.usdEnabled),
      enabledPaymentMethods: Array.isArray(d.enabledPaymentMethods)
        ? (d.enabledPaymentMethods as string[])
        : [],
      businessTimezone: String(d.businessTimezone ?? ''),
      saturdayWindowStartHour:
        typeof d.saturdayWindowStartHour === 'number' ? d.saturdayWindowStartHour : null,
      saturdayWindowStartMinute:
        typeof d.saturdayWindowStartMinute === 'number' ? d.saturdayWindowStartMinute : null,
      saturdayWindowEndHour:
        typeof d.saturdayWindowEndHour === 'number' ? d.saturdayWindowEndHour : null,
      saturdayWindowEndMinute:
        typeof d.saturdayWindowEndMinute === 'number' ? d.saturdayWindowEndMinute : null,
      minWithdrawalNgn: typeof d.minWithdrawalNgn === 'number' ? d.minWithdrawalNgn : null,
      minWithdrawalUsd: typeof d.minWithdrawalUsd === 'number' ? d.minWithdrawalUsd : null,
      maintenanceMode: Boolean(d.maintenanceMode),
      maintenanceMessage: (d.maintenanceMessage as string | null) ?? null,
      supportEmail: (d.supportEmail as string | null) ?? null,
      supportPhone: (d.supportPhone as string | null) ?? null,
      updatedAt: toIso(d.updatedAt),
      updatedBy: (d.updatedBy as string | null) ?? null,
    },
  };
});

export const adminSavePlatformSettings = onCall(async (request) => {
  const { uid, role } = requireAdminPermission(request, 'manage_platform_settings');
  const data = (request.data ?? {}) as Record<string, unknown>;

  const reason = typeof data.reason === 'string' ? data.reason.trim() : '';
  if (!reason) {
    throw new HttpsError('invalid-argument', 'A reason is required to update platform settings.');
  }

  const businessTimezone =
    typeof data.businessTimezone === 'string' ? data.businessTimezone.trim() : '';
  if (!businessTimezone || businessTimezone.length > 100) {
    throw new HttpsError('invalid-argument', 'Valid businessTimezone is required.');
  }
  try {
    new Intl.DateTimeFormat('en-US', { timeZone: businessTimezone }).format(new Date());
  } catch {
    throw new HttpsError('invalid-argument', 'Invalid IANA businessTimezone.');
  }

  const startHour = Number(data.saturdayWindowStartHour);
  const startMinute = Number(data.saturdayWindowStartMinute);
  const endHour = Number(data.saturdayWindowEndHour);
  const endMinute = Number(data.saturdayWindowEndMinute);

  if (
    !Number.isInteger(startHour) ||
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
    endMinute > 59
  ) {
    throw new HttpsError('invalid-argument', 'Invalid Saturday withdrawal window hours or minutes.');
  }
  if (startHour * 60 + startMinute >= endHour * 60 + endMinute) {
    throw new HttpsError(
      'invalid-argument',
      'Saturday withdrawal window end time must be after start time.'
    );
  }

  const minWithdrawalNgn =
    data.minWithdrawalNgn === null || data.minWithdrawalNgn === undefined
      ? null
      : Number(data.minWithdrawalNgn);
  const minWithdrawalUsd =
    data.minWithdrawalUsd === null || data.minWithdrawalUsd === undefined
      ? null
      : Number(data.minWithdrawalUsd);

  if (minWithdrawalNgn !== null && (!Number.isFinite(minWithdrawalNgn) || minWithdrawalNgn < 0)) {
    throw new HttpsError('invalid-argument', 'minWithdrawalNgn must be null or non-negative.');
  }
  if (minWithdrawalUsd !== null && (!Number.isFinite(minWithdrawalUsd) || minWithdrawalUsd < 0)) {
    throw new HttpsError('invalid-argument', 'minWithdrawalUsd must be null or non-negative.');
  }

  const enabledPaymentMethods = Array.isArray(data.enabledPaymentMethods)
    ? data.enabledPaymentMethods.map((m) => String(m).trim()).filter(Boolean).slice(0, 20)
    : [];

  const { maintenanceMode, maintenanceMessage, supportEmail, supportPhone } =
    validateMaintenanceAndSupportSettings(data);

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
    updatedAt: Timestamp.now(),
    updatedBy: uid,
  };

  await db.collection('platform_settings').doc('global').set(payload, { merge: true });

  await writeAdminAuditLog({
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

  return { ok: true as const };
});

export const adminGetProviderStatus = onCall(
  {
    secrets: [
      flwClientId,
      flwClientSecret,
      flwEncryptionKey,
      flwWebhookHash,
      resendApiKey,
      resendFromEmail,
      termiiApiKey,
      termiiSenderId,
    ],
  },
  async (request) => {
    requireAdminPermission(request, 'view_provider_status');

    return buildNonSecretProviderStatus({
      flwClientId: getSecretValue(flwClientId, 'FLW_CLIENT_ID'),
      flwClientSecret: getSecretValue(flwClientSecret, 'FLW_CLIENT_SECRET'),
      flwEncryptionKey: getSecretValue(flwEncryptionKey, 'FLW_ENCRYPTION_KEY'),
      flwHash: getSecretValue(flwWebhookHash, 'FLW_WEBHOOK_HASH'),
      resendKey: getSecretValue(resendApiKey, 'RESEND_API_KEY'),
      resendFrom: getSecretValue(resendFromEmail, 'RESEND_FROM_EMAIL'),
      termiiKey: getSecretValue(termiiApiKey, 'TERMII_API_KEY'),
      termiiSender: getSecretValue(termiiSenderId, 'TERMII_SENDER_ID'),
    });
  }
);
