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
exports.manageBankAccount = exports.requestWithdrawal = exports.getWithdrawalWindowStatus = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const secrets_1 = require("../config/secrets");
const flwSecrets_1 = require("../config/flwSecrets");
const helpers_1 = require("../utils/helpers");
const resend_1 = require("../notifications/resend");
const referralLogic_1 = require("../referrals/referralLogic");
function parseWithdrawalType(raw) {
    if (raw === 'profit' ||
        raw === 'capital' ||
        raw === 'direct_referral' ||
        raw === 'profit_share') {
        return raw;
    }
    return null;
}
function withdrawalTypeLabel(type) {
    switch (type) {
        case 'profit':
            return 'Profit';
        case 'capital':
            return 'Capital';
        case 'direct_referral':
            return 'Direct Referral';
        case 'profit_share':
            return 'Profit Share';
    }
}
function withdrawalTxType(type) {
    switch (type) {
        case 'profit':
            return 'profitWithdrawal';
        case 'capital':
            return 'capitalWithdrawal';
        case 'direct_referral':
            return 'directReferralWithdrawal';
        case 'profit_share':
            return 'profitShareWithdrawal';
    }
}
exports.getWithdrawalWindowStatus = (0, https_1.onCall)(async (request) => {
    (0, helpers_1.requireAuth)(request);
    const settingsSnap = await firebase_1.db.collection('platform_settings').doc('global').get();
    return (0, helpers_1.evaluateSaturdayWindow)(new Date(), settingsSnap.exists ? settingsSnap.data() : null);
});
exports.requestWithdrawal = (0, https_1.onCall)({ secrets: [secrets_1.resendApiKey, secrets_1.resendFromEmail] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const withdrawalType = parseWithdrawalType(data.type);
    if (!withdrawalType) {
        throw new https_1.HttpsError('invalid-argument', 'Withdrawal type must be profit, capital, direct_referral, or profit_share.');
    }
    const amount = (0, helpers_1.roundMoney)(Number(data.amount));
    if (!Number.isFinite(amount) || amount <= 0) {
        throw new https_1.HttpsError('invalid-argument', 'Withdrawal amount must be greater than zero.');
    }
    const bankAccountId = data.bankAccountId?.trim();
    if (!bankAccountId) {
        throw new https_1.HttpsError('invalid-argument', 'Please select a bank account.');
    }
    const pin = data.transactionPin?.trim();
    if (!pin) {
        throw new https_1.HttpsError('invalid-argument', 'Transaction PIN is required.');
    }
    const securitySnap = await firebase_1.db.collection('user_security').doc(uid).get();
    const pinHash = securitySnap.data()?.transactionPinHash;
    if (!pinHash) {
        throw new https_1.HttpsError('failed-precondition', 'Please set up your Transaction PIN before requesting a withdrawal.');
    }
    if (!(0, helpers_1.verifyHashedSecret)(pin, pinHash)) {
        throw new https_1.HttpsError('permission-denied', 'Invalid Transaction PIN.');
    }
    const settingsSnap = await firebase_1.db.collection('platform_settings').doc('global').get();
    const settings = settingsSnap.exists ? settingsSnap.data() : null;
    const now = new Date();
    const nowTs = firebase_1.Timestamp.fromDate(now);
    if (withdrawalType === 'profit') {
        const windowStatus = (0, helpers_1.evaluateSaturdayWindow)(now, settings);
        if (!windowStatus.isConfigured) {
            throw new https_1.HttpsError('failed-precondition', 'Withdrawal window is not configured yet.');
        }
        if (!windowStatus.isOpen) {
            throw new https_1.HttpsError('failed-precondition', 'Profit withdrawals are only permitted during the configured Saturday window.');
        }
    }
    else if (withdrawalType === 'direct_referral' || withdrawalType === 'profit_share') {
        const windowStatus = (0, helpers_1.evaluateSaturdayWindow)(now, settings);
        const allowedCheck = (0, referralLogic_1.isReferralWithdrawalAllowed)(withdrawalType, {
            configured: windowStatus.isConfigured,
            isOpen: windowStatus.isOpen,
            message: windowStatus.isConfigured
                ? 'Profit share withdrawals are only permitted during the configured Saturday window.'
                : 'Withdrawal window is not configured yet.',
        });
        if (!allowedCheck.allowed) {
            throw new https_1.HttpsError('failed-precondition', allowedCheck.reason ?? 'Withdrawal is not currently permitted.');
        }
    }
    const bankSnap = await firebase_1.db.collection('bank_accounts').doc(bankAccountId).get();
    if (!bankSnap.exists || bankSnap.data().userId !== uid) {
        throw new https_1.HttpsError('not-found', 'Selected bank account was not found.');
    }
    const bank = bankSnap.data();
    const bankCurrency = (0, helpers_1.normalizeCurrency)(bank.currency);
    let currency = bankCurrency;
    if (data.currency) {
        currency = (0, helpers_1.normalizeCurrency)(data.currency);
        if (currency !== bankCurrency) {
            throw new https_1.HttpsError('invalid-argument', 'Selected bank account currency does not match withdrawal currency.');
        }
    }
    const minWithdrawal = currency === 'NGN' ? settings?.minWithdrawalNgn : settings?.minWithdrawalUsd;
    if (typeof minWithdrawal === 'number' && amount < minWithdrawal) {
        throw new https_1.HttpsError('invalid-argument', `Minimum withdrawal is ${currency} ${minWithdrawal}.`);
    }
    const reference = (0, helpers_1.generateReference)('XFXWDL');
    const withdrawalRef = firebase_1.db.collection('withdrawals').doc();
    const txRef = firebase_1.db.collection('wallet_transactions').doc(reference);
    const walletRef = firebase_1.db.collection('wallets').doc(uid);
    const referralWalletRef = firebase_1.db.collection('referral_wallets').doc(uid);
    const referralTxRef = firebase_1.db.collection('referral_wallet_transactions').doc(reference);
    const last4 = String(bank.accountNumber ?? '').slice(-4);
    const destinationSummary = `${bank.bankName} · •••• ${last4}`;
    const typeLabel = withdrawalTypeLabel(withdrawalType);
    await firebase_1.db.runTransaction(async (trx) => {
        if (withdrawalType === 'direct_referral' || withdrawalType === 'profit_share') {
            const refWalletSnap = await trx.get(referralWalletRef);
            if (!refWalletSnap.exists) {
                throw new https_1.HttpsError('failed-precondition', 'Referral wallet not initialized.');
            }
            const refWallet = refWalletSnap.data();
            const bucketKey = withdrawalType === 'direct_referral' ? 'directReferral' : 'profitShare';
            const currentBucket = (0, referralLogic_1.normalizeReferralBucket)(refWallet[bucketKey]);
            const reservation = (0, referralLogic_1.applyWalletReservation)(currentBucket, currency, amount);
            if (!reservation.ok) {
                throw new https_1.HttpsError('failed-precondition', reservation.reason);
            }
            trx.update(referralWalletRef, {
                [bucketKey]: reservation.bucket,
                updatedAt: nowTs,
            });
            trx.set(referralTxRef, {
                userId: uid,
                walletType: withdrawalType,
                kind: 'withdrawal_reserved',
                currency,
                amount: -amount,
                status: 'pending',
                reference,
                withdrawalId: withdrawalRef.id,
                description: `${typeLabel} withdrawal to ${destinationSummary}`,
                createdAt: nowTs,
            });
        }
        else {
            const walletSnap = await trx.get(walletRef);
            if (!walletSnap.exists) {
                throw new https_1.HttpsError('failed-precondition', 'Wallet not initialized.');
            }
            const wallet = walletSnap.data();
            const pendingField = currency === 'NGN' ? 'pendingWithdrawalsNgn' : 'pendingWithdrawalsUsd';
            if (withdrawalType === 'profit') {
                const eligibleField = currency === 'NGN' ? 'eligibleProfitNgn' : 'eligibleProfitUsd';
                const eligibleProfit = Number(wallet[eligibleField] ?? 0);
                if (eligibleProfit + 0.0001 < amount) {
                    throw new https_1.HttpsError('failed-precondition', `Insufficient eligible ${currency} profit.`);
                }
                trx.update(walletRef, {
                    [eligibleField]: firebase_1.FieldValue.increment(-amount),
                    [pendingField]: firebase_1.FieldValue.increment(amount),
                    updatedAt: nowTs,
                });
            }
            else {
                const investmentId = data.investmentId?.trim();
                if (!investmentId) {
                    throw new https_1.HttpsError('invalid-argument', 'Investment ID is required for capital withdrawal.');
                }
                const invRef = firebase_1.db.collection('investments').doc(investmentId);
                const invSnap = await trx.get(invRef);
                if (!invSnap.exists || invSnap.data().userId !== uid) {
                    throw new https_1.HttpsError('not-found', 'Investment not found.');
                }
                const inv = invSnap.data();
                const invCurrency = (0, helpers_1.normalizeCurrency)(inv.currency);
                if (invCurrency !== currency) {
                    throw new https_1.HttpsError('invalid-argument', 'Bank account currency must match investment currency.');
                }
                const maturityDate = inv.maturityDate.toDate();
                if (now.getTime() < maturityDate.getTime()) {
                    throw new https_1.HttpsError('failed-precondition', 'Capital withdrawal is only permitted after investment maturity.');
                }
                const remainingCapital = Number(inv.eligibleCapitalRemaining ?? 0);
                if (remainingCapital + 0.0001 < amount) {
                    throw new https_1.HttpsError('failed-precondition', 'Requested amount exceeds eligible remaining capital.');
                }
                const newRemaining = (0, helpers_1.roundMoney)(remainingCapital - amount);
                trx.update(invRef, {
                    eligibleCapitalRemaining: newRemaining,
                    status: newRemaining <= 0 ? 'withdrawalRequested' : 'partiallyWithdrawn',
                    updatedAt: nowTs,
                });
                const allocatedField = currency === 'NGN' ? 'allocatedCapitalNgn' : 'allocatedCapitalUsd';
                trx.update(walletRef, {
                    [allocatedField]: firebase_1.FieldValue.increment(-amount),
                    [pendingField]: firebase_1.FieldValue.increment(amount),
                    updatedAt: nowTs,
                });
            }
        }
        trx.set(withdrawalRef, {
            reference,
            userId: uid,
            type: withdrawalType,
            currency,
            amount,
            status: 'requested',
            destinationSummary,
            bankAccountId,
            requestedAt: nowTs,
            investmentId: withdrawalType === 'capital' ? data.investmentId ?? null : null,
            rejectionReason: null,
            paidAt: null,
            statusTimeline: [
                {
                    status: 'requested',
                    timestamp: nowTs,
                    note: 'Withdrawal request submitted',
                },
            ],
        });
        trx.set(txRef, {
            userId: uid,
            reference,
            type: withdrawalTxType(withdrawalType),
            currency,
            amount,
            status: 'pending',
            createdAt: nowTs,
            description: `${typeLabel} withdrawal to ${destinationSummary}`,
            paymentProvider: null,
            paymentMethod: 'bank_transfer',
            relatedEntityId: withdrawalRef.id,
            relatedEntityLabel: destinationSummary,
        });
    });
    const amountLabel = `${currency} ${amount.toLocaleString('en-US', {
        minimumFractionDigits: 2,
        maximumFractionDigits: 2,
    })}`;
    await Promise.all([
        (0, helpers_1.writeNotification)({
            userId: uid,
            title: 'Withdrawal Requested',
            body: `Your ${typeLabel.toLowerCase()} withdrawal of ${amountLabel} has been submitted.`,
            category: 'financial',
            relatedRoute: '/withdrawals',
            relatedId: withdrawalRef.id,
        }),
        (0, helpers_1.writeActivityFeed)({
            userId: uid,
            title: 'Withdrawal Requested',
            subtitle: destinationSummary,
            category: 'withdrawal',
            amountLabel,
            relatedId: withdrawalRef.id,
        }),
        (0, helpers_1.writeAuditLog)({
            actorId: uid,
            actorRole: 'investor',
            action: 'withdrawal_requested',
            targetCollection: 'withdrawals',
            targetId: withdrawalRef.id,
            metadata: { reference, withdrawalType, currency, amount },
        }),
    ]);
    const userSnap = await firebase_1.db.collection('users').doc(uid).get();
    const email = userSnap.data()?.email;
    const firstName = userSnap.data()?.firstName ?? 'Investor';
    if (email) {
        await (0, resend_1.sendResendEmailSafe)({
            to: email,
            subject: 'XperienceFx Withdrawal Request Received',
            html: (0, resend_1.buildTransactionalEmailHtml)({
                heading: 'Withdrawal Request Submitted',
                greeting: `Hello ${firstName},`,
                bodyLines: ['Your withdrawal request has been received and is pending review.'],
                details: [
                    { label: 'Type', value: `${typeLabel} Withdrawal` },
                    { label: 'Amount', value: amountLabel },
                    { label: 'Destination', value: destinationSummary },
                    { label: 'Reference', value: reference },
                ],
            }),
        });
    }
    return {
        id: withdrawalRef.id,
        reference,
        status: 'requested',
    };
});
exports.manageBankAccount = (0, https_1.onCall)({ secrets: [flwSecrets_1.flwClientId, flwSecrets_1.flwClientSecret] }, async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const action = data.action;
    if (!action) {
        throw new https_1.HttpsError('invalid-argument', 'Action is required.');
    }
    if (action === 'list_banks') {
        const currency = (0, helpers_1.normalizeCurrency)(data.currency ?? 'NGN');
        if (currency !== 'NGN') {
            return { banks: [] };
        }
        const { listFlutterwaveBanks } = await Promise.resolve().then(() => __importStar(require('../payments/flutterwave')));
        const banks = await listFlutterwaveBanks('NG');
        return { banks };
    }
    if (action === 'verify') {
        const bankCode = data.bankCode?.trim();
        const accountNumber = data.accountNumber?.trim();
        if (!bankCode || !accountNumber) {
            throw new https_1.HttpsError('invalid-argument', 'Bank code and account number are required.');
        }
        const { resolveBankAccountWithFlutterwave } = await Promise.resolve().then(() => __importStar(require('../payments/flutterwave')));
        const accountName = await resolveBankAccountWithFlutterwave({ bankCode, accountNumber });
        return { accountName };
    }
    if (action === 'add') {
        const bankCode = data.bankCode?.trim();
        const bankName = data.bankName?.trim();
        const accountNumber = data.accountNumber?.trim();
        const accountName = data.accountName?.trim();
        const currency = (0, helpers_1.normalizeCurrency)(data.currency);
        const setAsDefault = data.setAsDefault === true;
        if (!bankCode || !bankName || !accountNumber || !accountName) {
            throw new https_1.HttpsError('invalid-argument', 'All bank account details are required.');
        }
        const existingSnap = await firebase_1.db
            .collection('bank_accounts')
            .where('userId', '==', uid)
            .get();
        const batch = firebase_1.db.batch();
        const shouldBeDefault = setAsDefault || existingSnap.empty;
        if (shouldBeDefault) {
            for (const doc of existingSnap.docs) {
                if (doc.data().isDefault === true) {
                    batch.update(doc.ref, { isDefault: false });
                }
            }
        }
        const newRef = firebase_1.db.collection('bank_accounts').doc();
        batch.set(newRef, {
            userId: uid,
            bankCode,
            bankName,
            accountNumber,
            accountName,
            currency,
            isDefault: shouldBeDefault,
            isVerified: true,
            createdAt: firebase_1.Timestamp.now(),
        });
        await batch.commit();
        return { id: newRef.id, isDefault: shouldBeDefault };
    }
    if (action === 'set_default') {
        const bankAccountId = data.bankAccountId?.trim();
        if (!bankAccountId) {
            throw new https_1.HttpsError('invalid-argument', 'Bank account ID is required.');
        }
        const targetSnap = await firebase_1.db.collection('bank_accounts').doc(bankAccountId).get();
        if (!targetSnap.exists || targetSnap.data().userId !== uid) {
            throw new https_1.HttpsError('not-found', 'Bank account not found.');
        }
        const allSnap = await firebase_1.db.collection('bank_accounts').where('userId', '==', uid).get();
        const batch = firebase_1.db.batch();
        for (const doc of allSnap.docs) {
            batch.update(doc.ref, { isDefault: doc.id === bankAccountId });
        }
        await batch.commit();
        return { updated: true };
    }
    if (action === 'remove') {
        const bankAccountId = data.bankAccountId?.trim();
        const pin = data.transactionPin?.trim();
        if (!bankAccountId || !pin) {
            throw new https_1.HttpsError('invalid-argument', 'Bank account ID and Transaction PIN are required.');
        }
        const securitySnap = await firebase_1.db.collection('user_security').doc(uid).get();
        const pinHash = securitySnap.data()?.transactionPinHash;
        if (!pinHash || !(0, helpers_1.verifyHashedSecret)(pin, pinHash)) {
            throw new https_1.HttpsError('permission-denied', 'Invalid Transaction PIN.');
        }
        const targetSnap = await firebase_1.db.collection('bank_accounts').doc(bankAccountId).get();
        if (!targetSnap.exists || targetSnap.data().userId !== uid) {
            throw new https_1.HttpsError('not-found', 'Bank account not found.');
        }
        await targetSnap.ref.delete();
        return { removed: true };
    }
    throw new https_1.HttpsError('invalid-argument', 'Unsupported bank account action.');
});
//# sourceMappingURL=withdrawals.js.map