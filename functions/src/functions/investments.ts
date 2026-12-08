import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import { resendApiKey, resendFromEmail } from '../config/secrets';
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

export interface ValidateInvestmentInput {
  now: Date;
  currency: CurrencyCode;
  amount: number;
  durationMonths: number;
  availableBalance: number;
  packageData: {
    name: string;
    isAvailable: boolean;
    availableDurationsMonths?: number[];
    minInvestmentNgn?: number | null;
    maxInvestmentNgn?: number | null;
    minInvestmentUsd?: number | null;
    maxInvestmentUsd?: number | null;
  };
  subscriptionData: {
    packageId: string;
    status: string;
    expiryDate: Date;
  };
}

export function validateInvestmentRules(input: ValidateInvestmentInput): { maturityDate: Date } {
  if (!Number.isFinite(input.amount) || input.amount <= 0) {
    throw new HttpsError('invalid-argument', 'Investment amount must be greater than zero.');
  }
  if (!Number.isInteger(input.durationMonths) || input.durationMonths <= 0) {
    throw new HttpsError('invalid-argument', 'Investment duration must be a positive number of months.');
  }
  if (!input.packageData.isAvailable) {
    throw new HttpsError('failed-precondition', 'This investment package is currently unavailable.');
  }
  if (
    Array.isArray(input.packageData.availableDurationsMonths) &&
    input.packageData.availableDurationsMonths.length > 0 &&
    !input.packageData.availableDurationsMonths.includes(input.durationMonths)
  ) {
    throw new HttpsError('invalid-argument', 'Selected duration is not available for this package.');
  }

  const minAmt =
    input.currency === 'NGN'
      ? input.packageData.minInvestmentNgn
      : input.packageData.minInvestmentUsd;
  const maxAmt =
    input.currency === 'NGN'
      ? input.packageData.maxInvestmentNgn
      : input.packageData.maxInvestmentUsd;

  if (typeof minAmt === 'number' && input.amount < minAmt) {
    throw new HttpsError(
      'invalid-argument',
      `Minimum investment for this package is ${input.currency} ${minAmt}.`
    );
  }
  if (typeof maxAmt === 'number' && input.amount > maxAmt) {
    throw new HttpsError(
      'invalid-argument',
      `Maximum investment for this package is ${input.currency} ${maxAmt}.`
    );
  }

  const subActive =
    (input.subscriptionData.status === 'active' ||
      input.subscriptionData.status === 'expiringSoon') &&
    input.subscriptionData.expiryDate.getTime() > input.now.getTime();

  if (!subActive) {
    throw new HttpsError(
      'failed-precondition',
      'An active subscription is required to create an investment.'
    );
  }

  const maturityDate = addMonthsExact(input.now, input.durationMonths);
  if (maturityDate.getTime() > input.subscriptionData.expiryDate.getTime()) {
    throw new HttpsError(
      'failed-precondition',
      'Investment maturity date cannot exceed your active subscription expiry date.'
    );
  }

  if (input.availableBalance + 0.0001 < input.amount) {
    throw new HttpsError(
      'failed-precondition',
      `Insufficient ${input.currency} wallet balance.`
    );
  }

  return { maturityDate };
}

