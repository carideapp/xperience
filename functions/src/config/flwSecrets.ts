import { defineSecret } from 'firebase-functions/params';

// Isolated Flutterwave v4 live-only secrets in Google Cloud Secret Manager.
export const flwClientId = defineSecret('FLW_CLIENT_ID');
export const flwClientSecret = defineSecret('FLW_CLIENT_SECRET');
export const flwEncryptionKey = defineSecret('FLW_ENCRYPTION_KEY');
export const flwWebhookHash = defineSecret('FLW_WEBHOOK_HASH');
