import { defineSecret } from 'firebase-functions/params';

// Live-only secrets managed in Google Cloud Secret Manager.
// Never store or fall back to test/sandbox keys.
export const flwSecretKey = defineSecret('FLW_SECRET_KEY');
export const flwWebhookHash = defineSecret('FLW_WEBHOOK_HASH');
export const resendApiKey = defineSecret('RESEND_API_KEY');
export const resendFromEmail = defineSecret('RESEND_FROM_EMAIL');
export const termiiApiKey = defineSecret('TERMII_API_KEY');
export const termiiSenderId = defineSecret('TERMII_SENDER_ID');

export type SecretParam = ReturnType<typeof defineSecret>;

export function getSecretValue(secret: SecretParam, envKey: string): string | null {
  let raw: string | undefined;
  try {
    raw = secret.value();
  } catch {
    raw = process.env[envKey];
  }
  if (!raw) {
    raw = process.env[envKey];
  }
  const trimmed = raw?.trim();
  return trimmed && trimmed.length > 0 ? trimmed : null;
}

export function isLiveFlutterwaveKey(key: string): boolean {
  // Reject any Flutterwave test keys explicitly.
  if (key.startsWith('FLWSECK_TEST') || key.includes('_TEST-')) {
    return false;
  }
  return key.length > 0;
}
