"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.flutterwaveWebhook = exports.verifyPaymentStatus = exports.initiateDepositPayment = exports.generateVirtualAccount = exports.initiateSubscriptionPayment = void 0;
exports.getFlutterwaveAccessToken = getFlutterwaveAccessToken;
exports.createFlutterwaveCheckout = createFlutterwaveCheckout;
exports.verifyFlutterwaveByReference = verifyFlutterwaveByReference;
exports.listFlutterwaveBanks = listFlutterwaveBanks;
exports.resolveBankAccountWithFlutterwave = resolveBankAccountWithFlutterwave;
exports.validateBvn = validateBvn;
exports.parseNigerianPhone = parseNigerianPhone;
exports.createOrGetFlutterwaveCustomer = createOrGetFlutterwaveCustomer;
exports.createFlutterwaveStaticVirtualAccount = createFlutterwaveStaticVirtualAccount;
exports.isPendingFlwChargeStatus = isPendingFlwChargeStatus;
exports.createFlutterwaveDynamicVirtualAccount = createFlutterwaveDynamicVirtualAccount;
exports.settleVirtualAccountDeposit = settleVirtualAccountDeposit;
exports.verifyFlutterwaveWebhookSignature = verifyFlutterwaveWebhookSignature;
exports.settleVerifiedTransaction = settleVerifiedTransaction;
exports.assertSufficientWalletBalanceForSubscription = assertSufficientWalletBalanceForSubscription;
const crypto = __importStar(require("crypto"));
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const flwSecrets_1 = require("../config/flwSecrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
const referralService_1 = require("../referrals/referralService");
const FLW_TOKEN_URL = 'https://idp.flutterwave.com/realms/flutterwave/protocol/openid-connect/token';
const FLW_BASE_URL = 'https://f4bexperience.flutterwave.com';
let cachedToken = null;
function requireLiveFlwCredentials() {
    const clientId = (0, secrets_1.getSecretValue)(flwSecrets_1.flwClientId, 'FLW_CLIENT_ID');
    const clientSecret = (0, secrets_1.getSecretValue)(flwSecrets_1.flwClientSecret, 'FLW_CLIENT_SECRET');
    if (!(0, secrets_1.isLiveFlutterwaveV4Config)(clientId, clientSecret)) {
        throw new https_1.HttpsError('failed-precondition', 'Payment service is not configured yet.');
    }
    return { clientId: clientId, clientSecret: clientSecret };
}
async function getFlutterwaveAccessToken(clientId, clientSecret) {
    const now = Date.now();
    if (cachedToken && cachedToken.clientId === clientId && cachedToken.expiresAtMs - 60_000 > now) {
        return cachedToken.token;
    }
    const body = new URLSearchParams({
        client_id: clientId,
        client_secret: clientSecret,
        grant_type: 'client_credentials',
    });
    const response = await fetch(FLW_TOKEN_URL, {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: body.toString(),
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || !json.access_token) {
        console.error('Flutterwave OAuth token error:', response.status);
        throw new https_1.HttpsError('internal', 'Unable to authenticate with payment provider.');
    }
    const expiresInSec = typeof json.expires_in === 'number' ? json.expires_in : 600;
    cachedToken = {
        token: json.access_token,
        expiresAtMs: now + expiresInSec * 1000,
        clientId,
    };
    return json.access_token;
}
function buildFlwHeaders(accessToken, idempotencyKey) {
    const headers = {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
        'X-Trace-Id': crypto.randomUUID(),
    };
    if (idempotencyKey) {
        headers['X-Idempotency-Key'] = idempotencyKey;
    }
    return headers;
}
async function assertPaymentPlatformEnabled(currency) {
    const settingsSnap = await firebase_1.db.collection('platform_settings').doc('global').get();
    if (!settingsSnap.exists) {
        throw new https_1.HttpsError('failed-precondition', 'Payment service is not configured yet.');
    }
    const settings = settingsSnap.data();
    if (settings.paymentProviderConfigured !== true) {
        throw new https_1.HttpsError('failed-precondition', 'Payment service is not configured yet.');
    }
    if (currency === 'NGN' && settings.ngnEnabled !== true) {
        throw new https_1.HttpsError('failed-precondition', 'NGN payments are currently unavailable.');
    }
    if (currency === 'USD' && settings.usdEnabled !== true) {
        throw new https_1.HttpsError('failed-precondition', 'USD payments are currently unavailable.');
    }
}
async function createFlutterwaveCheckout(params) {
    const response = await fetch(`${FLW_BASE_URL}/orchestration/direct-orders`, {
        method: 'POST',
        headers: buildFlwHeaders(params.accessToken, params.txRef),
        body: JSON.stringify({
            reference: params.txRef,
            amount: params.amount,
            currency: params.currency,
            redirect_url: params.redirectUrl,
            payment_options: params.paymentMethod || 'card,banktransfer,ussd',
            customer: {
                email: params.customer.email,
                name: params.customer.name,
                phone_number: params.customer.phoneNumber ?? '',
            },
            customizations: {
                title: params.title,
                description: params.description,
            },
            meta: params.meta,
        }),
    });
    const json = (await response.json().catch(() => ({})));
    const link = json.data?.link ??
        json.data?.checkout_url ??
        json.data?.next_action?.redirect_url?.url;
    if (!response.ok || !link) {
        console.error('Flutterwave v4 checkout init error:', response.status, json.message ?? '');
        throw new https_1.HttpsError('internal', 'Unable to initiate payment with provider.');
    }
    return link;
}
async function verifyFlutterwaveByReference(accessToken, txRef, chargeId) {
    if (chargeId) {
        const byIdUrl = `${FLW_BASE_URL}/charges/${encodeURIComponent(chargeId)}`;
        const byIdResp = await fetch(byIdUrl, {
            method: 'GET',
            headers: buildFlwHeaders(accessToken),
        });
        const byIdJson = (await byIdResp.json().catch(() => ({})));
        if (byIdResp.ok && byIdJson.data) {
            return byIdJson.data;
        }
    }
    if (!txRef) {
        return null;
    }
    const listUrl = `${FLW_BASE_URL}/charges?reference=${encodeURIComponent(txRef)}&size=10`;
    const response = await fetch(listUrl, {
        method: 'GET',
        headers: buildFlwHeaders(accessToken),
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || !Array.isArray(json.data)) {
        return null;
    }
    const match = json.data.find((item) => item.reference === txRef || item.tx_ref === txRef);
    return match ?? null;
}
function extractFlwErrorMessage(json, fallback) {
    const valErr = json.error?.validation_errors?.[0] ?? json.validation_errors?.[0];
    if (valErr?.message) {
        return valErr.field_name
            ? `${valErr.field_name}: ${valErr.message}`
            : valErr.message;
    }
    if (typeof json.error?.message === 'string' && json.error.message.trim()) {
        return json.error.message.trim();
    }
    if (typeof json.message === 'string' && json.message.trim()) {
        return json.message.trim();
    }
    return fallback;
}
const BANK_CACHE_TTL_MS = 60 * 60 * 1000;
const cachedBanksByCountry = new Map();
async function listFlutterwaveBanks(country = 'NG') {
    const normalizedCountry = country.trim().toUpperCase() || 'NG';
    const now = Date.now();
    const cached = cachedBanksByCountry.get(normalizedCountry);
    if (cached && cached.expiresAtMs > now) {
        return cached.banks;
    }
    const { clientId, clientSecret } = requireLiveFlwCredentials();
    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
    const response = await fetch(`${FLW_BASE_URL}/banks?country=${encodeURIComponent(normalizedCountry)}`, {
        method: 'GET',
        headers: buildFlwHeaders(accessToken),
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || !Array.isArray(json.data)) {
        console.error('Flutterwave list banks failed:', {
            status: response.status,
            country: normalizedCountry,
            error: json.error ?? json.message,
        });
        throw new https_1.HttpsError('unavailable', extractFlwErrorMessage(json, 'Unable to load supported banks right now.'));
    }
    const byCode = new Map();
    for (const item of json.data) {
        const code = typeof item.code === 'string' ? item.code.trim() : '';
        const name = typeof item.name === 'string' ? item.name.trim() : '';
        if (code && name && !byCode.has(code)) {
            byCode.set(code, { code, name });
        }
    }
    const banks = Array.from(byCode.values()).sort((a, b) => a.name.localeCompare(b.name));
    cachedBanksByCountry.set(normalizedCountry, {
        banks,
        expiresAtMs: now + BANK_CACHE_TTL_MS,
    });
    return banks;
}
async function resolveBankAccountWithFlutterwave(params) {
    const { clientId, clientSecret } = requireLiveFlwCredentials();
    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
    const response = await fetch(`${FLW_BASE_URL}/banks/account-resolve`, {
        method: 'POST',
        headers: buildFlwHeaders(accessToken),
        body: JSON.stringify({
            account: {
                code: params.bankCode,
                number: params.accountNumber,
            },
            currency: 'NGN',
        }),
    });
    const json = (await response.json().catch(() => ({})));
    const resolvedName = json.data?.account_name?.trim() || json.data?.accountName?.trim();
    if (!response.ok || !resolvedName) {
        console.error('Flutterwave bank account resolve failed:', {
            status: response.status,
            bankCode: params.bankCode,
            error: json.error ?? json.message ?? 'missing_account_name',
        });
        throw new https_1.HttpsError('invalid-argument', extractFlwErrorMessage(json, 'Could not verify bank account details.'));
    }
    return resolvedName;
}
function validateBvn(raw) {
    if (typeof raw !== 'string') {
        throw new https_1.HttpsError('invalid-argument', 'Please enter a valid 11-digit BVN.');
    }
    const trimmed = raw.trim();
    if (!/^\d{11}$/.test(trimmed)) {
        throw new https_1.HttpsError('invalid-argument', 'Please enter a valid 11-digit BVN.');
    }
    return trimmed;
}
function parseNigerianPhone(rawPhone) {
    if (typeof rawPhone !== 'string') {
        return undefined;
    }
    const cleaned = rawPhone.trim().replace(/[\s\-().]/g, '');
    if (!cleaned) {
        return undefined;
    }
    const plus234Match = /^\+234([1-9]\d{9})$/.exec(cleaned);
    if (plus234Match) {
        return { country_code: '234', number: plus234Match[1] };
    }
    const bare234Match = /^234([1-9]\d{9})$/.exec(cleaned);
    if (bare234Match) {
        return { country_code: '234', number: bare234Match[1] };
    }
    const localZeroMatch = /^0([1-9]\d{9})$/.exec(cleaned);
    if (localZeroMatch) {
        return { country_code: '234', number: localZeroMatch[1] };
    }
    const tenDigitMatch = /^([1-9]\d{9})$/.exec(cleaned);
    if (tenDigitMatch) {
        return { country_code: '234', number: tenDigitMatch[1] };
    }
    return undefined;
}
async function createOrGetFlutterwaveCustomer(accessToken, input) {
    const email = input.email.trim();
    const payload = {
        email,
        name: {
            first: input.firstName.trim(),
            last: input.lastName.trim(),
        },
    };
    if (input.phone) {
        payload.phone = {
            country_code: input.phone.country_code,
            number: input.phone.number,
        };
    }
    const response = await fetch(`${FLW_BASE_URL}/customers`, {
        method: 'POST',
        headers: buildFlwHeaders(accessToken),
        body: JSON.stringify(payload),
    });
    const json = (await response.json().catch(() => ({})));
    if (response.ok && typeof json.data?.id === 'string' && json.data.id.trim()) {
        return json.data.id.trim();
    }
    const errorMessage = extractFlwErrorMessage(json, '');
    const isDuplicate = response.status === 409 ||
        json.error?.code === 'RESOURCE_CONFLICT' ||
        /already\s+exists|duplicate/i.test(errorMessage);
    if (isDuplicate) {
        const lookupResponse = await fetch(`${FLW_BASE_URL}/customers?email=${encodeURIComponent(email)}`, {
            method: 'GET',
            headers: buildFlwHeaders(accessToken),
        });
        const lookupJson = (await lookupResponse.json().catch(() => ({})));
        if (lookupResponse.ok && lookupJson.data) {
            if (Array.isArray(lookupJson.data)) {
                const exact = lookupJson.data.find((item) => typeof item.email === 'string' &&
                    item.email.trim().toLowerCase() === email.toLowerCase() &&
                    typeof item.id === 'string' &&
                    item.id.trim().length > 0);
                const fallback = lookupJson.data.find((item) => typeof item.id === 'string' && item.id.trim().length > 0);
                const foundId = exact?.id?.trim() ?? fallback?.id?.trim();
                if (foundId) {
                    return foundId;
                }
            }
            else if (typeof lookupJson.data.id === 'string' &&
                lookupJson.data.id.trim()) {
                return lookupJson.data.id.trim();
            }
        }
        console.error('Flutterwave customer lookup error:', {
            status: lookupResponse.status,
            code: lookupJson.error?.code ?? null,
        });
        throw new https_1.HttpsError('unavailable', extractFlwErrorMessage(lookupJson, 'Unable to retrieve existing customer profile with payment provider.'));
    }
    console.error('Flutterwave customer create error:', {
        status: response.status,
        code: json.error?.code ?? null,
    });
    throw new https_1.HttpsError(response.status === 400 || response.status === 422 ? 'invalid-argument' : 'internal', extractFlwErrorMessage(json, 'Unable to register customer with payment provider.'));
}
async function createFlutterwaveStaticVirtualAccount(accessToken, input) {
    const response = await fetch(`${FLW_BASE_URL}/virtual-accounts`, {
        method: 'POST',
        headers: buildFlwHeaders(accessToken, input.reference),
        body: JSON.stringify({
            reference: input.reference,
            customer_id: input.customerId,
            amount: 0,
            currency: 'NGN',
            account_type: 'static',
            bvn: input.bvn,
            narration: input.narration,
        }),
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || !json.data) {
        console.error('Flutterwave static virtual account creation failed:', {
            status: response.status,
            code: json.error?.code ?? null,
        });
        throw new https_1.HttpsError(response.status === 400 || response.status === 422 ? 'invalid-argument' : 'internal', extractFlwErrorMessage(json, 'Unable to generate virtual account right now.'));
    }
    const d = json.data;
    const flwVirtualAccountId = typeof d.id === 'string' ? d.id.trim() : '';
    const accountNumber = typeof d.account_number === 'string' ? d.account_number.trim() : '';
    const bankName = typeof d.account_bank_name === 'string' && d.account_bank_name.trim()
        ? d.account_bank_name.trim()
        : typeof d.bank_name === 'string'
            ? d.bank_name.trim()
            : '';
    const accountName = typeof d.account_name === 'string' && d.account_name.trim()
        ? d.account_name.trim()
        : typeof d.note === 'string' && d.note.trim()
            ? d.note.trim()
            : input.narration;
    const bankCode = typeof d.bank_code === 'string' && d.bank_code.trim()
        ? d.bank_code.trim()
        : null;
    const reference = typeof d.reference === 'string' && d.reference.trim()
        ? d.reference.trim()
        : input.reference;
    const status = typeof d.status === 'string' && d.status.trim()
        ? d.status.trim().toLowerCase()
        : 'active';
    if (!accountNumber || !bankName) {
        console.error('Flutterwave static virtual account returned incomplete fields:', {
            hasAccountNumber: Boolean(accountNumber),
            hasBankName: Boolean(bankName),
        });
        throw new https_1.HttpsError('internal', 'Payment provider returned incomplete virtual account details.');
    }
    return {
        flwVirtualAccountId,
        accountNumber,
        accountName,
        bankName,
        bankCode,
        reference,
        status,
    };
}
function isPendingFlwChargeStatus(status) {
    const normalized = String(status ?? '').trim().toLowerCase();
    return (normalized === 'pending' ||
        normalized === 'processing' ||
        normalized === 'created' ||
        normalized === 'initiated');
}
async function createFlutterwaveDynamicVirtualAccount(accessToken, input) {
    const roundedAmount = (0, helpers_1.roundMoney)(input.amount);
    const response = await fetch(`${FLW_BASE_URL}/virtual-accounts`, {
        method: 'POST',
        headers: buildFlwHeaders(accessToken, input.reference),
        body: JSON.stringify({
            reference: input.reference,
            customer_id: input.customerId,
            currency: 'NGN',
            amount: roundedAmount,
            account_type: 'dynamic',
            expiry: input.expirySeconds ?? 3600,
            narration: input.narration,
        }),
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || !json.data) {
        console.error('Flutterwave dynamic virtual account creation failed:', {
            status: response.status,
            code: json.error?.code ?? null,
        });
        throw new https_1.HttpsError('internal', extractFlwErrorMessage(json, 'Unable to generate bank transfer account right now.'));
    }
    const d = json.data;
    const flwVirtualAccountId = typeof d.id === 'string' ? d.id.trim() : '';
    const accountNumber = typeof d.account_number === 'string' ? d.account_number.trim() : '';
    const bankName = typeof d.account_bank_name === 'string' && d.account_bank_name.trim()
        ? d.account_bank_name.trim()
        : typeof d.bank_name === 'string'
            ? d.bank_name.trim()
            : '';
    const accountName = typeof d.account_name === 'string' && d.account_name.trim()
        ? d.account_name.trim()
        : typeof d.note === 'string' && d.note.trim()
            ? d.note.trim()
            : input.narration;
    const expiresAt = typeof d.account_expiration_datetime === 'string' &&
        d.account_expiration_datetime.trim()
        ? d.account_expiration_datetime.trim()
        : null;
    const reference = typeof d.reference === 'string' && d.reference.trim()
        ? d.reference.trim()
        : input.reference;
    if (!accountNumber || !bankName) {
        console.error('Flutterwave dynamic virtual account returned incomplete fields:', {
            hasAccountNumber: Boolean(accountNumber),
            hasBankName: Boolean(bankName),
        });
        throw new https_1.HttpsError('internal', 'Payment provider returned incomplete bank transfer account details.');
    }
    return {
        flwVirtualAccountId,
        accountNumber,
        accountName,
        bankName,
        expiresAt,
        reference,
    };
}
async function settleVirtualAccountDeposit(params) {
    const v = params.verifiedData;
    const paidStatus = String(v.status ?? '').toLowerCase();
    const isPaid = paidStatus === 'succeeded' || paidStatus === 'successful';
    const paidCurrency = String(v.currency ?? '').toUpperCase();
    const paidAmount = Number(v.amount ?? 0);
    const chargeId = String(v.id ?? '').trim();
    if (!isPaid ||
        paidCurrency !== 'NGN' ||
        !Number.isFinite(paidAmount) ||
        paidAmount <= 0 ||
        !chargeId) {
        return {
            status: 'ignored_invalid_charge',
            reference: chargeId ? `FLWVA-${chargeId}` : '',
            credited: false,
        };
    }
    const ledgerRef = `FLWVA-${chargeId}`;
    const webhookData = (params.webhookPayload?.data ?? {});
    const webhookAccount = (webhookData.account ?? {});
    const webhookCustomer = (webhookData.customer ?? {});
    const verifiedRef = String(v.reference ?? v.tx_ref ?? webhookData.reference ?? webhookData.tx_ref ?? '').trim();
    const accountNumber = String(v.account?.account_number ??
        webhookAccount.account_number ??
        webhookData.account_number ??
        '').trim();
    const customerId = String(v.customer_id ??
        v.customer?.id ??
        webhookData.customer_id ??
        webhookCustomer.id ??
        '').trim();
    let matchedDoc = null;
    if (verifiedRef) {
        const byRefSnap = await firebase_1.db
            .collection('virtual_accounts')
            .where('flwReference', '==', verifiedRef)
            .limit(1)
            .get();
        if (!byRefSnap.empty) {
            matchedDoc = byRefSnap.docs[0];
        }
    }
    if (!matchedDoc && accountNumber) {
        const byAccountSnap = await firebase_1.db
            .collection('virtual_accounts')
            .where('accountNumber', '==', accountNumber)
            .limit(1)
            .get();
        if (!byAccountSnap.empty) {
            matchedDoc = byAccountSnap.docs[0];
        }
    }
    if (!matchedDoc && customerId) {
        const byCustomerSnap = await firebase_1.db
            .collection('virtual_accounts')
            .where('flwCustomerId', '==', customerId)
            .limit(1)
            .get();
        if (!byCustomerSnap.empty) {
            matchedDoc = byCustomerSnap.docs[0];
        }
    }
    if (!matchedDoc) {
        console.warn('Unmatched virtual account deposit webhook ignored:', { ledgerRef });
        return { status: 'ignored_unmatched_va', reference: ledgerRef, credited: false };
    }
    const vaData = matchedDoc.data();
    const userId = String(vaData.userId ?? matchedDoc.id);
    const virtualAccountNumber = String(vaData.accountNumber ?? accountNumber);
    const virtualAccountBankName = String(vaData.bankName ?? v.account?.account_bank_name ?? '');
    const creditAmount = (0, helpers_1.roundMoney)(paidAmount);
    const txResult = await firebase_1.db.runTransaction(async (trx) => {
        const txRefDoc = firebase_1.db.collection('wallet_transactions').doc(ledgerRef);
        const walletRef = firebase_1.db.collection('wallets').doc(userId);
        const [txSnap, walletSnap] = await Promise.all([
            trx.get(txRefDoc),
            trx.get(walletRef),
        ]);
        if (txSnap.exists) {
            const existingStatus = String(txSnap.data()?.status ?? '').toLowerCase();
            if (existingStatus === 'successful' || existingStatus === 'succeeded') {
                return { credited: false, status: 'already_settled' };
            }
        }
        trx.set(txRefDoc, {
            userId,
            type: 'deposit',
            status: 'successful',
            amount: creditAmount,
            currency: 'NGN',
            paymentMethod: 'virtual_account',
            paymentProvider: 'flutterwave',
            reference: ledgerRef,
            providerReference: v.flw_ref ?? v.reference ?? ledgerRef,
            providerChargeId: chargeId,
            virtualAccountNumber,
            virtualAccountBankName,
            description: 'NGN wallet deposit via personal virtual account',
            relatedEntityId: userId,
            relatedEntityLabel: 'NGN Wallet',
            createdAt: firebase_1.FieldValue.serverTimestamp(),
            completedAt: firebase_1.FieldValue.serverTimestamp(),
            updatedAt: firebase_1.FieldValue.serverTimestamp(),
        });
        trx.set(walletRef, {
            userId,
            availableNgn: firebase_1.FieldValue.increment(creditAmount),
            updatedAt: firebase_1.FieldValue.serverTimestamp(),
            ...(walletSnap.exists ? {} : { createdAt: firebase_1.FieldValue.serverTimestamp() }),
        }, { merge: true });
        return { credited: true, status: 'successful' };
    });
    if (txResult.credited) {
        const userSnap = await firebase_1.db.collection('users').doc(userId).get();
        const email = userSnap.data()?.email;
        const firstName = userSnap.data()?.firstName ?? 'Investor';
        const amountLabel = `NGN ${creditAmount.toLocaleString('en-US', {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2,
        })}`;
        await Promise.all([
            (0, helpers_1.writeNotification)({
                userId,
                title: 'Deposit Confirmed',
                body: `Your wallet has been credited with ${amountLabel}.`,
                category: 'financial',
                relatedRoute: '/wallet',
                relatedId: ledgerRef,
            }),
            (0, helpers_1.writeActivityFeed)({
                userId,
                title: 'Wallet Deposit',
                subtitle: 'NGN deposit via personal virtual account',
                category: 'deposit',
                amountLabel: `+${amountLabel}`,
                relatedId: ledgerRef,
            }),
            (0, helpers_1.writeAuditLog)({
                actorId: userId,
                actorRole: 'system',
                action: 'deposit_verified',
                targetCollection: 'wallet_transactions',
                targetId: ledgerRef,
                metadata: {
                    currency: 'NGN',
                    amount: creditAmount,
                    paymentMethod: 'virtual_account',
                },
            }),
        ]);
        if (email) {
            await (0, resend_1.sendResendEmailSafe)({
                to: email,
                subject: 'XperienceFx Deposit Confirmation',
                html: (0, resend_1.buildTransactionalEmailHtml)({
                    heading: 'Deposit Confirmed',
                    greeting: `Hello ${firstName},`,
                    bodyLines: [
                        'Your NGN bank transfer to your personal virtual account has been verified and credited to your available balance.',
                    ],
                    details: [
                        { label: 'Amount', value: amountLabel },
                        { label: 'Reference', value: ledgerRef },
                        { label: 'Status', value: 'Successful' },
                    ],
                }),
            });
        }
    }
    return {
        status: txResult.status,
        reference: ledgerRef,
        credited: txResult.credited,
    };
}
function verifyFlutterwaveWebhookSignature(rawBody, signatureHeader, configuredHash) {
    if (!signatureHeader || !configuredHash)
        return false;
    const expected = crypto
        .createHmac('sha256', configuredHash.trim())
        .update(rawBody)
        .digest('base64');
    const a = Buffer.from(signatureHeader.trim());
    const b = Buffer.from(expected);
    if (a.length !== b.length)
        return false;
    return crypto.timingSafeEqual(a, b);
}
async function settleVerifiedTransaction(params) {
    const txRef = params.txRef;
    const v = params.verifiedData;
    const txRefDoc = firebase_1.db.collection('wallet_transactions').doc(txRef);
    const outcome = await firebase_1.db.runTransaction(async (trx) => {
        const txSnap = await trx.get(txRefDoc);
        if (!txSnap.exists) {
            throw new https_1.HttpsError('not-found', 'Transaction reference not found.');
        }
        const txData = txSnap.data();
        const userId = String(txData.userId);
        const txType = String(txData.type);
        const expectedCurrency = String(txData.currency).toUpperCase();
        const expectedAmount = Number(txData.amount);
        if (txData.status === 'successful') {
            return {
                alreadyProcessed: true,
                status: 'successful',
                type: txType,
                userId,
                currency: expectedCurrency,
                amount: expectedAmount,
                packageId: txData.relatedEntityId,
                packageName: txData.relatedEntityLabel,
                validityMonths: Number(txData.validityMonths ?? 0),
            };
        }
        const paidStatus = String(v.status ?? '').toLowerCase();
        const isPaid = paidStatus === 'succeeded' || paidStatus === 'successful';
        const paidCurrency = String(v.currency ?? '').toUpperCase();
        const paidAmount = Number(v.amount ?? 0);
        if (!isPaid ||
            paidCurrency !== expectedCurrency ||
            paidAmount + 0.001 < expectedAmount) {
            trx.update(txRefDoc, {
                status: paidStatus === 'cancelled' || paidStatus === 'voided' ? 'cancelled' : 'failed',
                flwTransactionId: v.id ?? null,
                flwRef: v.flw_ref ?? v.reference ?? null,
                updatedAt: firebase_1.Timestamp.now(),
            });
            return {
                alreadyProcessed: false,
                status: 'failed',
                type: txType,
                userId,
                currency: expectedCurrency,
                amount: expectedAmount,
                packageId: txData.relatedEntityId,
                packageName: txData.relatedEntityLabel,
                validityMonths: Number(txData.validityMonths ?? 0),
            };
        }
        const now = new Date();
        const nowTs = firebase_1.Timestamp.fromDate(now);
        // Hoist all reads before any transaction writes (Firestore requirement).
        let commConfigSnap = null;
        let subscriberUserSnap = null;
        let referralConfigSnap = null;
        let referralSnap = null;
        let existingReferralCommSnap = null;
        let referrerWalletSnap = null;
        if (txType === 'subscriptionPayment') {
            [
                commConfigSnap,
                subscriberUserSnap,
                referralConfigSnap,
                referralSnap,
                existingReferralCommSnap,
            ] = await Promise.all([
                trx.get(firebase_1.db.collection('platform_settings').doc('commission_config')),
                trx.get(firebase_1.db.collection('users').doc(userId)),
                trx.get(firebase_1.db.collection('platform_settings').doc('referral_config')),
                trx.get(firebase_1.db.collection('referrals').doc(userId)),
                trx.get(firebase_1.db.collection('referral_commissions').doc(`dir_${txRef}`)),
            ]);
            const referredBy = subscriberUserSnap.exists && typeof subscriberUserSnap.data()?.referredBy === 'string'
                ? String(subscriberUserSnap.data().referredBy).trim()
                : '';
            if (referredBy && referredBy !== userId) {
                referrerWalletSnap = await trx.get(firebase_1.db.collection('referral_wallets').doc(referredBy));
            }
        }
        trx.update(txRefDoc, {
            status: 'successful',
            flwTransactionId: v.id ?? null,
            flwRef: v.flw_ref ?? v.reference ?? null,
            paymentMethod: v.payment_method?.type ?? v.payment_type ?? txData.paymentMethod ?? null,
            verifiedAt: nowTs,
            updatedAt: nowTs,
        });
        if (txType === 'deposit') {
            const walletRef = firebase_1.db.collection('wallets').doc(userId);
            const balanceField = expectedCurrency === 'NGN' ? 'availableNgn' : 'availableUsd';
            trx.set(walletRef, {
                userId,
                [balanceField]: firebase_1.FieldValue.increment((0, helpers_1.roundMoney)(expectedAmount)),
                updatedAt: nowTs,
            }, { merge: true });
        }
        else if (txType === 'subscriptionPayment') {
            const packageId = String(txData.relatedEntityId ?? '');
            const packageName = String(txData.relatedEntityLabel ?? packageId);
            const validityMonths = Number(txData.validityMonths ?? 12);
            const expiryDate = (0, helpers_1.addMonthsExact)(now, validityMonths);
            const subRef = firebase_1.db.collection('subscriptions').doc(txRef);
            trx.set(subRef, {
                userId,
                packageId,
                packageName,
                pricePaid: (0, helpers_1.roundMoney)(expectedAmount),
                currency: expectedCurrency,
                validityMonths,
                startDate: nowTs,
                expiryDate: firebase_1.Timestamp.fromDate(expiryDate),
                status: 'active',
                paymentReference: txRef,
                createdAt: nowTs,
            });
            // Developer commission accrual only on verified qualifying subscriptions,
            // using admin-configured rate if present (never hardcoded).
            if (commConfigSnap && commConfigSnap.exists) {
                const commCfg = commConfigSnap.data();
                const rates = (commCfg.rates ?? {});
                const rawRate = rates[packageId];
                if (typeof rawRate === 'number' && rawRate > 0) {
                    const commissionAmount = (0, helpers_1.roundMoney)((expectedAmount * rawRate) / 100);
                    trx.set(firebase_1.db.collection('commissions').doc(txRef), {
                        subscriptionId: txRef,
                        userId,
                        packageId,
                        packageName,
                        currency: expectedCurrency,
                        subscriptionAmount: (0, helpers_1.roundMoney)(expectedAmount),
                        commissionRatePercent: rawRate,
                        commissionAmount,
                        status: 'pending',
                        createdAt: nowTs,
                    });
                }
            }
            // Direct referral commission credit on verified subscription payment (if referrer exists).
            if (subscriberUserSnap && referralConfigSnap && referralSnap && existingReferralCommSnap) {
                (0, referralService_1.creditDirectReferralCommissionInTx)({
                    trx,
                    txRef,
                    subscriberUid: userId,
                    paidAmount: expectedAmount,
                    currency: expectedCurrency,
                    packageId,
                    packageName,
                    nowTs,
                    userSnap: subscriberUserSnap,
                    referralConfigSnap,
                    referralSnap,
                    existingCommissionSnap: existingReferralCommSnap,
                    referrerWalletSnap,
                });
            }
        }
        return {
            alreadyProcessed: false,
            status: 'successful',
            type: txType,
            userId,
            currency: expectedCurrency,
            amount: expectedAmount,
            packageId: txData.relatedEntityId,
            packageName: txData.relatedEntityLabel,
            validityMonths: Number(txData.validityMonths ?? 0),
        };
    });
    if (!outcome.alreadyProcessed && outcome.status === 'successful') {
        const userSnap = await firebase_1.db.collection('users').doc(outcome.userId).get();
        const email = userSnap.data()?.email;
        const firstName = userSnap.data()?.firstName ?? 'Investor';
        const amountLabel = `${outcome.currency} ${outcome.amount.toLocaleString('en-US', {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2,
        })}`;
        if (outcome.type === 'deposit') {
            await Promise.all([
                (0, helpers_1.writeNotification)({
                    userId: outcome.userId,
                    title: 'Deposit Confirmed',
                    body: `Your wallet has been credited with ${amountLabel}.`,
                    category: 'financial',
                    relatedRoute: '/wallet',
                    relatedId: txRef,
                }),
                (0, helpers_1.writeActivityFeed)({
                    userId: outcome.userId,
                    title: 'Wallet Deposit',
                    subtitle: 'Deposit verified via Flutterwave',
                    category: 'deposit',
                    amountLabel: `+${amountLabel}`,
                    relatedId: txRef,
                }),
                (0, helpers_1.writeAuditLog)({
                    actorId: outcome.userId,
                    actorRole: 'system',
                    action: 'deposit_verified',
                    targetCollection: 'wallet_transactions',
                    targetId: txRef,
                    metadata: { currency: outcome.currency, amount: outcome.amount },
                }),
            ]);
            if (email) {
                await (0, resend_1.sendResendEmailSafe)({
                    to: email,
                    subject: 'XperienceFx Deposit Confirmation',
                    html: (0, resend_1.buildTransactionalEmailHtml)({
                        heading: 'Deposit Confirmed',
                        greeting: `Hello ${firstName},`,
                        bodyLines: ['Your wallet deposit has been verified and credited to your available balance.'],
                        details: [
                            { label: 'Amount', value: amountLabel },
                            { label: 'Reference', value: txRef },
                            { label: 'Status', value: 'Successful' },
                        ],
                    }),
                });
            }
        }
        else if (outcome.type === 'subscriptionPayment') {
            await Promise.all([
                (0, helpers_1.writeNotification)({
                    userId: outcome.userId,
                    title: 'Subscription Activated',
                    body: `Your ${outcome.packageName ?? 'package'} subscription is now active.`,
                    category: 'subscription',
                    relatedRoute: '/packages',
                    relatedId: txRef,
                }),
                (0, helpers_1.writeActivityFeed)({
                    userId: outcome.userId,
                    title: 'Subscription Activated',
                    subtitle: outcome.packageName ?? 'Package subscription',
                    category: 'subscription',
                    amountLabel,
                    relatedId: txRef,
                }),
                (0, helpers_1.writeAuditLog)({
                    actorId: outcome.userId,
                    actorRole: 'system',
                    action: 'subscription_activated',
                    targetCollection: 'subscriptions',
                    targetId: txRef,
                    metadata: { packageId: outcome.packageId, currency: outcome.currency, amount: outcome.amount },
                }),
            ]);
            if (email) {
                await (0, resend_1.sendResendEmailSafe)({
                    to: email,
                    subject: `XperienceFx ${outcome.packageName ?? 'Subscription'} Activated`,
                    html: (0, resend_1.buildTransactionalEmailHtml)({
                        heading: 'Subscription Confirmed',
                        greeting: `Hello ${firstName},`,
                        bodyLines: [
                            `Your ${outcome.packageName ?? 'XperienceFx'} subscription is now active for ${outcome.validityMonths} months.`,
                        ],
                        details: [
                            { label: 'Package', value: outcome.packageName ?? outcome.packageId ?? 'Subscription' },
                            { label: 'Amount Paid', value: amountLabel },
                            { label: 'Reference', value: txRef },
                        ],
                    }),
                });
            }
        }
    }
    return {
        alreadyProcessed: outcome.alreadyProcessed,
        status: outcome.status,
        type: outcome.type,
        userId: outcome.userId,
    };
}
function assertSufficientWalletBalanceForSubscription(params) {
    const available = (0, helpers_1.roundMoney)(params.availableBalance);
    const required = (0, helpers_1.roundMoney)(params.requiredAmount);
    if (available + 0.0001 < required) {
        throw new https_1.HttpsError('failed-precondition', `Insufficient ${params.currency} wallet balance. Please fund your wallet to subscribe.`, {
            code: 'INSUFFICIENT_WALLET_BALANCE',
            currency: params.currency,
            requiredAmount: required,
            availableBalance: available,
        });
    }
}
exports.initiateSubscriptionPayment = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const packageId = data.packageId?.trim();
    if (!packageId) {
        throw new https_1.HttpsError('invalid-argument', 'Package ID is required.');
    }
    const currency = (0, helpers_1.normalizeCurrency)(data.currency);
    const txRef = (0, helpers_1.generateReference)('XFXSUB');
    const result = await firebase_1.db.runTransaction(async (trx) => {
        const walletRef = firebase_1.db.collection('wallets').doc(uid);
        const pkgRef = firebase_1.db.collection('packages').doc(packageId);
        const userRef = firebase_1.db.collection('users').doc(uid);
        const commConfigRef = firebase_1.db.collection('platform_settings').doc('commission_config');
        const referralConfigRef = firebase_1.db.collection('platform_settings').doc('referral_config');
        const referralRef = firebase_1.db.collection('referrals').doc(uid);
        const existingReferralCommRef = firebase_1.db
            .collection('referral_commissions')
            .doc(`dir_${txRef}`);
        // Hoist all reads before any writes (Firestore transaction requirement).
        const [walletSnap, pkgSnap, userSnap, commConfigSnap, referralConfigSnap, referralSnap, existingReferralCommSnap,] = await Promise.all([
            trx.get(walletRef),
            trx.get(pkgRef),
            trx.get(userRef),
            trx.get(commConfigRef),
            trx.get(referralConfigRef),
            trx.get(referralRef),
            trx.get(existingReferralCommRef),
        ]);
        const referredBy = userSnap.exists && typeof userSnap.data()?.referredBy === 'string'
            ? String(userSnap.data().referredBy).trim()
            : '';
        let referrerWalletSnap = null;
        if (referredBy && referredBy !== uid) {
            referrerWalletSnap = await trx.get(firebase_1.db.collection('referral_wallets').doc(referredBy));
        }
        if (!pkgSnap.exists) {
            throw new https_1.HttpsError('not-found', 'Selected package was not found.');
        }
        const pkg = pkgSnap.data();
        if (pkg.isAvailable !== true) {
            throw new https_1.HttpsError('failed-precondition', 'This package is currently unavailable.');
        }
        const price = currency === 'NGN' ? pkg.subscriptionPriceNgn : pkg.subscriptionPriceUsd;
        const validityMonths = pkg.validityMonths;
        if (typeof price !== 'number' ||
            price <= 0 ||
            typeof validityMonths !== 'number' ||
            validityMonths <= 0) {
            throw new https_1.HttpsError('failed-precondition', 'Price not configured for this package.');
        }
        const amount = (0, helpers_1.roundMoney)(Number(price));
        const availableField = currency === 'NGN' ? 'availableNgn' : 'availableUsd';
        const availableBalance = walletSnap.exists
            ? (0, helpers_1.roundMoney)(Number(walletSnap.data()?.[availableField] ?? 0))
            : 0;
        assertSufficientWalletBalanceForSubscription({
            currency,
            availableBalance,
            requiredAmount: amount,
        });
        const now = new Date();
        const nowTs = firebase_1.Timestamp.fromDate(now);
        const expiryDate = (0, helpers_1.addMonthsExact)(now, validityMonths);
        const expiryTs = firebase_1.Timestamp.fromDate(expiryDate);
        const packageName = String(pkg.name ?? packageId);
        // 1. Debit user's available wallet balance in matching currency.
        trx.update(walletRef, {
            [availableField]: firebase_1.FieldValue.increment(-amount),
            updatedAt: nowTs,
        });
        // 2. Append successful subscription payment ledger record.
        trx.set(firebase_1.db.collection('wallet_transactions').doc(txRef), {
            userId: uid,
            reference: txRef,
            type: 'subscriptionPayment',
            currency,
            amount,
            status: 'successful',
            createdAt: nowTs,
            verifiedAt: nowTs,
            updatedAt: nowTs,
            description: `${packageName} Subscription (${validityMonths} months)`,
            paymentProvider: null,
            paymentMethod: 'wallet',
            relatedEntityId: packageId,
            relatedEntityLabel: packageName,
            validityMonths,
        });
        // 3. Activate subscription immediately.
        trx.set(firebase_1.db.collection('subscriptions').doc(txRef), {
            userId: uid,
            packageId,
            packageName,
            pricePaid: amount,
            currency,
            validityMonths,
            startDate: nowTs,
            expiryDate: expiryTs,
            status: 'active',
            paymentReference: txRef,
            createdAt: nowTs,
        });
        // 4. Developer commission accrual on qualifying subscription (admin-configured rate).
        if (commConfigSnap.exists) {
            const commCfg = commConfigSnap.data();
            const rates = (commCfg.rates ?? {});
            const rawRate = rates[packageId];
            if (typeof rawRate === 'number' && rawRate > 0) {
                const commissionAmount = (0, helpers_1.roundMoney)((amount * rawRate) / 100);
                trx.set(firebase_1.db.collection('commissions').doc(txRef), {
                    subscriptionId: txRef,
                    userId: uid,
                    packageId,
                    packageName,
                    currency,
                    subscriptionAmount: amount,
                    commissionRatePercent: rawRate,
                    commissionAmount,
                    status: 'pending',
                    createdAt: nowTs,
                });
            }
        }
        // 5. Direct referral commission credit (if referrer exists).
        (0, referralService_1.creditDirectReferralCommissionInTx)({
            trx,
            txRef,
            subscriberUid: uid,
            paidAmount: amount,
            currency,
            packageId,
            packageName,
            nowTs,
            userSnap,
            referralConfigSnap,
            referralSnap,
            existingCommissionSnap: existingReferralCommSnap,
            referrerWalletSnap,
        });
        return {
            amount,
            packageName,
            validityMonths,
            now,
            expiryDate,
            email: userSnap.data()?.email,
            firstName: userSnap.data()?.firstName ?? 'Investor',
        };
    });
    const amountLabel = `${currency} ${result.amount.toLocaleString('en-US', {
        minimumFractionDigits: 2,
        maximumFractionDigits: 2,
    })}`;
    await Promise.all([
        (0, helpers_1.writeNotification)({
            userId: uid,
            title: 'Subscription Activated',
            body: `Your ${result.packageName} subscription is now active.`,
            category: 'subscription',
            relatedRoute: '/packages',
            relatedId: txRef,
        }),
        (0, helpers_1.writeActivityFeed)({
            userId: uid,
            title: 'Subscription Activated',
            subtitle: result.packageName,
            category: 'subscription',
            amountLabel,
            relatedId: txRef,
        }),
        (0, helpers_1.writeAuditLog)({
            actorId: uid,
            actorRole: 'system',
            action: 'subscription_activated',
            targetCollection: 'subscriptions',
            targetId: txRef,
            metadata: {
                packageId,
                currency,
                amount: result.amount,
                paymentMethod: 'wallet',
            },
        }),
    ]);
    if (result.email) {
        await (0, resend_1.sendResendEmailSafe)({
            to: result.email,
            subject: `XperienceFx ${result.packageName} Activated`,
            html: (0, resend_1.buildTransactionalEmailHtml)({
                heading: 'Subscription Confirmed',
                greeting: `Hello ${result.firstName},`,
                bodyLines: [
                    `Your ${result.packageName} subscription is now active for ${result.validityMonths} months.`,
                ],
                details: [
                    { label: 'Package', value: result.packageName },
                    { label: 'Amount Paid', value: amountLabel },
                    { label: 'Reference', value: txRef },
                ],
            }),
        });
    }
    return {
        reference: txRef,
        paymentUrl: '',
        status: 'successful',
        paymentMethod: 'wallet',
        subscription: {
            id: txRef,
            userId: uid,
            packageId,
            packageName: result.packageName,
            pricePaid: result.amount,
            currency,
            validityMonths: result.validityMonths,
            startDate: result.now.toISOString(),
            expiryDate: result.expiryDate.toISOString(),
            status: 'active',
            paymentReference: txRef,
        },
    };
});
exports.generateVirtualAccount = (0, https_1.onCall)({
    secrets: [flwSecrets_1.flwClientId, flwSecrets_1.flwClientSecret, flwSecrets_1.flwEncryptionKey],
    enforceAppCheck: false,
}, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    await assertPaymentPlatformEnabled('NGN');
    const { clientId, clientSecret } = requireLiveFlwCredentials();
    const vaRef = firebase_1.db.collection('virtual_accounts').doc(uid);
    const existingSnap = await vaRef.get();
    if (existingSnap.exists) {
        const existing = existingSnap.data();
        if (existing.status === 'active' &&
            typeof existing.accountNumber === 'string' &&
            existing.accountNumber.trim()) {
            const existingCreatedAt = existing.createdAt instanceof firebase_1.Timestamp
                ? existing.createdAt.toDate().toISOString()
                : typeof existing.createdAt === 'string'
                    ? existing.createdAt
                    : null;
            return {
                userId: uid,
                accountNumber: existing.accountNumber,
                accountName: String(existing.accountName ?? ''),
                bankName: String(existing.bankName ?? ''),
                bankCode: typeof existing.bankCode === 'string' ? existing.bankCode : null,
                currency: String(existing.currency ?? 'NGN'),
                accountType: String(existing.accountType ?? 'static'),
                status: String(existing.status),
                reference: String(existing.flwReference ?? ''),
                createdAt: existingCreatedAt,
            };
        }
    }
    const bvn = validateBvn(request.data?.bvn);
    const userSnap = await firebase_1.db.collection('users').doc(uid).get();
    const user = userSnap.data();
    const email = typeof user?.email === 'string' ? user.email.trim() : '';
    const firstName = typeof user?.firstName === 'string' ? user.firstName.trim() : '';
    const lastName = typeof user?.lastName === 'string' ? user.lastName.trim() : '';
    if (!email || !firstName || !lastName) {
        throw new https_1.HttpsError('failed-precondition', 'Please complete your profile name and email address before generating a virtual account.');
    }
    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
    const phone = parseNigerianPhone(typeof user?.phoneNumber === 'string' ? user.phoneNumber : undefined);
    const customerId = await createOrGetFlutterwaveCustomer(accessToken, {
        email,
        firstName,
        lastName,
        phone,
    });
    const reference = `XFXVA-${uid.slice(0, 8)}-${Date.now()}`;
    const narration = `XperienceFx ${firstName} ${lastName}`.trim();
    const va = await createFlutterwaveStaticVirtualAccount(accessToken, {
        reference,
        customerId,
        bvn,
        narration,
    });
    const bvnHash = crypto.createHash('sha256').update(bvn).digest('hex');
    const nowTs = firebase_1.Timestamp.now();
    await Promise.all([
        vaRef.set({
            userId: uid,
            flwCustomerId: customerId,
            flwVirtualAccountId: va.flwVirtualAccountId,
            flwReference: va.reference,
            accountNumber: va.accountNumber,
            accountName: va.accountName,
            bankName: va.bankName,
            bankCode: va.bankCode,
            currency: 'NGN',
            accountType: 'static',
            status: va.status,
            bvnVerified: true,
            createdAt: nowTs,
            updatedAt: nowTs,
        }),
        firebase_1.db.collection('user_security').doc(uid).set({
            bvnVerified: true,
            bvnHash,
            bvnVerifiedAt: firebase_1.FieldValue.serverTimestamp(),
        }, { merge: true }),
    ]);
    await Promise.all([
        (0, helpers_1.writeAuditLog)({
            actorId: uid,
            actorRole: 'investor',
            action: 'virtual_account_generated',
            targetCollection: 'virtual_accounts',
            targetId: uid,
            metadata: {
                bankName: va.bankName,
                flwReference: va.reference,
            },
        }),
        (0, helpers_1.writeActivityFeed)({
            userId: uid,
            title: 'NGN Virtual Account Ready',
            subtitle: `${va.bankName} · ${va.accountNumber}`,
            category: 'deposit',
            relatedId: va.reference,
        }),
    ]);
    return {
        userId: uid,
        accountNumber: va.accountNumber,
        accountName: va.accountName,
        bankName: va.bankName,
        bankCode: va.bankCode,
        currency: 'NGN',
        accountType: 'static',
        status: va.status,
        reference: va.reference,
        createdAt: nowTs.toDate().toISOString(),
    };
});
exports.initiateDepositPayment = (0, https_1.onCall)({ secrets: [flwSecrets_1.flwClientId, flwSecrets_1.flwClientSecret, flwSecrets_1.flwEncryptionKey] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const currency = (0, helpers_1.normalizeCurrency)(data.currency);
    const amount = Number(data.amount);
    if (!Number.isFinite(amount) || amount <= 0) {
        throw new https_1.HttpsError('invalid-argument', 'Deposit amount must be greater than zero.');
    }
    if (currency === 'NGN') {
        const normalizedMethod = typeof data.paymentMethod === 'string'
            ? data.paymentMethod.trim().toLowerCase()
            : '';
        if (normalizedMethod !== 'bank_transfer') {
            throw new https_1.HttpsError('failed-precondition', 'For NGN deposits, please use Bank Transfer or your personal Virtual Account.');
        }
        const { clientId, clientSecret } = requireLiveFlwCredentials();
        await assertPaymentPlatformEnabled('NGN');
        const userSnap = await firebase_1.db.collection('users').doc(uid).get();
        const user = userSnap.data();
        const email = typeof user?.email === 'string' ? user.email.trim() : '';
        const firstName = typeof user?.firstName === 'string' ? user.firstName.trim() : '';
        const lastName = typeof user?.lastName === 'string' ? user.lastName.trim() : '';
        if (!email || !firstName || !lastName) {
            throw new https_1.HttpsError('failed-precondition', 'Please complete your profile name and email address before initiating a bank transfer deposit.');
        }
        const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
        const phone = parseNigerianPhone(typeof user?.phoneNumber === 'string' ? user.phoneNumber : undefined);
        const customerId = await createOrGetFlutterwaveCustomer(accessToken, {
            email,
            firstName,
            lastName,
            phone,
        });
        const txRef = (0, helpers_1.generateReference)('XFXDEP');
        const roundedAmount = (0, helpers_1.roundMoney)(amount);
        const narration = `XperienceFx ${firstName} ${lastName}`.trim();
        const dynamicVa = await createFlutterwaveDynamicVirtualAccount(accessToken, {
            reference: txRef,
            customerId,
            amount: roundedAmount,
            narration,
        });
        await firebase_1.db.collection('wallet_transactions').doc(txRef).set({
            userId: uid,
            type: 'deposit',
            status: 'pending',
            amount: roundedAmount,
            currency: 'NGN',
            paymentMethod: 'bank_transfer',
            paymentProvider: 'flutterwave',
            reference: txRef,
            description: 'NGN wallet deposit via bank transfer',
            relatedEntityId: uid,
            relatedEntityLabel: 'NGN Wallet',
            flwVirtualAccountId: dynamicVa.flwVirtualAccountId,
            transferAccountNumber: dynamicVa.accountNumber,
            transferBankName: dynamicVa.bankName,
            transferAccountName: dynamicVa.accountName,
            transferExpiresAt: dynamicVa.expiresAt,
            createdAt: firebase_1.FieldValue.serverTimestamp(),
            updatedAt: firebase_1.FieldValue.serverTimestamp(),
        });
        await Promise.all([
            (0, helpers_1.writeAuditLog)({
                actorId: uid,
                actorRole: 'investor',
                action: 'deposit_initiated',
                targetCollection: 'wallet_transactions',
                targetId: txRef,
                metadata: {
                    currency: 'NGN',
                    amount: roundedAmount,
                    paymentMethod: 'bank_transfer',
                    bankName: dynamicVa.bankName,
                },
            }),
            (0, helpers_1.writeActivityFeed)({
                userId: uid,
                title: 'NGN Bank Transfer Initiated',
                subtitle: `Transfer to ${dynamicVa.bankName} · ${dynamicVa.accountNumber}`,
                category: 'deposit',
                amountLabel: `NGN ${roundedAmount.toLocaleString('en-US', {
                    minimumFractionDigits: 2,
                    maximumFractionDigits: 2,
                })}`,
                relatedId: txRef,
            }),
        ]);
        return {
            reference: txRef,
            paymentUrl: '',
            amount: roundedAmount,
            currency: 'NGN',
            paymentMethod: 'bank_transfer',
            bankTransfer: {
                accountNumber: dynamicVa.accountNumber,
                accountName: dynamicVa.accountName,
                bankName: dynamicVa.bankName,
                amount: roundedAmount,
                currency: 'NGN',
                reference: txRef,
                expiresAt: dynamicVa.expiresAt,
            },
        };
    }
    const { clientId, clientSecret } = requireLiveFlwCredentials();
    await assertPaymentPlatformEnabled(currency);
    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
    const userSnap = await firebase_1.db.collection('users').doc(uid).get();
    const user = userSnap.data();
    if (!user?.email) {
        throw new https_1.HttpsError('failed-precondition', 'User profile is incomplete.');
    }
    const txRef = (0, helpers_1.generateReference)('XFXDEP');
    const redirectUrl = data.redirectUrl?.trim() || 'https://xperiencefxapp.web.app/payment-callback';
    await firebase_1.db.collection('wallet_transactions').doc(txRef).set({
        userId: uid,
        reference: txRef,
        type: 'deposit',
        currency,
        amount: (0, helpers_1.roundMoney)(amount),
        status: 'initiated',
        createdAt: firebase_1.Timestamp.now(),
        description: `${currency} Wallet Deposit`,
        paymentProvider: 'flutterwave',
        paymentMethod: data.paymentMethod ?? 'card',
        relatedEntityId: uid,
        relatedEntityLabel: `${currency} Wallet`,
    });
    const paymentUrl = await createFlutterwaveCheckout({
        accessToken,
        txRef,
        amount: (0, helpers_1.roundMoney)(amount),
        currency,
        paymentMethod: data.paymentMethod ?? 'card',
        redirectUrl,
        customer: {
            email: String(user.email),
            name: `${user.firstName ?? ''} ${user.lastName ?? ''}`.trim() || 'Investor',
            phoneNumber: user.phoneNumber ? String(user.phoneNumber) : undefined,
        },
        title: 'XperienceFx Wallet Deposit',
        description: `Fund ${currency} wallet`,
        meta: {
            userId: uid,
            kind: 'deposit',
        },
    });
    return { paymentUrl, reference: txRef };
});
exports.verifyPaymentStatus = (0, https_1.onCall)({ secrets: [flwSecrets_1.flwClientId, flwSecrets_1.flwClientSecret, secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const reference = data.reference?.trim();
    if (!reference) {
        throw new https_1.HttpsError('invalid-argument', 'Payment reference is required.');
    }
    const { clientId, clientSecret } = requireLiveFlwCredentials();
    const txSnap = await firebase_1.db.collection('wallet_transactions').doc(reference).get();
    if (!txSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Transaction not found.');
    }
    if (txSnap.data().userId !== uid) {
        throw new https_1.HttpsError('permission-denied', 'You do not have access to this transaction.');
    }
    if (txSnap.data().status === 'successful') {
        return { status: 'successful', reference, type: txSnap.data().type };
    }
    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
    const verified = await verifyFlutterwaveByReference(accessToken, reference);
    if (!verified || isPendingFlwChargeStatus(verified.status)) {
        return { status: String(txSnap.data().status ?? 'pending'), reference, type: txSnap.data().type };
    }
    const result = await settleVerifiedTransaction({ txRef: reference, verifiedData: verified });
    return { status: result.status, reference, type: result.type };
});
exports.flutterwaveWebhook = (0, https_1.onRequest)({
    secrets: [
        flwSecrets_1.flwClientId,
        flwSecrets_1.flwClientSecret,
        flwSecrets_1.flwEncryptionKey,
        flwSecrets_1.flwWebhookHash,
        secrets_1.resendApiKey,
        secrets_1.resendFromEmail,
    ],
}, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).send('Method Not Allowed');
        return;
    }
    const configuredHash = (0, secrets_1.getSecretValue)(flwSecrets_1.flwWebhookHash, 'FLW_WEBHOOK_HASH');
    const clientId = (0, secrets_1.getSecretValue)(flwSecrets_1.flwClientId, 'FLW_CLIENT_ID');
    const clientSecret = (0, secrets_1.getSecretValue)(flwSecrets_1.flwClientSecret, 'FLW_CLIENT_SECRET');
    if (!configuredHash || !(0, secrets_1.isLiveFlutterwaveV4Config)(clientId, clientSecret)) {
        res.status(503).json({ error: 'Payment service is not configured yet.' });
        return;
    }
    const signatureHeader = req.header('flutterwave-signature');
    const rawBody = req.rawBody ?? Buffer.from(JSON.stringify(req.body ?? {}));
    if (!verifyFlutterwaveWebhookSignature(rawBody, signatureHeader, configuredHash)) {
        res.status(401).json({ error: 'Invalid webhook signature.' });
        return;
    }
    const payload = req.body;
    const txRef = payload?.data?.reference ?? payload?.data?.tx_ref;
    const chargeId = payload?.data?.id ? String(payload.data.id) : undefined;
    if (!txRef && !chargeId) {
        res.status(200).json({ received: true });
        return;
    }
    try {
        const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
        const verified = await verifyFlutterwaveByReference(accessToken, txRef ?? '', chargeId);
        if (verified && !isPendingFlwChargeStatus(verified.status)) {
            const resolvedTxRef = txRef ||
                String(verified.reference ?? verified.tx_ref ?? '').trim() ||
                undefined;
            const existingTxSnap = resolvedTxRef
                ? await firebase_1.db.collection('wallet_transactions').doc(resolvedTxRef).get()
                : null;
            if (existingTxSnap?.exists && resolvedTxRef) {
                await settleVerifiedTransaction({ txRef: resolvedTxRef, verifiedData: verified });
            }
            else {
                await settleVirtualAccountDeposit({
                    verifiedData: verified,
                    webhookPayload: payload,
                });
            }
        }
        res.status(200).json({ received: true });
    }
    catch (err) {
        console.error('Webhook processing error:', err);
        res.status(500).json({ error: 'Webhook processing failed.' });
    }
});
//# sourceMappingURL=flutterwave.js.map