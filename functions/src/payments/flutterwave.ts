import * as crypto from 'crypto';
import { onCall, onRequest, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import {
  getSecretValue,
  isLiveFlutterwaveKey,
  resendApiKey,
  resendFromEmail,
} from '../config/secrets';
import { flwSecretKey, flwWebhookHash } from '../config/flwSecrets';
import {
  addMonthsExact,
  CurrencyCode,
  generateReference,
  normalizeCurrency,
  requireAuth,
  roundMoney,
  writeActivityFeed,
  writeAuditLog,
  writeNotification,
} from '../utils/helpers';
import { buildTransactionalEmailHtml, sendResendEmailSafe } from '../notifications/resend';

const FLW_BASE_URL = 'https://api.flutterwave.com/v3';

function requireLiveFlwSecret(): string {
  const key = getSecretValue(flwSecretKey, 'FLW_SECRET_KEY');
  if (!key || !isLiveFlutterwaveKey(key)) {
    throw new HttpsError('failed-precondition', 'Payment service is not configured yet.');
  }
  return key;
}

async function assertPaymentPlatformEnabled(currency: CurrencyCode): Promise<void> {
  const settingsSnap = await db.collection('platform_settings').doc('global').get();
  if (!settingsSnap.exists) {
    throw new HttpsError('failed-precondition', 'Payment service is not configured yet.');
  }
  const settings = settingsSnap.data()!;
  if (settings.paymentProviderConfigured !== true) {
    throw new HttpsError('failed-precondition', 'Payment service is not configured yet.');
  }
  if (currency === 'NGN' && settings.ngnEnabled !== true) {
    throw new HttpsError('failed-precondition', 'NGN payments are currently unavailable.');
  }
  if (currency === 'USD' && settings.usdEnabled !== true) {
    throw new HttpsError('failed-precondition', 'USD payments are currently unavailable.');
  }
}

interface FlwInitResponse {
  status: string;
  message?: string;
  data?: { link?: string };
}

interface FlwVerifyResponse {
  status: string;
  message?: string;
  data?: {
    id?: number;
    tx_ref?: string;
    flw_ref?: string;
    amount?: number;
    currency?: string;
    status?: string;
    payment_type?: string;
  };
}

export async function createFlutterwaveCheckout(params: {
  secretKey: string;
  txRef: string;
  amount: number;
  currency: CurrencyCode;
  paymentMethod: string;
  redirectUrl: string;
  customer: { email: string; name: string; phoneNumber?: string };
  title: string;
  description: string;
  meta: Record<string, unknown>;
}): Promise<string> {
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

  const json = (await response.json().catch(() => ({}))) as FlwInitResponse;
  if (!response.ok || json.status !== 'success' || !json.data?.link) {
    console.error('Flutterwave init error:', response.status, json);
    throw new HttpsError('internal', 'Unable to initiate payment with provider.');
  }
  return json.data.link;
}

export async function verifyFlutterwaveByReference(
  secretKey: string,
  txRef: string
): Promise<FlwVerifyResponse['data'] | null> {
  const url = `${FLW_BASE_URL}/transactions/verify_by_reference?tx_ref=${encodeURIComponent(txRef)}`;
  const response = await fetch(url, {
    method: 'GET',
    headers: {
      Authorization: `Bearer ${secretKey}`,
      'Content-Type': 'application/json',
    },
  });
  const json = (await response.json().catch(() => ({}))) as FlwVerifyResponse;
  if (!response.ok || json.status !== 'success' || !json.data) {
    return null;
  }
  return json.data;
}

export async function resolveBankAccountWithFlutterwave(params: {
  bankCode: string;
  accountNumber: string;
}): Promise<string> {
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
  const json = (await response.json().catch(() => ({}))) as {
    status?: string;
    message?: string;
    data?: { account_name?: string };
  };
  if (!response.ok || json.status !== 'success' || !json.data?.account_name) {
    throw new HttpsError(
      'invalid-argument',
      json.message || 'Could not verify bank account details.'
    );
  }
  return json.data.account_name;
}

export function verifyFlutterwaveWebhookSignature(
  headerHash: string | undefined,
  configuredHash: string | null
): boolean {
  if (!headerHash || !configuredHash) return false;
  const a = Buffer.from(headerHash.trim());
  const b = Buffer.from(configuredHash.trim());
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

export async function settleVerifiedTransaction(params: {
  txRef: string;
  verifiedData: NonNullable<FlwVerifyResponse['data']>;
}): Promise<{
  alreadyProcessed: boolean;
  status: 'successful' | 'failed';
  type: string;
  userId: string;
}> {
  const txRef = params.txRef;
  const v = params.verifiedData;
  const txRefDoc = db.collection('wallet_transactions').doc(txRef);

  const outcome = await db.runTransaction(async (trx) => {
    const txSnap = await trx.get(txRefDoc);
    if (!txSnap.exists) {
      throw new HttpsError('not-found', 'Transaction reference not found.');
    }

    const txData = txSnap.data()!;
    const userId = String(txData.userId);
    const txType = String(txData.type);
    const expectedCurrency = String(txData.currency).toUpperCase();
    const expectedAmount = Number(txData.amount);

    if (txData.status === 'successful') {
      return {
        alreadyProcessed: true,
        status: 'successful' as const,
        type: txType,
        userId,
        currency: expectedCurrency,
        amount: expectedAmount,
        packageId: txData.relatedEntityId as string | undefined,
        packageName: txData.relatedEntityLabel as string | undefined,
        validityMonths: Number(txData.validityMonths ?? 0),
      };
    }

    const paidStatus = String(v.status ?? '').toLowerCase();
    const paidCurrency = String(v.currency ?? '').toUpperCase();
    const paidAmount = Number(v.amount ?? 0);

    if (
      paidStatus !== 'successful' ||
      paidCurrency !== expectedCurrency ||
      paidAmount + 0.001 < expectedAmount
    ) {
      trx.update(txRefDoc, {
        status: paidStatus === 'cancelled' ? 'cancelled' : 'failed',
        flwTransactionId: v.id ?? null,
        flwRef: v.flw_ref ?? null,
        updatedAt: Timestamp.now(),
      });
      return {
        alreadyProcessed: false,
        status: 'failed' as const,
        type: txType,
        userId,
        currency: expectedCurrency,
        amount: expectedAmount,
        packageId: txData.relatedEntityId as string | undefined,
        packageName: txData.relatedEntityLabel as string | undefined,
        validityMonths: Number(txData.validityMonths ?? 0),
      };
    }

    const now = new Date();
    const nowTs = Timestamp.fromDate(now);

    trx.update(txRefDoc, {
      status: 'successful',
      flwTransactionId: v.id ?? null,
      flwRef: v.flw_ref ?? null,
      paymentMethod: v.payment_type ?? txData.paymentMethod ?? null,
      verifiedAt: nowTs,
      updatedAt: nowTs,
    });

    if (txType === 'deposit') {
      const walletRef = db.collection('wallets').doc(userId);
      const balanceField = expectedCurrency === 'NGN' ? 'availableNgn' : 'availableUsd';
      trx.set(
        walletRef,
        {
          userId,
          [balanceField]: FieldValue.increment(roundMoney(expectedAmount)),
          updatedAt: nowTs,
        },
        { merge: true }
      );
    } else if (txType === 'subscriptionPayment') {
      const packageId = String(txData.relatedEntityId ?? '');
      const packageName = String(txData.relatedEntityLabel ?? packageId);
      const validityMonths = Number(txData.validityMonths ?? 12);
      const expiryDate = addMonthsExact(now, validityMonths);

      const subRef = db.collection('subscriptions').doc(txRef);
      trx.set(subRef, {
        userId,
        packageId,
        packageName,
        pricePaid: roundMoney(expectedAmount),
        currency: expectedCurrency,
        validityMonths,
        startDate: nowTs,
        expiryDate: Timestamp.fromDate(expiryDate),
        status: 'active',
        paymentReference: txRef,
        createdAt: nowTs,
      });

      // Developer commission accrual only on verified qualifying subscriptions,
      // using admin-configured rate if present (never hardcoded).
      const commConfigSnap = await trx.get(
        db.collection('platform_settings').doc('commission_config')
      );
      if (commConfigSnap.exists) {
        const commCfg = commConfigSnap.data()!;
        const rates = (commCfg.rates ?? {}) as Record<string, unknown>;
        const rawRate = rates[packageId];
        if (typeof rawRate === 'number' && rawRate > 0) {
          const commissionAmount = roundMoney((expectedAmount * rawRate) / 100);
          trx.set(db.collection('commissions').doc(txRef), {
            subscriptionId: txRef,
            userId,
            packageId,
            packageName,
            currency: expectedCurrency,
            subscriptionAmount: roundMoney(expectedAmount),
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
      status: 'successful' as const,
      type: txType,
      userId,
      currency: expectedCurrency,
      amount: expectedAmount,
      packageId: txData.relatedEntityId as string | undefined,
      packageName: txData.relatedEntityLabel as string | undefined,
      validityMonths: Number(txData.validityMonths ?? 0),
    };
  });

  if (!outcome.alreadyProcessed && outcome.status === 'successful') {
    const userSnap = await db.collection('users').doc(outcome.userId).get();
    const email = userSnap.data()?.email as string | undefined;
    const firstName = (userSnap.data()?.firstName as string | undefined) ?? 'Investor';
    const amountLabel = `${outcome.currency} ${outcome.amount.toLocaleString('en-US', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    })}`;

    if (outcome.type === 'deposit') {
      await Promise.all([
        writeNotification({
          userId: outcome.userId,
          title: 'Deposit Confirmed',
          body: `Your wallet has been credited with ${amountLabel}.`,
          category: 'financial',
          relatedRoute: '/wallet',
          relatedId: txRef,
        }),
        writeActivityFeed({
          userId: outcome.userId,
          title: 'Wallet Deposit',
          subtitle: 'Deposit verified via Flutterwave',
          category: 'deposit',
          amountLabel: `+${amountLabel}`,
          relatedId: txRef,
        }),
        writeAuditLog({
          actorId: outcome.userId,
          actorRole: 'system',
          action: 'deposit_verified',
          targetCollection: 'wallet_transactions',
          targetId: txRef,
          metadata: { currency: outcome.currency, amount: outcome.amount },
        }),
      ]);

      if (email) {
        await sendResendEmailSafe({
          to: email,
          subject: 'XperienceFx Deposit Confirmation',
          html: buildTransactionalEmailHtml({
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
    } else if (outcome.type === 'subscriptionPayment') {
      await Promise.all([
        writeNotification({
          userId: outcome.userId,
          title: 'Subscription Activated',
          body: `Your ${outcome.packageName ?? 'package'} subscription is now active.`,
          category: 'subscription',
          relatedRoute: '/packages',
          relatedId: txRef,
        }),
        writeActivityFeed({
          userId: outcome.userId,
          title: 'Subscription Activated',
          subtitle: outcome.packageName ?? 'Package subscription',
          category: 'subscription',
          amountLabel,
          relatedId: txRef,
        }),
        writeAuditLog({
          actorId: outcome.userId,
          actorRole: 'system',
          action: 'subscription_activated',
          targetCollection: 'subscriptions',
          targetId: txRef,
          metadata: { packageId: outcome.packageId, currency: outcome.currency, amount: outcome.amount },
        }),
      ]);

      if (email) {
        await sendResendEmailSafe({
          to: email,
          subject: `XperienceFx ${outcome.packageName ?? 'Subscription'} Activated`,
          html: buildTransactionalEmailHtml({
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

export const initiateSubscriptionPayment = onCall(
  { secrets: [flwSecretKey] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as {
      packageId?: string;
      currency?: string;
      paymentMethod?: string;
      redirectUrl?: string;
    };

    const packageId = data.packageId?.trim();
    if (!packageId) {
      throw new HttpsError('invalid-argument', 'Package ID is required.');
    }
    const currency = normalizeCurrency(data.currency);

    const secretKey = requireLiveFlwSecret();
    await assertPaymentPlatformEnabled(currency);

    const [pkgSnap, userSnap] = await Promise.all([
      db.collection('packages').doc(packageId).get(),
      db.collection('users').doc(uid).get(),
    ]);

    if (!pkgSnap.exists) {
      throw new HttpsError('not-found', 'Selected package was not found.');
    }
    const pkg = pkgSnap.data()!;
    if (pkg.isAvailable !== true) {
      throw new HttpsError('failed-precondition', 'This package is currently unavailable.');
    }

    const price =
      currency === 'NGN' ? pkg.subscriptionPriceNgn : pkg.subscriptionPriceUsd;
    const validityMonths = pkg.validityMonths;
    if (typeof price !== 'number' || price <= 0 || typeof validityMonths !== 'number' || validityMonths <= 0) {
      throw new HttpsError('failed-precondition', 'Price not configured for this package.');
    }

    const user = userSnap.data();
    if (!user?.email) {
      throw new HttpsError('failed-precondition', 'User profile is incomplete.');
    }

    const txRef = generateReference('XFXSUB');
    const redirectUrl = data.redirectUrl?.trim() || 'https://xperiencefxapp.web.app/payment-callback';

    await db.collection('wallet_transactions').doc(txRef).set({
      userId: uid,
      reference: txRef,
      type: 'subscriptionPayment',
      currency,
      amount: roundMoney(price),
      status: 'initiated',
      createdAt: Timestamp.now(),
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
      amount: roundMoney(price),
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
  }
);

export const initiateDepositPayment = onCall(
  { secrets: [flwSecretKey] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as {
      currency?: string;
      amount?: number;
      paymentMethod?: string;
      redirectUrl?: string;
    };

    const currency = normalizeCurrency(data.currency);
    const amount = Number(data.amount);
    if (!Number.isFinite(amount) || amount <= 0) {
      throw new HttpsError('invalid-argument', 'Deposit amount must be greater than zero.');
    }

    const secretKey = requireLiveFlwSecret();
    await assertPaymentPlatformEnabled(currency);

    const userSnap = await db.collection('users').doc(uid).get();
    const user = userSnap.data();
    if (!user?.email) {
      throw new HttpsError('failed-precondition', 'User profile is incomplete.');
    }

    const txRef = generateReference('XFXDEP');
    const redirectUrl = data.redirectUrl?.trim() || 'https://xperiencefxapp.web.app/payment-callback';

    await db.collection('wallet_transactions').doc(txRef).set({
      userId: uid,
      reference: txRef,
      type: 'deposit',
      currency,
      amount: roundMoney(amount),
      status: 'initiated',
      createdAt: Timestamp.now(),
      description: `${currency} Wallet Deposit`,
      paymentProvider: 'flutterwave',
      paymentMethod: data.paymentMethod ?? 'card',
      relatedEntityId: uid,
      relatedEntityLabel: `${currency} Wallet`,
    });

    const paymentUrl = await createFlutterwaveCheckout({
      secretKey,
      txRef,
      amount: roundMoney(amount),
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
  }
);

export const verifyPaymentStatus = onCall(
  { secrets: [flwSecretKey, resendApiKey, resendFromEmail] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as { reference?: string };
    const reference = data.reference?.trim();
    if (!reference) {
      throw new HttpsError('invalid-argument', 'Payment reference is required.');
    }

    const secretKey = requireLiveFlwSecret();
    const txSnap = await db.collection('wallet_transactions').doc(reference).get();
    if (!txSnap.exists) {
      throw new HttpsError('not-found', 'Transaction not found.');
    }
    if (txSnap.data()!.userId !== uid) {
      throw new HttpsError('permission-denied', 'You do not have access to this transaction.');
    }

    if (txSnap.data()!.status === 'successful') {
      return { status: 'successful', reference, type: txSnap.data()!.type };
    }

    const verified = await verifyFlutterwaveByReference(secretKey, reference);
    if (!verified) {
      return { status: String(txSnap.data()!.status ?? 'pending'), reference, type: txSnap.data()!.type };
    }

    const result = await settleVerifiedTransaction({ txRef: reference, verifiedData: verified });
    return { status: result.status, reference, type: result.type };
  }
);

export const flutterwaveWebhook = onRequest(
  { secrets: [flwSecretKey, flwWebhookHash, resendApiKey, resendFromEmail] },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).send('Method Not Allowed');
      return;
    }

    const configuredHash = getSecretValue(flwWebhookHash, 'FLW_WEBHOOK_HASH');
    const secretKey = getSecretValue(flwSecretKey, 'FLW_SECRET_KEY');

    if (!configuredHash || !secretKey || !isLiveFlutterwaveKey(secretKey)) {
      res.status(503).json({ error: 'Payment service is not configured yet.' });
      return;
    }

    const headerHash = req.header('verif-hash');
    if (!verifyFlutterwaveWebhookSignature(headerHash, configuredHash)) {
      res.status(401).json({ error: 'Invalid webhook signature.' });
      return;
    }

    const payload = req.body as {
      event?: string;
      data?: { tx_ref?: string; id?: number };
    };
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
    } catch (err) {
      console.error('Webhook processing error:', err);
      res.status(500).json({ error: 'Webhook processing failed.' });
    }
  }
);
