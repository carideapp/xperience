import { defineSecret } from 'firebase-functions/params';

// Live-only secrets managed in Google Cloud Secret Manager.
// Never store or fall back to test/sandbox keys.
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

export function isLiveFlutterwaveV4Config(
  clientId: string | null | undefined,
  clientSecret: string | null | undefined
): boolean {
  const id = clientId?.trim() ?? '';
  const secret = clientSecret?.trim() ?? '';
  if (!id || !secret) {
    return false;
  }
  const combined = `${id} ${secret}`;
  if (
    combined.includes('_TEST-') ||
    combined.includes('FLWSECK_TEST') ||
    combined.toLowerCase().includes('sandbox')
  ) {
    return false;
  }
  return true;
}
