import 'package:equatable/equatable.dart';

import '../../core/utils/formatters.dart';
import 'virtual_account.dart';

/// Separate currency wallet balances and allocated totals.
/// Never combines NGN and USD.
class WalletSummary extends Equatable {
  const WalletSummary({
    required this.userId,
    required this.availableNgn,
    required this.availableUsd,
    required this.allocatedCapitalNgn,
    required this.allocatedCapitalUsd,
    required this.currentEquityNgn,
    required this.currentEquityUsd,
    required this.reportedProfitLossNgn,
    required this.reportedProfitLossUsd,
    required this.eligibleProfitNgn,
    required this.eligibleProfitUsd,
    required this.pendingDepositsNgn,
    required this.pendingDepositsUsd,
    required this.pendingWithdrawalsNgn,
    required this.pendingWithdrawalsUsd,
  });

  final String userId;
  final double availableNgn;
  final double availableUsd;
  final double allocatedCapitalNgn;
  final double allocatedCapitalUsd;
  final double currentEquityNgn;
  final double currentEquityUsd;
  final double reportedProfitLossNgn;
  final double reportedProfitLossUsd;
  final double eligibleProfitNgn;
  final double eligibleProfitUsd;
  final double pendingDepositsNgn;
  final double pendingDepositsUsd;
  final double pendingWithdrawalsNgn;
  final double pendingWithdrawalsUsd;

  double availableFor(AppCurrency c) =>
      c == AppCurrency.ngn ? availableNgn : availableUsd;
  double allocatedFor(AppCurrency c) =>
      c == AppCurrency.ngn ? allocatedCapitalNgn : allocatedCapitalUsd;
  double equityFor(AppCurrency c) =>
      c == AppCurrency.ngn ? currentEquityNgn : currentEquityUsd;
  double profitLossFor(AppCurrency c) =>
      c == AppCurrency.ngn ? reportedProfitLossNgn : reportedProfitLossUsd;
  double eligibleProfitFor(AppCurrency c) =>
      c == AppCurrency.ngn ? eligibleProfitNgn : eligibleProfitUsd;
  double pendingDepositsFor(AppCurrency c) =>
      c == AppCurrency.ngn ? pendingDepositsNgn : pendingDepositsUsd;
  double pendingWithdrawalsFor(AppCurrency c) =>
      c == AppCurrency.ngn ? pendingWithdrawalsNgn : pendingWithdrawalsUsd;

  @override
  List<Object?> get props => [
        userId,
        availableNgn,
        availableUsd,
        allocatedCapitalNgn,
        allocatedCapitalUsd,
        currentEquityNgn,
        currentEquityUsd,
        reportedProfitLossNgn,
        reportedProfitLossUsd,
        eligibleProfitNgn,
        eligibleProfitUsd,
        pendingDepositsNgn,
        pendingDepositsUsd,
        pendingWithdrawalsNgn,
        pendingWithdrawalsUsd,
      ];
}

enum TransactionType {
  subscriptionPayment,
  deposit,
  investmentAllocation,
  investmentReturn,
  investmentLoss,
  profitWithdrawal,
  capitalWithdrawal,
  directReferralWithdrawal,
  profitShareWithdrawal,
  depositReversal,
  withdrawalReversal,
  manualAdjustment,
}

enum TransactionStatus {
  initiated,
  pending,
  successful,
  failed,
  cancelled,
  reversed,
}

class WalletTransaction extends Equatable {
  const WalletTransaction({
    required this.id,
    required this.userId,
    required this.reference,
    required this.type,
    required this.currency,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.description,
    this.paymentProvider,
    this.paymentMethod,
    this.relatedEntityId,
    this.relatedEntityLabel,
  });

  final String id;
  final String userId;
  final String reference;
  final TransactionType type;
  final AppCurrency currency;
  final double amount;
  final TransactionStatus status;
  final DateTime createdAt;
  final String description;
  final String? paymentProvider;
  final String? paymentMethod;
  final String? relatedEntityId;
  final String? relatedEntityLabel;

  bool get isCredit =>
      type == TransactionType.deposit ||
      type == TransactionType.investmentReturn ||
      type == TransactionType.withdrawalReversal;

  @override
  List<Object?> get props => [
        id,
        userId,
        reference,
        type,
        currency,
        amount,
        status,
        createdAt,
        description,
        paymentProvider,
        paymentMethod,
        relatedEntityId,
        relatedEntityLabel,
      ];
}

/// Server-returned deposit initiation payload. Contains either a hosted
/// [paymentUrl] or one-time dynamic [bankTransfer] account instructions.
class DepositInitiationResult extends Equatable {
  const DepositInitiationResult({
    required this.paymentUrl,
    required this.reference,
    this.bankTransfer,
  });

  final String paymentUrl;
  final String reference;
  final BankTransferInstructions? bankTransfer;

  @override
  List<Object?> get props => [paymentUrl, reference, bankTransfer];
}
