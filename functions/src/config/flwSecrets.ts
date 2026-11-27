import { defineSecret } from 'firebase-functions/params';

// Isolated Flutterwave live-only secrets so non-Flutterwave functions can deploy
// before FLW_SECRET_KEY and FLW_WEBHOOK_HASH are provisioned in Secret Manager.
export const flwSecretKey = defineSecret('FLW_SECRET_KEY');
export const flwWebhookHash = defineSecret('FLW_WEBHOOK_HASH');
