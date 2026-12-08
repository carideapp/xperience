import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../core/utils/app_error.dart';
import '../../core/utils/formatters.dart';

DateTime _parseSubDateTime(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    final parsed = DateTime.tryParse(value.trim());
    if (parsed != null) return parsed;
  }
  if (value is Map) {
    final seconds = value['_seconds'] ?? value['seconds'];
    if (seconds is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        (seconds * 1000).round(),
        isUtc: true,
      );
    }
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

double _parseSubDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

int _parseSubInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? 0;
}

SubscriptionStatus _parseSubscriptionStatus(String? status) {
  return switch (status) {
    'active' => SubscriptionStatus.active,
    'expiringSoon' || 'expiring_soon' => SubscriptionStatus.expiringSoon,
    'expired' => SubscriptionStatus.expired,
    'pendingPayment' || 'pending_payment' => SubscriptionStatus.pendingPayment,
    'cancelled' => SubscriptionStatus.cancelled,
    _ => SubscriptionStatus.expired,
  };
}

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

  factory SubscriptionRecord.fromMap(
    Map<String, dynamic> data, {
    String? fallbackId,
  }) {
    final rawId = (data['id'] as String?)?.trim();
    return SubscriptionRecord(
      id: (rawId != null && rawId.isNotEmpty)
          ? rawId
          : (fallbackId ?? '').trim(),
      userId: (data['userId'] as String? ?? '').trim(),
      packageId: (data['packageId'] as String? ?? '').trim(),
      packageName: (data['packageName'] as String? ?? '').trim(),
      pricePaid: _parseSubDouble(data['pricePaid']),
      currency: AppCurrency.fromCode(data['currency'] as String?),
      validityMonths: _parseSubInt(data['validityMonths']),
      startDate: _parseSubDateTime(data['startDate']),
      expiryDate: _parseSubDateTime(data['expiryDate']),
      status: _parseSubscriptionStatus(data['status'] as String?),
      paymentReference: (data['paymentReference'] as String?)?.trim(),
    );
  }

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

/// Details explaining why a wallet-funded subscription payment could not proceed.
class InsufficientWalletBalanceDetails extends Equatable {
  const InsufficientWalletBalanceDetails({
    required this.currency,
    required this.requiredAmount,
    required this.availableBalance,
  });

  final AppCurrency currency;
  final double requiredAmount;
  final double availableBalance;

  double get shortfall =>
      (requiredAmount - availableBalance).clamp(0.0, double.infinity);

  @override
  List<Object?> get props => [currency, requiredAmount, availableBalance];
}

/// Typed exception raised when wallet balance is insufficient for subscription checkout.
class InsufficientWalletBalanceException extends AppException {
  const InsufficientWalletBalanceException(
    this.details, {
    super.message = 'Insufficient wallet balance to complete this subscription.',
  }) : super(
          kind: AppErrorKind.validation,
          code: 'INSUFFICIENT_WALLET_BALANCE',
        );

  final InsufficientWalletBalanceDetails details;
}

/// Result of calling `initiateSubscriptionPayment` (wallet checkout returns
/// the newly activated [subscription] immediately).
class SubscriptionPaymentResult extends Equatable {
  const SubscriptionPaymentResult({
    required this.reference,
    this.paymentUrl = '',
    this.subscription,
  });

  final String reference;
  final String paymentUrl;
  final SubscriptionRecord? subscription;

  @override
  List<Object?> get props => [reference, paymentUrl, subscription];
}
