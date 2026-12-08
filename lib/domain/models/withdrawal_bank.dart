import 'package:equatable/equatable.dart';

import '../../core/utils/formatters.dart';

enum WithdrawalType {
  profit,
  capital,
  directReferral,
  profitShare,
}

enum WithdrawalStatus {
  requested,
  underReview,
  approved,
  processing,
  paid,
  rejected,
  failed,
  cancelled,
}

class WithdrawalWindowStatus extends Equatable {
  const WithdrawalWindowStatus({
    required this.isConfigured,
    required this.isOpen,
    required this.businessTimezone,
    this.openTimeLabel,
    this.closeTimeLabel,
    this.nextWindowOpensAt,
    this.minWithdrawalNgn,
    this.minWithdrawalUsd,
  });

  final bool isConfigured;
  final bool isOpen;
  final String businessTimezone;
  final String? openTimeLabel;
  final String? closeTimeLabel;
  final DateTime? nextWindowOpensAt;
  final double? minWithdrawalNgn;
  final double? minWithdrawalUsd;

  @override
  List<Object?> get props => [
        isConfigured,
        isOpen,
        businessTimezone,
        openTimeLabel,
        closeTimeLabel,
        nextWindowOpensAt,
        minWithdrawalNgn,
        minWithdrawalUsd,
      ];
}

class WithdrawalRecord extends Equatable {
  const WithdrawalRecord({
    required this.id,
    required this.reference,
    required this.userId,
    required this.type,
    required this.currency,
    required this.amount,
    required this.status,
    required this.destinationSummary,
    required this.bankAccountId,
    required this.requestedAt,
    this.investmentId,
    this.rejectionReason,
    this.paidAt,
    this.statusTimeline = const [],
  });

  final String id;
  final String reference;
  final String userId;
  final WithdrawalType type;
  final AppCurrency currency;
  final double amount;
  final WithdrawalStatus status;
  final String destinationSummary;
  final String bankAccountId;
  final DateTime requestedAt;
  final String? investmentId;
  final String? rejectionReason;
  final DateTime? paidAt;
  final List<WithdrawalTimelineStep> statusTimeline;

  @override
  List<Object?> get props => [
        id,
        reference,
        userId,
        type,
        currency,
        amount,
        status,
        destinationSummary,
        bankAccountId,
        requestedAt,
        investmentId,
        rejectionReason,
        paidAt,
        statusTimeline,
      ];
}

class WithdrawalTimelineStep extends Equatable {
  const WithdrawalTimelineStep({
    required this.status,
    required this.timestamp,
    this.note,
  });

  final String status;
  final DateTime timestamp;
  final String? note;

  @override
  List<Object?> get props => [status, timestamp, note];
}

class BankAccount extends Equatable {
  const BankAccount({
    required this.id,
    required this.bankCode,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    required this.currency,
    required this.isDefault,
    required this.isVerified,
  });

  final String id;
  final String bankCode;
  final String bankName;
  final String accountNumber;
  final String accountName;
  final AppCurrency currency;
  final bool isDefault;
  final bool isVerified;

  String get maskedNumber {
    if (accountNumber.length <= 4) return accountNumber;
    return '•••• ${accountNumber.substring(accountNumber.length - 4)}';
  }

  @override
  List<Object?> get props => [
        id,
        bankCode,
        bankName,
        accountNumber,
        accountName,
        currency,
        isDefault,
        isVerified,
      ];
}

/// Supported payout bank returned dynamically by the payment provider.
class BankDirectoryEntry extends Equatable {
  const BankDirectoryEntry({
    required this.code,
    required this.name,
    required this.currency,
  });

  final String code;
  final String name;
  final AppCurrency currency;

  @override
  List<Object?> get props => [code, name, currency];
}
