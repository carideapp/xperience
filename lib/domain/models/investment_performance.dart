import 'package:equatable/equatable.dart';

import '../../core/utils/formatters.dart';

enum InvestmentStatus {
  pending,
  active,
  matured,
  withdrawalRequested,
  partiallyWithdrawn,
  completed,
  cancelled,
  suspended,
}

class InvestmentRecord extends Equatable {
  const InvestmentRecord({
    required this.id,
    required this.reference,
    required this.userId,
    required this.packageId,
    required this.packageName,
    required this.currency,
    required this.initialCapital,
    required this.currentEquity,
    required this.reportedProfitLoss,
    required this.eligibleCapitalRemaining,
    required this.durationMonths,
    required this.startDate,
    required this.maturityDate,
    required this.status,
  });

  final String id;
  final String reference;
  final String userId;
  final String packageId;
  final String packageName;
  final AppCurrency currency;
  final double initialCapital;
  final double currentEquity;
  final double reportedProfitLoss;
  final double eligibleCapitalRemaining;
  final int durationMonths;
  final DateTime startDate;
  final DateTime maturityDate;
  final InvestmentStatus status;

  int get remainingDays {
    final diff = maturityDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  bool get canWithdrawCapital =>
      (status == InvestmentStatus.matured ||
          status == InvestmentStatus.partiallyWithdrawn) &&
      eligibleCapitalRemaining > 0;

  @override
  List<Object?> get props => [
        id,
        reference,
        userId,
        packageId,
        packageName,
        currency,
        initialCapital,
        currentEquity,
        reportedProfitLoss,
        eligibleCapitalRemaining,
        durationMonths,
        startDate,
        maturityDate,
        status,
      ];
}

class PerformanceRecord extends Equatable {
  const PerformanceRecord({
    required this.id,
    required this.tradingDate,
    required this.packageId,
    required this.packageName,
    required this.dailyPercentage,
    required this.status,
    this.investmentId,
    this.investmentReference,
    this.investmentImpactAmount,
    this.currency,
    this.notes,
  });

  final String id;
  final DateTime tradingDate;
  final String packageId;
  final String packageName;
  final double dailyPercentage;
  final String status; // approved, revised
  final String? investmentId;
  final String? investmentReference;
  final double? investmentImpactAmount;
  final AppCurrency? currency;
  final String? notes;

  @override
  List<Object?> get props => [
        id,
        tradingDate,
        packageId,
        packageName,
        dailyPercentage,
        status,
        investmentId,
        investmentReference,
        investmentImpactAmount,
        currency,
        notes,
      ];
}
