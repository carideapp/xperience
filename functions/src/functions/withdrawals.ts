import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import { resendApiKey, resendFromEmail } from '../config/secrets';
import { flwClientId, flwClientSecret } from '../config/flwSecrets';
import {
  CurrencyCode,
  evaluateSaturdayWindow,
  generateReference,
  normalizeCurrency,
  requireAuth,
  roundMoney,
  verifyHashedSecret,
  writeActivityFeed,
  writeAuditLog,
  writeNotification,
} from '../utils/helpers';
import { buildTransactionalEmailHtml, sendResendEmailSafe } from '../notifications/resend';
import {
  applyWalletReservation,
  isReferralWithdrawalAllowed,
  normalizeReferralBucket,
} from '../referrals/referralLogic';

type WithdrawalRequestType = 'profit' | 'capital' | 'direct_referral' | 'profit_share';

function parseWithdrawalType(raw: unknown): WithdrawalRequestType | null {
  if (
    raw === 'profit' ||
    raw === 'capital' ||
    raw === 'direct_referral' ||
    raw === 'profit_share'
  ) {
    return raw;
  }
  return null;
}

function withdrawalTypeLabel(type: WithdrawalRequestType): string {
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

function withdrawalTxType(type: WithdrawalRequestType): string {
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

export const getWithdrawalWindowStatus = onCall(async (request) => {
  requireAuth(request);
  const settingsSnap = await db.collection('platform_settings').doc('global').get();
  return evaluateSaturdayWindow(new Date(), settingsSnap.exists ? settingsSnap.data() : null);
});

export const requestWithdrawal = onCall(
  { secrets: [resendApiKey, resendFromEmail] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as {
      type?: string;
      currency?: string;
      amount?: number;
      bankAccountId?: string;
      investmentId?: string;
      transactionPin?: string;
    };

    const withdrawalType = parseWithdrawalType(data.type);
    if (!withdrawalType) {
      throw new HttpsError(
        'invalid-argument',
        'Withdrawal type must be profit, capital, direct_referral, or profit_share.'
      );
    }

    const amount = roundMoney(Number(data.amount));
    if (!Number.isFinite(amount) || amount <= 0) {
      throw new HttpsError('invalid-argument', 'Withdrawal amount must be greater than zero.');
    }

    const bankAccountId = data.bankAccountId?.trim();
    if (!bankAccountId) {
      throw new HttpsError('invalid-argument', 'Please select a bank account.');
    }

    const pin = data.transactionPin?.trim();
    if (!pin) {
      throw new HttpsError('invalid-argument', 'Transaction PIN is required.');
    }

    const securitySnap = await db.collection('user_security').doc(uid).get();
    const pinHash = securitySnap.data()?.transactionPinHash as string | undefined;
    if (!pinHash) {
      throw new HttpsError(
        'failed-precondition',
        'Please set up your Transaction PIN before requesting a withdrawal.'
      );
    }
    if (!verifyHashedSecret(pin, pinHash)) {
      throw new HttpsError('permission-denied', 'Invalid Transaction PIN.');
    }

    const settingsSnap = await db.collection('platform_settings').doc('global').get();
    const settings = settingsSnap.exists ? settingsSnap.data()! : null;

    const now = new Date();
    const nowTs = Timestamp.fromDate(now);

    if (withdrawalType === 'profit') {
      const windowStatus = evaluateSaturdayWindow(now, settings);
      if (!windowStatus.isConfigured) {
        throw new HttpsError('failed-precondition', 'Withdrawal window is not configured yet.');
      }
      if (!windowStatus.isOpen) {
        throw new HttpsError(
          'failed-precondition',
          'Profit withdrawals are only permitted during the configured Saturday window.'
        );
      }
    } else if (withdrawalType === 'direct_referral' || withdrawalType === 'profit_share') {
      const windowStatus = evaluateSaturdayWindow(now, settings);
      const allowedCheck = isReferralWithdrawalAllowed(withdrawalType, {
        configured: windowStatus.isConfigured,
        isOpen: windowStatus.isOpen,
        message: windowStatus.isConfigured
          ? 'Profit share withdrawals are only permitted during the configured Saturday window.'
          : 'Withdrawal window is not configured yet.',
      });
      if (!allowedCheck.allowed) {
        throw new HttpsError(
          'failed-precondition',
          allowedCheck.reason ?? 'Withdrawal is not currently permitted.'
        );
      }
    }

    const bankSnap = await db.collection('bank_accounts').doc(bankAccountId).get();
    if (!bankSnap.exists || bankSnap.data()!.userId !== uid) {
      throw new HttpsError('not-found', 'Selected bank account was not found.');
    }
    const bank = bankSnap.data()!;
    const bankCurrency = normalizeCurrency(bank.currency);

    let currency: CurrencyCode = bankCurrency;
    if (data.currency) {
      currency = normalizeCurrency(data.currency);
      if (currency !== bankCurrency) {
        throw new HttpsError(
          'invalid-argument',
          'Selected bank account currency does not match withdrawal currency.'
        );
      }
    }

    const minWithdrawal =
      currency === 'NGN' ? settings?.minWithdrawalNgn : settings?.minWithdrawalUsd;
    if (typeof minWithdrawal === 'number' && amount < minWithdrawal) {
      throw new HttpsError(
        'invalid-argument',
        `Minimum withdrawal is ${currency} ${minWithdrawal}.`
      );
    }

    const reference = generateReference('XFXWDL');
    const withdrawalRef = db.collection('withdrawals').doc();
    const txRef = db.collection('wallet_transactions').doc(reference);
    const walletRef = db.collection('wallets').doc(uid);
    const referralWalletRef = db.collection('referral_wallets').doc(uid);
    const referralTxRef = db.collection('referral_wallet_transactions').doc(reference);

    const last4 = String(bank.accountNumber ?? '').slice(-4);
    const destinationSummary = `${bank.bankName} · •••• ${last4}`;
    const typeLabel = withdrawalTypeLabel(withdrawalType);

    await db.runTransaction(async (trx) => {
      if (withdrawalType === 'direct_referral' || withdrawalType === 'profit_share') {
        const refWalletSnap = await trx.get(referralWalletRef);
        if (!refWalletSnap.exists) {
          throw new HttpsError('failed-precondition', 'Referral wallet not initialized.');
        }
        const refWallet = refWalletSnap.data()!;
        const bucketKey =
          withdrawalType === 'direct_referral' ? 'directReferral' : 'profitShare';
        const currentBucket = normalizeReferralBucket(refWallet[bucketKey]);
        const reservation = applyWalletReservation(currentBucket, currency, amount);
        if (!reservation.ok) {
          throw new HttpsError('failed-precondition', reservation.reason);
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
      } else {
        const walletSnap = await trx.get(walletRef);
        if (!walletSnap.exists) {
          throw new HttpsError('failed-precondition', 'Wallet not initialized.');
        }
        const wallet = walletSnap.data()!;
        const pendingField = currency === 'NGN' ? 'pendingWithdrawalsNgn' : 'pendingWithdrawalsUsd';

        if (withdrawalType === 'profit') {
          const eligibleField = currency === 'NGN' ? 'eligibleProfitNgn' : 'eligibleProfitUsd';
          const eligibleProfit = Number(wallet[eligibleField] ?? 0);
          if (eligibleProfit + 0.0001 < amount) {
            throw new HttpsError('failed-precondition', `Insufficient eligible ${currency} profit.`);
          }
          trx.update(walletRef, {
            [eligibleField]: FieldValue.increment(-amount),
            [pendingField]: FieldValue.increment(amount),
            updatedAt: nowTs,
          });
        } else {
          const investmentId = data.investmentId?.trim();
          if (!investmentId) {
            throw new HttpsError('invalid-argument', 'Investment ID is required for capital withdrawal.');
          }
          const invRef = db.collection('investments').doc(investmentId);
          const invSnap = await trx.get(invRef);
          if (!invSnap.exists || invSnap.data()!.userId !== uid) {
            throw new HttpsError('not-found', 'Investment not found.');
          }
          const inv = invSnap.data()!;
          const invCurrency = normalizeCurrency(inv.currency);
          if (invCurrency !== currency) {
            throw new HttpsError(
              'invalid-argument',
              'Bank account currency must match investment currency.'
            );
          }
          const maturityDate = (inv.maturityDate as FirebaseFirestore.Timestamp).toDate();
          if (now.getTime() < maturityDate.getTime()) {
            throw new HttpsError(
              'failed-precondition',
              'Capital withdrawal is only permitted after investment maturity.'
            );
          }
          const remainingCapital = Number(inv.eligibleCapitalRemaining ?? 0);
          if (remainingCapital + 0.0001 < amount) {
            throw new HttpsError(
              'failed-precondition',
              'Requested amount exceeds eligible remaining capital.'
            );
          }

          const newRemaining = roundMoney(remainingCapital - amount);
          trx.update(invRef, {
            eligibleCapitalRemaining: newRemaining,
            status: newRemaining <= 0 ? 'withdrawalRequested' : 'partiallyWithdrawn',
            updatedAt: nowTs,
          });

          const allocatedField = currency === 'NGN' ? 'allocatedCapitalNgn' : 'allocatedCapitalUsd';
          trx.update(walletRef, {
            [allocatedField]: FieldValue.increment(-amount),
            [pendingField]: FieldValue.increment(amount),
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
      writeNotification({
        userId: uid,
        title: 'Withdrawal Requested',
        body: `Your ${typeLabel.toLowerCase()} withdrawal of ${amountLabel} has been submitted.`,
        category: 'financial',
        relatedRoute: '/withdrawals',
        relatedId: withdrawalRef.id,
      }),
      writeActivityFeed({
        userId: uid,
        title: 'Withdrawal Requested',
        subtitle: destinationSummary,
        category: 'withdrawal',
        amountLabel,
        relatedId: withdrawalRef.id,
      }),
      writeAuditLog({
        actorId: uid,
        actorRole: 'investor',
        action: 'withdrawal_requested',
        targetCollection: 'withdrawals',
        targetId: withdrawalRef.id,
        metadata: { reference, withdrawalType, currency, amount },
      }),
    ]);

    const userSnap = await db.collection('users').doc(uid).get();
    const email = userSnap.data()?.email as string | undefined;
    const firstName = (userSnap.data()?.firstName as string | undefined) ?? 'Investor';
    if (email) {
      await sendResendEmailSafe({
        to: email,
        subject: 'XperienceFx Withdrawal Request Received',
        html: buildTransactionalEmailHtml({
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
  }
);

export const manageBankAccount = onCall(
  { secrets: [flwClientId, flwClientSecret] },
  async (request) => {
    const uid = requireAuth(request);
    const data = (request.data ?? {}) as {
      action?: 'list_banks' | 'verify' | 'add' | 'set_default' | 'remove';
      bankCode?: string;
      bankName?: string;
      accountNumber?: string;
      accountName?: string;
      currency?: string;
      setAsDefault?: boolean;
      bankAccountId?: string;
      transactionPin?: string;
    };

    const action = data.action;
    if (!action) {
      throw new HttpsError('invalid-argument', 'Action is required.');
    }

    if (action === 'list_banks') {
      const currency = normalizeCurrency(data.currency ?? 'NGN');
      if (currency !== 'NGN') {
        return { banks: [] };
      }
      const { listFlutterwaveBanks } = await import('../payments/flutterwave');
      const banks = await listFlutterwaveBanks('NG');
      return { banks };
    }

    if (action === 'verify') {
      const bankCode = data.bankCode?.trim();
      const accountNumber = data.accountNumber?.trim();
      if (!bankCode || !accountNumber) {
        throw new HttpsError('invalid-argument', 'Bank code and account number are required.');
      }
      const { resolveBankAccountWithFlutterwave } = await import('../payments/flutterwave');
      const accountName = await resolveBankAccountWithFlutterwave({ bankCode, accountNumber });
      return { accountName };
    }

    if (action === 'add') {
      const bankCode = data.bankCode?.trim();
      const bankName = data.bankName?.trim();
      const accountNumber = data.accountNumber?.trim();
      const accountName = data.accountName?.trim();
      const currency = normalizeCurrency(data.currency);
      const setAsDefault = data.setAsDefault === true;

      if (!bankCode || !bankName || !accountNumber || !accountName) {
        throw new HttpsError('invalid-argument', 'All bank account details are required.');
      }

      const existingSnap = await db
        .collection('bank_accounts')
        .where('userId', '==', uid)
        .get();

      const batch = db.batch();
      const shouldBeDefault = setAsDefault || existingSnap.empty;
      if (shouldBeDefault) {
        for (const doc of existingSnap.docs) {
          if (doc.data().isDefault === true) {
            batch.update(doc.ref, { isDefault: false });
          }
        }
      }

      const newRef = db.collection('bank_accounts').doc();
      batch.set(newRef, {
        userId: uid,
        bankCode,
        bankName,
        accountNumber,
        accountName,
        currency,
        isDefault: shouldBeDefault,
        isVerified: true,
        createdAt: Timestamp.now(),
      });
      await batch.commit();

      return { id: newRef.id, isDefault: shouldBeDefault };
    }

    if (action === 'set_default') {
      const bankAccountId = data.bankAccountId?.trim();
      if (!bankAccountId) {
        throw new HttpsError('invalid-argument', 'Bank account ID is required.');
      }
      const targetSnap = await db.collection('bank_accounts').doc(bankAccountId).get();
      if (!targetSnap.exists || targetSnap.data()!.userId !== uid) {
        throw new HttpsError('not-found', 'Bank account not found.');
      }
      const allSnap = await db.collection('bank_accounts').where('userId', '==', uid).get();
      const batch = db.batch();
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
        throw new HttpsError('invalid-argument', 'Bank account ID and Transaction PIN are required.');
      }
      const securitySnap = await db.collection('user_security').doc(uid).get();
      const pinHash = securitySnap.data()?.transactionPinHash as string | undefined;
      if (!pinHash || !verifyHashedSecret(pin, pinHash)) {
        throw new HttpsError('permission-denied', 'Invalid Transaction PIN.');
      }
      const targetSnap = await db.collection('bank_accounts').doc(bankAccountId).get();
      if (!targetSnap.exists || targetSnap.data()!.userId !== uid) {
        throw new HttpsError('not-found', 'Bank account not found.');
      }
      await targetSnap.ref.delete();
      return { removed: true };
    }

    throw new HttpsError('invalid-argument', 'Unsupported bank account action.');
  }
);
