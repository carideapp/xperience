import 'package:equatable/equatable.dart';

import '../../core/utils/formatters.dart';

/// Admin-managed package configuration retrieved from Firestore `packages/{id}`.
/// Nullable pricing/return fields represent unconfigured state — never invent defaults.
class PackageConfig extends Equatable {
  const PackageConfig({
    required this.id,
    required this.name,
    required this.description,
    this.subscriptionPriceNgn,
    this.subscriptionPriceUsd,
    this.validityMonths,
    this.indicativeMonthlyReturnMin,
    this.indicativeMonthlyReturnMax,
    required this.riskClassification,
    required this.tradingApproach,
    required this.availableDurationsMonths,
    required this.isAvailable,
    this.minInvestmentNgn,
    this.maxInvestmentNgn,
    this.minInvestmentUsd,
    this.maxInvestmentUsd,
    this.benefits = const [],
  });

  final String id; // e.g., 'xfx_smart', 'xfx_smartpro'
  final String name;
  final String description;
  final double? subscriptionPriceNgn;
  final double? subscriptionPriceUsd;
  final int? validityMonths;
  final double? indicativeMonthlyReturnMin;
  final double? indicativeMonthlyReturnMax;
  final String riskClassification;
  final String tradingApproach;
  final List<int> availableDurationsMonths;
  final bool isAvailable;
  final double? minInvestmentNgn;
  final double? maxInvestmentNgn;
  final double? minInvestmentUsd;
  final double? maxInvestmentUsd;
  final List<String> benefits;

  double? priceFor(AppCurrency currency) =>
      currency == AppCurrency.ngn ? subscriptionPriceNgn : subscriptionPriceUsd;

  bool isConfiguredFor(AppCurrency currency) =>
      isAvailable && priceFor(currency) != null && validityMonths != null;

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        subscriptionPriceNgn,
        subscriptionPriceUsd,
        validityMonths,
        indicativeMonthlyReturnMin,
        indicativeMonthlyReturnMax,
        riskClassification,
        tradingApproach,
        availableDurationsMonths,
        isAvailable,
        minInvestmentNgn,
        maxInvestmentNgn,
        minInvestmentUsd,
        maxInvestmentUsd,
        benefits,
      ];
}

enum SubscriptionStatus {
  active,
  expiringSoon,
  expired,
  pendingPayment,
  cancelled,
}

class SubscriptionRecord extends Equatable {
  const SubscriptionRecord({
    required this.id,
    required this.userId,
    required this.packageId,
    required this.packageName,
    required this.pricePaid,
    required this.currency,
    required this.validityMonths,
    required this.startDate,
    required this.expiryDate,
    required this.status,
    this.paymentReference,
  });

  final String id;
  final String userId;
  final String packageId;
  final String packageName;
  final double pricePaid;
  final AppCurrency currency;
  final int validityMonths;
  final DateTime startDate;
  final DateTime expiryDate;
  final SubscriptionStatus status;
  final String? paymentReference;

  bool get isActive =>
      (status == SubscriptionStatus.active ||
          status == SubscriptionStatus.expiringSoon) &&
      expiryDate.isAfter(DateTime.now());

  int get remainingDays {
    final diff = expiryDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  /// Exact calendar months remaining between now and [expiryDate].
  int get remainingFullMonths {
    final now = DateTime.now();
    if (!expiryDate.isAfter(now)) return 0;
    int months =
        (expiryDate.year - now.year) * 12 + (expiryDate.month - now.month);
    if (expiryDate.day < now.day) {
      months -= 1;
    }
    return months < 0 ? 0 : months;
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        packageId,
        packageName,
        pricePaid,
        currency,
        validityMonths,
        startDate,
        expiryDate,
        status,
        paymentReference,
      ];
}
