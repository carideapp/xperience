import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';

/// Presentation helpers for [WalletTransaction] types and statuses.
abstract final class WalletTransactionLabels {
  static String typeLabel(TransactionType type) {
    return switch (type) {
      TransactionType.subscriptionPayment => 'Subscription payment',
      TransactionType.deposit => 'Wallet deposit',
      TransactionType.investmentAllocation => 'Investment allocation',
      TransactionType.investmentReturn => 'Reported return',
      TransactionType.investmentLoss => 'Reported loss',
      TransactionType.profitWithdrawal => 'Profit withdrawal',
      TransactionType.capitalWithdrawal => 'Capital withdrawal',
      TransactionType.directReferralWithdrawal => 'Direct referral withdrawal',
      TransactionType.profitShareWithdrawal => 'Profit share withdrawal',
      TransactionType.depositReversal => 'Deposit reversal',
      TransactionType.withdrawalReversal => 'Withdrawal reversal',
      TransactionType.manualAdjustment => 'Ledger adjustment',
    };
  }

  static String shortTypeLabel(TransactionType type) {
    return switch (type) {
      TransactionType.subscriptionPayment => 'Subscription',
      TransactionType.deposit => 'Deposit',
      TransactionType.investmentAllocation => 'Investment allocation',
      TransactionType.investmentReturn => 'Investment return',
      TransactionType.investmentLoss => 'Investment loss',
      TransactionType.profitWithdrawal => 'Withdrawal',
      TransactionType.capitalWithdrawal => 'Capital withdrawal',
      TransactionType.directReferralWithdrawal => 'Direct referral',
      TransactionType.profitShareWithdrawal => 'Profit share',
      TransactionType.depositReversal => 'Reversal',
      TransactionType.withdrawalReversal => 'Withdrawal reversal',
      TransactionType.manualAdjustment => 'Adjustment',
    };
  }

  static String statusLabel(TransactionStatus status) {
    return switch (status) {
      TransactionStatus.initiated => 'Initiated',
      TransactionStatus.pending => 'Pending',
      TransactionStatus.successful => 'Completed',
      TransactionStatus.failed => 'Failed',
      TransactionStatus.cancelled => 'Cancelled',
      TransactionStatus.reversed => 'Reversed',
    };
  }

  static XfxBadgeTone statusTone(TransactionStatus status) {
    return switch (status) {
      TransactionStatus.successful => XfxBadgeTone.success,
      TransactionStatus.pending || TransactionStatus.initiated =>
        XfxBadgeTone.warning,
      TransactionStatus.failed || TransactionStatus.cancelled =>
        XfxBadgeTone.error,
      TransactionStatus.reversed => XfxBadgeTone.neutral,
    };
  }

  static String signedAmount(WalletTransaction tx) {
    final formatted = AppFormatters.formatCurrency(
      tx.amount.abs(),
      currency: tx.currency,
    );
    return tx.isCredit ? '+$formatted' : '-$formatted';
  }

  static String paymentMethodLabel(String raw) {
    return switch (raw.toLowerCase()) {
      'virtual_account' || 'virtual account' => 'Virtual account',
      'bank_transfer' || 'bank transfer' => 'Bank transfer',
      'card' => 'Card',
      'ussd' => 'USSD',
      'bank' => 'Bank',
      _ => raw.isEmpty ? 'Payment method' : raw,
    };
  }
}
