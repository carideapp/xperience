"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.termiiSenderId = exports.termiiApiKey = exports.resendFromEmail = exports.resendApiKey = void 0;
exports.getSecretValue = getSecretValue;
exports.isLiveFlutterwaveKey = isLiveFlutterwaveKey;
exports.isLiveFlutterwaveV4Config = isLiveFlutterwaveV4Config;
const params_1 = require("firebase-functions/params");
// Live-only secrets managed in Google Cloud Secret Manager.
// Never store or fall back to test/sandbox keys.
exports.resendApiKey = (0, params_1.defineSecret)('RESEND_API_KEY');
exports.resendFromEmail = (0, params_1.defineSecret)('RESEND_FROM_EMAIL');
exports.termiiApiKey = (0, params_1.defineSecret)('TERMII_API_KEY');
exports.termiiSenderId = (0, params_1.defineSecret)('TERMII_SENDER_ID');
function getSecretValue(secret, envKey) {
    let raw;
    try {
        raw = secret.value();
    }
    catch {
        raw = process.env[envKey];
    }
    if (!raw) {
        raw = process.env[envKey];
    }
    const trimmed = raw?.trim();
    return trimmed && trimmed.length > 0 ? trimmed : null;
}
function isLiveFlutterwaveKey(key) {
    // Reject any Flutterwave test keys explicitly.
    if (key.startsWith('FLWSECK_TEST') || key.includes('_TEST-')) {
        return false;
    }
    return key.length > 0;
}
function isLiveFlutterwaveV4Config(clientId, clientSecret) {
    const id = clientId?.trim() ?? '';
    const secret = clientSecret?.trim() ?? '';
    if (!id || !secret) {
        return false;
    }
    const combined = `${id} ${secret}`;
    if (combined.includes('_TEST-') ||
        combined.includes('FLWSECK_TEST') ||
        combined.toLowerCase().includes('sandbox')) {
        return false;
    }
    return true;
}
//# sourceMappingURL=secrets.js.map