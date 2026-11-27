import * as crypto from 'crypto';
import { onCall, onRequest, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import {
  getSecretValue,
  isLiveFlutterwaveV4Config,
  resendApiKey,
  resendFromEmail,
} from '../config/secrets';
import {
  flwClientId,
  flwClientSecret,
  flwEncryptionKey,
  flwWebhookHash,
} from '../config/flwSecrets';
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

const FLW_TOKEN_URL =
  'https://idp.flutterwave.com/realms/flutterwave/protocol/openid-connect/token';
const FLW_BASE_URL = 'https://f4bexperience.flutterwave.com';

let cachedToken: { token: string; expiresAtMs: number; clientId: string } | null = null;

function requireLiveFlwCredentials(): { clientId: string; clientSecret: string } {
  const clientId = getSecretValue(flwClientId, 'FLW_CLIENT_ID');
  const clientSecret = getSecretValue(flwClientSecret, 'FLW_CLIENT_SECRET');
  if (!isLiveFlutterwaveV4Config(clientId, clientSecret)) {
    throw new HttpsError('failed-precondition', 'Payment service is not configured yet.');
  }
  return { clientId: clientId!, clientSecret: clientSecret! };
}

export async function getFlutterwaveAccessToken(
  clientId: string,
  clientSecret: string
): Promise<string> {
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

  const json = (await response.json().catch(() => ({}))) as {
    access_token?: string;
    expires_in?: number;
  };
  if (!response.ok || !json.access_token) {
    console.error('Flutterwave OAuth token error:', response.status);
    throw new HttpsError('internal', 'Unable to authenticate with payment provider.');
  }

  const expiresInSec = typeof json.expires_in === 'number' ? json.expires_in : 600;
  cachedToken = {
    token: json.access_token,
    expiresAtMs: now + expiresInSec * 1000,
    clientId,
  };
  return json.access_token;
}

function buildFlwHeaders(accessToken: string, idempotencyKey?: string): Record<string, string> {
  const headers: Record<string, string> = {
    Authorization: `Bearer ${accessToken}`,
    'Content-Type': 'application/json',
    'X-Trace-Id': crypto.randomUUID(),
  };
  if (idempotencyKey) {
    headers['X-Idempotency-Key'] = idempotencyKey;
  }
  return headers;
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
  status?: string;
  message?: string;
  data?: {
    id?: string | number;
    link?: string;
    checkout_url?: string;
    next_action?: {
      type?: string;
      redirect_url?: { url?: string };
    };
  };
}

export interface FlwVerifyData {
  id?: string | number;
  tx_ref?: string;
  reference?: string;
  flw_ref?: string;
  amount?: number;
  currency?: string;
  status?: string;
  payment_type?: string;
  payment_method?: { type?: string };
}

interface FlwVerifySingleResponse {
  status?: string;
  message?: string;
  data?: FlwVerifyData;
}

interface FlwVerifyListResponse {
  status?: string;
  message?: string;
  data?: FlwVerifyData[];
}

export async function createFlutterwaveCheckout(params: {
  accessToken: string;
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

  const json = (await response.json().catch(() => ({}))) as FlwInitResponse;
  const link =
    json.data?.link ??
    json.data?.checkout_url ??
    json.data?.next_action?.redirect_url?.url;

  if (!response.ok || !link) {
    console.error('Flutterwave v4 checkout init error:', response.status, json.message ?? '');
    throw new HttpsError('internal', 'Unable to initiate payment with provider.');
  }
  return link;
}

export async function verifyFlutterwaveByReference(
  accessToken: string,
  txRef: string,
  chargeId?: string
): Promise<FlwVerifyData | null> {
  if (chargeId) {
    const byIdUrl = `${FLW_BASE_URL}/charges/${encodeURIComponent(chargeId)}`;
    const byIdResp = await fetch(byIdUrl, {
      method: 'GET',
      headers: buildFlwHeaders(accessToken),
    });
    const byIdJson = (await byIdResp.json().catch(() => ({}))) as FlwVerifySingleResponse;
    if (byIdResp.ok && byIdJson.data) {
      return byIdJson.data;
    }
  }

  const listUrl = `${FLW_BASE_URL}/charges?reference=${encodeURIComponent(txRef)}&size=10`;
  const response = await fetch(listUrl, {
    method: 'GET',
    headers: buildFlwHeaders(accessToken),
  });
  const json = (await response.json().catch(() => ({}))) as FlwVerifyListResponse;
  if (!response.ok || !Array.isArray(json.data)) {
    return null;
  }
  const match = json.data.find(
    (item) => item.reference === txRef || item.tx_ref === txRef
  );
  return match ?? null;
}

export async function resolveBankAccountWithFlutterwave(params: {
  bankCode: string;
  accountNumber: string;
}): Promise<string> {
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
  const json = (await response.json().catch(() => ({}))) as {
    status?: string;
    message?: string;
    data?: { account_name?: string };
  };
  if (!response.ok || !json.data?.account_name) {
    throw new HttpsError(
      'invalid-argument',
      json.message || 'Could not verify bank account details.'
    );
  }
  return json.data.account_name;
}

export function verifyFlutterwaveWebhookSignature(
  rawBody: Buffer | string,
  signatureHeader: string | undefined,
  configuredHash: string | null
): boolean {
  if (!signatureHeader || !configuredHash) return false;
  const expected = crypto
    .createHmac('sha256', configuredHash.trim())
    .update(rawBody)
    .digest('base64');
  const a = Buffer.from(signatureHeader.trim());
  const b = Buffer.from(expected);
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

export async function settleVerifiedTransaction(params: {
  txRef: string;
  verifiedData: FlwVerifyData;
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
    const isPaid = paidStatus === 'succeeded' || paidStatus === 'successful';
    const paidCurrency = String(v.currency ?? '').toUpperCase();
    const paidAmount = Number(v.amount ?? 0);

    if (
      !isPaid ||
      paidCurrency !== expectedCurrency ||
      paidAmount + 0.001 < expectedAmount
    ) {
      trx.update(txRefDoc, {
        status: paidStatus === 'cancelled' || paidStatus === 'voided' ? 'cancelled' : 'failed',
        flwTransactionId: v.id ?? null,
        flwRef: v.flw_ref ?? v.reference ?? null,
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
      flwRef: v.flw_ref ?? v.reference ?? null,
      paymentMethod: v.payment_method?.type ?? v.payment_type ?? txData.paymentMethod ?? null,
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
  { secrets: [flwClientId, flwClientSecret, flwEncryptionKey] },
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

    const { clientId, clientSecret } = requireLiveFlwCredentials();
    await assertPaymentPlatformEnabled(currency);
    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);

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
      accessToken,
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
  { secrets: [flwClientId, flwClientSecret, flwEncryptionKey] },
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

    const { clientId, clientSecret } = requireLiveFlwCredentials();
    await assertPaymentPlatformEnabled(currency);
    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);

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
      accessToken,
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
  { secrets: [flwClientId, flwClientSecret, resendApiKey, resendFromEmail] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as { reference?: string };
    const reference = data.reference?.trim();
    if (!reference) {
      throw new HttpsError('invalid-argument', 'Payment reference is required.');
    }

    const { clientId, clientSecret } = requireLiveFlwCredentials();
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

    const accessToken = await getFlutterwaveAccessToken(clientId, clientSecret);
    const verified = await verifyFlutterwaveByReference(accessToken, reference);
    if (!verified) {
      return { status: String(txSnap.data()!.status ?? 'pending'), reference, type: txSnap.data()!.type };
    }

    const result = await settleVerifiedTransaction({ txRef: reference, verifiedData: verified });
    return { status: result.status, reference, type: result.type };
  }
);

export const flutterwaveWebhook = onRequest(
  {
    secrets: [
      flwClientId,
      flwClientSecret,
      flwEncryptionKey,
      flwWebhookHash,
      resendApiKey,
      resendFromEmail,
    ],
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).send('Method Not Allowed');
      return;
    }

    const configuredHash = getSecretValue(flwWebhookHash, 'FLW_WEBHOOK_HASH');
    const clientId = getSecretValue(flwClientId, 'FLW_CLIENT_ID');
    const clientSecret = getSecretValue(flwClientSecret, 'FLW_CLIENT_SECRET');

    if (!configuredHash || !isLiveFlutterwaveV4Config(clientId, clientSecret)) {
      res.status(503).json({ error: 'Payment service is not configured yet.' });
      return;
    }

    const signatureHeader = req.header('flutterwave-signature');
    const rawBody = req.rawBody ?? Buffer.from(JSON.stringify(req.body ?? {}));
    if (!verifyFlutterwaveWebhookSignature(rawBody, signatureHeader, configuredHash)) {
      res.status(401).json({ error: 'Invalid webhook signature.' });
      return;
    }

    const payload = req.body as {
      type?: string;
      event?: string;
      data?: { id?: string | number; reference?: string; tx_ref?: string };
    };
    const txRef = payload?.data?.reference ?? payload?.data?.tx_ref;
    if (!txRef) {
      res.status(200).json({ received: true });
      return;
    }

    try {
      const accessToken = await getFlutterwaveAccessToken(clientId!, clientSecret!);
      const chargeId = payload?.data?.id ? String(payload.data.id) : undefined;
      const verified = await verifyFlutterwaveByReference(accessToken, txRef, chargeId);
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
