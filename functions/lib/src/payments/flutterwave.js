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
exports.flutterwaveWebhook = exports.verifyPaymentStatus = exports.initiateDepositPayment = exports.initiateSubscriptionPayment = void 0;
exports.createFlutterwaveCheckout = createFlutterwaveCheckout;
exports.verifyFlutterwaveByReference = verifyFlutterwaveByReference;
exports.resolveBankAccountWithFlutterwave = resolveBankAccountWithFlutterwave;
exports.verifyFlutterwaveWebhookSignature = verifyFlutterwaveWebhookSignature;
exports.settleVerifiedTransaction = settleVerifiedTransaction;
const crypto = __importStar(require("crypto"));
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const flwSecrets_1 = require("../config/flwSecrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
const FLW_BASE_URL = 'https://api.flutterwave.com/v3';
function requireLiveFlwSecret() {
    const key = (0, secrets_1.getSecretValue)(flwSecrets_1.flwSecretKey, 'FLW_SECRET_KEY');
    if (!key || !(0, secrets_1.isLiveFlutterwaveKey)(key)) {
        throw new https_1.HttpsError('failed-precondition', 'Payment service is not configured yet.');
    }
    return key;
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
    const response = await fetch(`${FLW_BASE_URL}/payments`, {
        method: 'POST',
        headers: {
            Authorization: `Bearer ${params.secretKey}`,
            'Content-Type': 'application/json',
        },
        body: JSON.stringify({
            tx_ref: params.txRef,
            amount: params.amount,
            currency: params.currency,
            redirect_url: params.redirectUrl,
            payment_options: params.paymentMethod || 'card,banktransfer,ussd',
            customer: {
                email: params.customer.email,
                name: params.customer.name,
                phonenumber: params.customer.phoneNumber ?? '',
            },
            customizations: {
                title: params.title,
                description: params.description,
            },
            meta: params.meta,
        }),
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || json.status !== 'success' || !json.data?.link) {
        console.error('Flutterwave init error:', response.status, json);
        throw new https_1.HttpsError('internal', 'Unable to initiate payment with provider.');
    }
    return json.data.link;
}
async function verifyFlutterwaveByReference(secretKey, txRef) {
    const url = `${FLW_BASE_URL}/transactions/verify_by_reference?tx_ref=${encodeURIComponent(txRef)}`;
    const response = await fetch(url, {
        method: 'GET',
        headers: {
            Authorization: `Bearer ${secretKey}`,
            'Content-Type': 'application/json',
        },
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || json.status !== 'success' || !json.data) {
        return null;
    }
    return json.data;
}
async function resolveBankAccountWithFlutterwave(params) {
    const secretKey = requireLiveFlwSecret();
    const response = await fetch(`${FLW_BASE_URL}/accounts/resolve`, {
        method: 'POST',
        headers: {
            Authorization: `Bearer ${secretKey}`,
            'Content-Type': 'application/json',
        },
        body: JSON.stringify({
            account_number: params.accountNumber,
            account_bank: params.bankCode,
        }),
    });
    const json = (await response.json().catch(() => ({})));
    if (!response.ok || json.status !== 'success' || !json.data?.account_name) {
        throw new https_1.HttpsError('invalid-argument', json.message || 'Could not verify bank account details.');
    }
    return json.data.account_name;
}
function verifyFlutterwaveWebhookSignature(headerHash, configuredHash) {
    if (!headerHash || !configuredHash)
        return false;
    const a = Buffer.from(headerHash.trim());
    const b = Buffer.from(configuredHash.trim());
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
        const paidCurrency = String(v.currency ?? '').toUpperCase();
        const paidAmount = Number(v.amount ?? 0);
        if (paidStatus !== 'successful' ||
            paidCurrency !== expectedCurrency ||
            paidAmount + 0.001 < expectedAmount) {
            trx.update(txRefDoc, {
                status: paidStatus === 'cancelled' ? 'cancelled' : 'failed',
                flwTransactionId: v.id ?? null,
                flwRef: v.flw_ref ?? null,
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
        trx.update(txRefDoc, {
            status: 'successful',
            flwTransactionId: v.id ?? null,
            flwRef: v.flw_ref ?? null,
            paymentMethod: v.payment_type ?? txData.paymentMethod ?? null,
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
            const commConfigSnap = await trx.get(firebase_1.db.collection('platform_settings').doc('commission_config'));
            if (commConfigSnap.exists) {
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
exports.initiateSubscriptionPayment = (0, https_1.onCall)({ secrets: [flwSecrets_1.flwSecretKey] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const packageId = data.packageId?.trim();
    if (!packageId) {
        throw new https_1.HttpsError('invalid-argument', 'Package ID is required.');
    }
    const currency = (0, helpers_1.normalizeCurrency)(data.currency);
    const secretKey = requireLiveFlwSecret();
    await assertPaymentPlatformEnabled(currency);
    const [pkgSnap, userSnap] = await Promise.all([
        firebase_1.db.collection('packages').doc(packageId).get(),
        firebase_1.db.collection('users').doc(uid).get(),
    ]);
    if (!pkgSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Selected package was not found.');
    }
    const pkg = pkgSnap.data();
    if (pkg.isAvailable !== true) {
        throw new https_1.HttpsError('failed-precondition', 'This package is currently unavailable.');
    }
    const price = currency === 'NGN' ? pkg.subscriptionPriceNgn : pkg.subscriptionPriceUsd;
    const validityMonths = pkg.validityMonths;
    if (typeof price !== 'number' || price <= 0 || typeof validityMonths !== 'number' || validityMonths <= 0) {
        throw new https_1.HttpsError('failed-precondition', 'Price not configured for this package.');
    }
    const user = userSnap.data();
    if (!user?.email) {
        throw new https_1.HttpsError('failed-precondition', 'User profile is incomplete.');
    }
    const txRef = (0, helpers_1.generateReference)('XFXSUB');
    const redirectUrl = data.redirectUrl?.trim() || 'https://xperiencefxapp.web.app/payment-callback';
    await firebase_1.db.collection('wallet_transactions').doc(txRef).set({
        userId: uid,
        reference: txRef,
        type: 'subscriptionPayment',
        currency,
        amount: (0, helpers_1.roundMoney)(price),
        status: 'initiated',
        createdAt: firebase_1.Timestamp.now(),
        description: `${pkg.name} Subscription (${validityMonths} months)`,
        paymentProvider: 'flutterwave',
        paymentMethod: data.paymentMethod ?? 'card',
        relatedEntityId: packageId,
        relatedEntityLabel: pkg.name,
        validityMonths,
    });
    const paymentUrl = await createFlutterwaveCheckout({
        secretKey,
        txRef,
        amount: (0, helpers_1.roundMoney)(price),
        currency,
        paymentMethod: data.paymentMethod ?? 'card',
        redirectUrl,
        customer: {
            email: String(user.email),
            name: `${user.firstName ?? ''} ${user.lastName ?? ''}`.trim() || 'Investor',
            phoneNumber: user.phoneNumber ? String(user.phoneNumber) : undefined,
        },
        title: `XperienceFx · ${pkg.name}`,
        description: `${validityMonths}-month subscription`,
        meta: {
            userId: uid,
            kind: 'subscription',
            packageId,
            validityMonths,
        },
    });
    return { paymentUrl, reference: txRef };
});
exports.initiateDepositPayment = (0, https_1.onCall)({ secrets: [flwSecrets_1.flwSecretKey] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const currency = (0, helpers_1.normalizeCurrency)(data.currency);
    const amount = Number(data.amount);
    if (!Number.isFinite(amount) || amount <= 0) {
        throw new https_1.HttpsError('invalid-argument', 'Deposit amount must be greater than zero.');
    }
    const secretKey = requireLiveFlwSecret();
    await assertPaymentPlatformEnabled(currency);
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
        secretKey,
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
exports.verifyPaymentStatus = (0, https_1.onCall)({ secrets: [flwSecrets_1.flwSecretKey, secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const reference = data.reference?.trim();
    if (!reference) {
        throw new https_1.HttpsError('invalid-argument', 'Payment reference is required.');
    }
    const secretKey = requireLiveFlwSecret();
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
    const verified = await verifyFlutterwaveByReference(secretKey, reference);
    if (!verified) {
        return { status: String(txSnap.data().status ?? 'pending'), reference, type: txSnap.data().type };
    }
    const result = await settleVerifiedTransaction({ txRef: reference, verifiedData: verified });
    return { status: result.status, reference, type: result.type };
});
exports.flutterwaveWebhook = (0, https_1.onRequest)({ secrets: [flwSecrets_1.flwSecretKey, flwSecrets_1.flwWebhookHash, secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).send('Method Not Allowed');
        return;
    }
    const configuredHash = (0, secrets_1.getSecretValue)(flwSecrets_1.flwWebhookHash, 'FLW_WEBHOOK_HASH');
    const secretKey = (0, secrets_1.getSecretValue)(flwSecrets_1.flwSecretKey, 'FLW_SECRET_KEY');
    if (!configuredHash || !secretKey || !(0, secrets_1.isLiveFlutterwaveKey)(secretKey)) {
        res.status(503).json({ error: 'Payment service is not configured yet.' });
        return;
    }
    const headerHash = req.header('verif-hash');
    if (!verifyFlutterwaveWebhookSignature(headerHash, configuredHash)) {
        res.status(401).json({ error: 'Invalid webhook signature.' });
        return;
    }
    const payload = req.body;
    const txRef = payload?.data?.tx_ref;
    if (!txRef) {
        res.status(200).json({ received: true });
        return;
    }
    try {
        const verified = await verifyFlutterwaveByReference(secretKey, txRef);
        if (verified) {
            await settleVerifiedTransaction({ txRef, verifiedData: verified });
        }
        res.status(200).json({ received: true });
    }
    catch (err) {
        console.error('Webhook processing error:', err);
        res.status(500).json({ error: 'Webhook processing failed.' });
    }
});
//# sourceMappingURL=flutterwave.js.map