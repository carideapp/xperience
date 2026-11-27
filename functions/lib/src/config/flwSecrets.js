"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.flwWebhookHash = exports.flwSecretKey = void 0;
const params_1 = require("firebase-functions/params");
// Isolated Flutterwave live-only secrets so non-Flutterwave functions can deploy
// before FLW_SECRET_KEY and FLW_WEBHOOK_HASH are provisioned in Secret Manager.
exports.flwSecretKey = (0, params_1.defineSecret)('FLW_SECRET_KEY');
exports.flwWebhookHash = (0, params_1.defineSecret)('FLW_WEBHOOK_HASH');
//# sourceMappingURL=flwSecrets.js.map