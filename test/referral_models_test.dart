import 'package:flutter_test/flutter_test.dart';
import 'package:xperiencefx/domain/models/models.dart';
import 'package:xperiencefx/ui/features/wallet_payments/wallet_formatters.dart';
import 'package:xperiencefx/ui/features/withdrawals/withdrawal_formatters.dart';

void main() {
  group('ReferralDashboardData parsing & currency separation', () {
    test('parses complete backend getReferralDashboard payload accurately', () {
      final data = ReferralDashboardData.fromMap({
        'referralCode': 'XFX9A2B3C4',
        'referralLink': 'https://app.xperiencefx.com/r/XFX9A2B3C4',
        'config': {
          'configured': true,
          'enabled': true,
          'directCommissionPercent': 10,
          'profitSharePercent': 5.5,
          'referralBaseUrl': 'https://app.xperiencefx.com',
        },
        'summary': {
          'totalReferrals': 4,
          'activeReferrals': 2,
        },
        'wallets': {
          'directReferral': {
            'availableNgn': 25000.5,
            'availableUsd': 40.25,
            'pendingWithdrawalsNgn': 5000,
            'pendingWithdrawalsUsd': 0,
            'lifetimeEarnedNgn': 60000.5,
            'lifetimeEarnedUsd': 90.25,
            'totalWithdrawnNgn': 30000,
            'totalWithdrawnUsd': 50,
          },
          'profitShare': {
            'availableNgn': 12000,
            'availableUsd': 18.75,
            'pendingWithdrawalsNgn': 0,
            'pendingWithdrawalsUsd': 10,
            'lifetimeEarnedNgn': 12000,
            'lifetimeEarnedUsd': 28.75,
            'totalWithdrawnNgn': 0,
            'totalWithdrawnUsd': 0,
          },
        },
        'profitShareWithdrawalWindow': {
          'isConfigured': true,
          'isOpen': false,
          'businessTimezone': 'Africa/Lagos',
          'openTimeLabel': '08:00',
          'closeTimeLabel': '18:00',
          'nextOpenAt': '2026-12-05T07:00:00.000Z',
          'message':
              'Profit share withdrawals are available on Saturdays (08:00–18:00 Africa/Lagos).',
        },
        'referrals': [
          {
            'id': 'ref-u1',
            'referredDisplayName': 'Ada Okafor',
            'registeredAt': '2026-11-20T10:00:00.000Z',
            'subscriptionStatus': 'active',
            'selectedPackageName': 'XFX SMART',
            'investmentStatus': 'active',
            'totalEligibleProfitNgn': 100000,
            'totalEligibleProfitUsd': 250,
            'totalDirectCommissionNgn': 5000,
            'totalDirectCommissionUsd': 12,
            'totalProfitShareCommissionNgn': 5500,
            'totalProfitShareCommissionUsd': 13.75,
          },
        ],
        'nextReferralsCursor': 'ref-u1',
        'directReferralTransactions': [
          {
            'id': 'tx-dir-1',
            'walletType': 'direct_referral',
            'kind': 'commission_credit',
            'currency': 'NGN',
            'amount': 5000,
            'status': 'completed',
            'reference': 'refdir_sub1',
            'description': 'Direct referral commission (XFX SMART)',
            'createdAt': '2026-11-21T09:30:00.000Z',
          },
        ],
        'profitShareTransactions': [
          {
            'id': 'tx-ps-1',
            'walletType': 'profit_share',
            'kind': 'commission_credit',
            'currency': 'USD',
            'amount': 13.75,
            'status': 'completed',
            'reference': 'refps_perf1',
            'description': 'Daily profit-share commission (XFX SMART)',
            'createdAt': '2026-11-22T17:00:00.000Z',
          },
        ],
      });

      expect(data.referralCode, 'XFX9A2B3C4');
      expect(data.referralLink, 'https://app.xperiencefx.com/r/XFX9A2B3C4');
      expect(data.config.configured, isTrue);
      expect(data.config.enabled, isTrue);
      expect(data.config.directCommissionPercent, 10.0);
      expect(data.config.profitSharePercent, 5.5);
      expect(data.totalReferrals, 4);
      expect(data.activeReferrals, 2);

      // Strict NGN vs USD separation
      expect(data.wallets.directReferral.availableFor(AppCurrency.ngn), 25000.5);
      expect(data.wallets.directReferral.availableFor(AppCurrency.usd), 40.25);
      expect(data.wallets.profitShare.availableFor(AppCurrency.ngn), 12000.0);
      expect(data.wallets.profitShare.availableFor(AppCurrency.usd), 18.75);
      expect(
        data.wallets.profitShare.pendingWithdrawalsFor(AppCurrency.usd),
        10.0,
      );

      expect(data.profitShareWithdrawalWindow.isConfigured, isTrue);
      expect(data.profitShareWithdrawalWindow.isOpen, isFalse);
      expect(data.profitShareWithdrawalWindow.canWithdraw, isFalse);
      expect(data.profitShareWithdrawalWindow.nextOpenAt, isNotNull);

      expect(data.hasMoreReferrals, isTrue);
      expect(data.referrals.length, 1);
      expect(data.referrals.first.referredDisplayName, 'Ada Okafor');
      expect(
        data.referrals.first.eligibleProfitFor(AppCurrency.ngn),
        100000.0,
      );
      expect(data.referrals.first.eligibleProfitFor(AppCurrency.usd), 250.0);

      expect(data.directReferralTransactions.length, 1);
      expect(data.directReferralTransactions.first.isCredit, isTrue);
      expect(data.directReferralTransactions.first.currency, AppCurrency.ngn);

      expect(data.profitShareTransactions.length, 1);
      expect(data.profitShareTransactions.first.currency, AppCurrency.usd);
    });

    test('handles unconfigured referral program and empty fields safely', () {
      final data = ReferralDashboardData.fromMap({
        'referralCode': 'XFXUNCONF',
        'referralLink': null,
        'config': {
          'configured': false,
          'enabled': false,
          'directCommissionPercent': null,
          'profitSharePercent': null,
          'referralBaseUrl': null,
        },
        'summary': {'totalReferrals': 0, 'activeReferrals': 0},
        'wallets': {
          'directReferral': {},
          'profitShare': {},
        },
        'profitShareWithdrawalWindow': {
          'isConfigured': false,
          'isOpen': false,
          'businessTimezone': 'Africa/Lagos',
          'message': 'Profit share withdrawal window is not configured yet.',
        },
        'referrals': [],
        'nextReferralsCursor': null,
        'directReferralTransactions': [],
        'profitShareTransactions': [],
      });

      expect(data.config.configured, isFalse);
      expect(data.config.enabled, isFalse);
      expect(data.config.directCommissionPercent, isNull);
      expect(data.config.profitSharePercent, isNull);
      expect(data.referralLink, isNull);
      expect(data.wallets.directReferral.availableFor(AppCurrency.ngn), 0.0);
      expect(data.wallets.profitShare.availableFor(AppCurrency.usd), 0.0);
      expect(data.profitShareWithdrawalWindow.canWithdraw, isFalse);
      expect(data.hasMoreReferrals, isFalse);
    });
  });

  group('ReferralCodeValidationResult', () {
    test('parses valid and invalid results', () {
      final valid = ReferralCodeValidationResult.fromMap({
        'valid': true,
        'code': 'XFXABC1234',
        'referrerFirstName': 'Chidi',
      });
      expect(valid.valid, isTrue);
      expect(valid.code, 'XFXABC1234');
      expect(valid.referrerFirstName, 'Chidi');

      final invalid = ReferralCodeValidationResult.fromMap({
        'valid': false,
        'reason': 'You cannot use your own referral code.',
      });
      expect(invalid.valid, isFalse);
      expect(invalid.reason, 'You cannot use your own referral code.');
    });
  });

  group('WithdrawalType & TransactionType mappings', () {
    test('formats new referral withdrawal and transaction types cleanly', () {
      expect(
        WithdrawalFormatters.typeLabel(WithdrawalType.directReferral),
        'Direct referral withdrawal',
      );
      expect(
        WithdrawalFormatters.typeLabel(WithdrawalType.profitShare),
        'Profit share withdrawal',
      );
      expect(
        WithdrawalFormatters.shortTypeLabel(WithdrawalType.directReferral),
        'Direct referral',
      );
      expect(
        WithdrawalFormatters.shortTypeLabel(WithdrawalType.profitShare),
        'Profit share',
      );

      expect(
        WalletTransactionLabels.typeLabel(
          TransactionType.directReferralWithdrawal,
        ),
        'Direct referral withdrawal',
      );
      expect(
        WalletTransactionLabels.typeLabel(
          TransactionType.profitShareWithdrawal,
        ),
        'Profit share withdrawal',
      );
      expect(
        WalletTransactionLabels.shortTypeLabel(
          TransactionType.directReferralWithdrawal,
        ),
        'Direct referral',
      );
      expect(
        WalletTransactionLabels.shortTypeLabel(
          TransactionType.profitShareWithdrawal,
        ),
        'Profit share',
      );
    });
  });

  group('ReferralWalletTransaction.isCredit & kindLabel', () {
    ReferralWalletTransaction buildTx(String kind, double amount) {
      return ReferralWalletTransaction(
        id: 'tx-$kind',
        walletType: 'profit_share',
        kind: kind,
        currency: AppCurrency.ngn,
        amount: amount,
        status: 'completed',
        reference: 'ref-$kind',
        description: '',
      );
    }

    test('identifies credits and debits matching backend ledger kinds', () {
      expect(buildTx('commission_credit', 1000).isCredit, isTrue);
      expect(buildTx('withdrawal_refunded', 5000).isCredit, isTrue);
      expect(buildTx('commission_adjustment', 250).isCredit, isTrue);
      expect(buildTx('commission_adjustment', -250).isCredit, isFalse);
      expect(buildTx('withdrawal_reserved', -5000).isCredit, isFalse);
      expect(buildTx('withdrawal_reserved', 5000).isCredit, isFalse);
      expect(buildTx('withdrawal_paid', -5000).isCredit, isFalse);
      expect(buildTx('withdrawal_paid', 5000).isCredit, isFalse);
      expect(buildTx('commission_reversal', -300).isCredit, isFalse);
      expect(buildTx('commission_reversal', 300).isCredit, isFalse);
    });

    test('formats backend transaction kinds cleanly', () {
      expect(
        buildTx('withdrawal_refunded', 5000).kindLabel,
        'Withdrawal refunded',
      );
      expect(
        buildTx('commission_adjustment', 250).kindLabel,
        'Commission adjustment',
      );
      expect(
        buildTx('commission_reversal', -250).kindLabel,
        'Commission reversal',
      );
    });
  });
}