export const createInvestment = onCall(
  { secrets: [resendApiKey, resendFromEmail] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as {
      packageId?: string;
      currency?: string;
      amount?: number;
      durationMonths?: number;
    };

    const packageId = data.packageId?.trim();
    if (!packageId) {
      throw new HttpsError('invalid-argument', 'Package ID is required.');
    }
    const currency = normalizeCurrency(data.currency);
    const amount = roundMoney(Number(data.amount));
    const durationMonths = Number(data.durationMonths);

    const now = new Date();
    const nowTs = Timestamp.fromDate(now);
    const reference = generateReference('XFXINV');
    const investmentRef = db.collection('investments').doc();
    const txRef = db.collection('wallet_transactions').doc(reference);
    const walletRef = db.collection('wallets').doc(uid);
    const pkgRef = db.collection('packages').doc(packageId);

    const subsSnap = await db
      .collection('subscriptions')
      .where('userId', '==', uid)
      .where('packageId', '==', packageId)
      .where('status', 'in', ['active', 'expiringSoon'])
      .orderBy('expiryDate', 'desc')
      .limit(1)
      .get();

    if (subsSnap.empty) {
      throw new HttpsError(
        'failed-precondition',
        'An active subscription for this package is required.'
      );
    }

    const subDoc = subsSnap.docs[0];
    const referralRef = db.collection('referrals').doc(uid);

    const result = await db.runTransaction(async (trx) => {
      const [pkgSnap, walletSnap, freshSubSnap, referralSnap] = await Promise.all([
        trx.get(pkgRef),
        trx.get(walletRef),
        trx.get(subDoc.ref),
        trx.get(referralRef),
      ]);

      if (!pkgSnap.exists) {
        throw new HttpsError('not-found', 'Package not found.');
      }
      if (!walletSnap.exists) {
        throw new HttpsError('failed-precondition', 'Wallet not initialized.');
      }
      if (!freshSubSnap.exists) {
        throw new HttpsError('failed-precondition', 'Active subscription not found.');
      }

      const pkg = pkgSnap.data()!;
      const wallet = walletSnap.data()!;
      const sub = freshSubSnap.data()!;

      const availableField = currency === 'NGN' ? 'availableNgn' : 'availableUsd';
      const allocatedField = currency === 'NGN' ? 'allocatedCapitalNgn' : 'allocatedCapitalUsd';
      const equityField = currency === 'NGN' ? 'currentEquityNgn' : 'currentEquityUsd';

      const availableBalance = Number(wallet[availableField] ?? 0);
      const expiryDate = (sub.expiryDate as FirebaseFirestore.Timestamp).toDate();

      const { maturityDate } = validateInvestmentRules({
        now,
        currency,
        amount,
        durationMonths,
        availableBalance,
        packageData: {
          name: String(pkg.name ?? packageId),
          isAvailable: pkg.isAvailable === true,
          availableDurationsMonths: Array.isArray(pkg.availableDurationsMonths)
            ? pkg.availableDurationsMonths.map(Number)
            : [],
          minInvestmentNgn: pkg.minInvestmentNgn ?? null,
          maxInvestmentNgn: pkg.maxInvestmentNgn ?? null,
          minInvestmentUsd: pkg.minInvestmentUsd ?? null,
          maxInvestmentUsd: pkg.maxInvestmentUsd ?? null,
        },
        subscriptionData: {
          packageId: String(sub.packageId),
          status: String(sub.status),
          expiryDate,
        },
      });

      const maturityTs = Timestamp.fromDate(maturityDate);
      const packageName = String(pkg.name ?? packageId);

      trx.update(walletRef, {
        [availableField]: FieldValue.increment(-amount),
        [allocatedField]: FieldValue.increment(amount),
        [equityField]: FieldValue.increment(amount),
        updatedAt: nowTs,
      });

      trx.set(investmentRef, {
        reference,
        userId: uid,
        packageId,
        packageName,
        currency,
        initialCapital: amount,
        currentEquity: amount,
        reportedProfitLoss: 0,
        eligibleCapitalRemaining: amount,
        durationMonths,
        startDate: nowTs,
        maturityDate: maturityTs,
        status: 'active',
        subscriptionId: freshSubSnap.id,
        createdAt: nowTs,
      });

      trx.set(txRef, {
        userId: uid,
        reference,
        type: 'investmentAllocation',
        currency,
        amount,
        status: 'successful',
        createdAt: nowTs,
        description: `Allocated to ${packageName} (${durationMonths} months)`,
        paymentProvider: null,
        paymentMethod: 'wallet',
        relatedEntityId: investmentRef.id,
        relatedEntityLabel: packageName,
      });

      if (referralSnap.exists) {
        trx.update(referralRef, {
          investmentStatus: 'active',
          updatedAt: nowTs,
        });
      }

      return {
        id: investmentRef.id,
        reference,
        packageName,
        maturityDate,
      };
    });

    const amountLabel = `${currency} ${amount.toLocaleString('en-US', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    })}`;

    await Promise.all([
      writeNotification({
        userId: uid,
        title: 'Investment Activated',
        body: `Your ${result.packageName} investment (${amountLabel}) is now active.`,
        category: 'investment',
        relatedRoute: `/investments/${result.id}`,
        relatedId: result.id,
      }),
      writeActivityFeed({
        userId: uid,
        title: 'Investment Created',
        subtitle: `${result.packageName} · ${durationMonths} months`,
        category: 'investment',
        amountLabel,
        relatedId: result.id,
      }),
      writeAuditLog({
        actorId: uid,
        actorRole: 'investor',
        action: 'investment_created',
        targetCollection: 'investments',
        targetId: result.id,
        metadata: { reference: result.reference, packageId, currency, amount, durationMonths },
      }),
    ]);

    const userSnap = await db.collection('users').doc(uid).get();
    const email = userSnap.data()?.email as string | undefined;
    const firstName = (userSnap.data()?.firstName as string | undefined) ?? 'Investor';
    if (email) {
      await sendResendEmailSafe({
        to: email,
        subject: 'XperienceFx Investment Activation Confirmation',
        html: buildTransactionalEmailHtml({
          heading: 'Investment Activated',
          greeting: `Hello ${firstName},`,
          bodyLines: ['Your capital allocation has been confirmed and is now active.'],
          details: [
            { label: 'Package', value: result.packageName },
            { label: 'Capital', value: amountLabel },
            { label: 'Duration', value: `${durationMonths} months` },
            { label: 'Maturity Date', value: result.maturityDate.toISOString().slice(0, 10) },
            { label: 'Reference', value: result.reference },
          ],
        }),
      });
    }

    return {
      id: result.id,
      reference: result.reference,
      maturityDate: result.maturityDate.toISOString(),
    };
  }
);
