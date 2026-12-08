"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.flwWebhookHash = exports.flwEncryptionKey = exports.flwClientSecret = exports.flwClientId = void 0;
const params_1 = require("firebase-functions/params");
// Isolated Flutterwave v4 live-only secrets in Google Cloud Secret Manager.
exports.flwClientId = (0, params_1.defineSecret)('FLW_CLIENT_ID');
exports.flwClientSecret = (0, params_1.defineSecret)('FLW_CLIENT_SECRET');
exports.flwEncryptionKey = (0, params_1.defineSecret)('FLW_ENCRYPTION_KEY');
exports.flwWebhookHash = (0, params_1.defineSecret)('FLW_WEBHOOK_HASH');
//# sourceMappingURL=flwSecrets.js.map