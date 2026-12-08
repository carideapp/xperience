import 'package:equatable/equatable.dart';

import '../../core/utils/formatters.dart';

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

double? _asOptionalDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

DateTime? _asOptionalDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim());
  }
  return null;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

class ReferralConfigStatus extends Equatable {
  const ReferralConfigStatus({
    required this.configured,
    required this.enabled,
    this.directCommissionPercent,
    this.profitSharePercent,
    this.referralBaseUrl,
  });

  factory ReferralConfigStatus.fromMap(Map<String, dynamic> map) {
    return ReferralConfigStatus(
      configured: map['configured'] as bool? ?? false,
      enabled: map['enabled'] as bool? ?? false,
      directCommissionPercent:
          _asOptionalDouble(map['directCommissionPercent']),
      profitSharePercent: _asOptionalDouble(map['profitSharePercent']),
      referralBaseUrl: (map['referralBaseUrl'] as String?)?.trim().isEmpty == true
          ? null
          : map['referralBaseUrl'] as String?,
    );
  }

  final bool configured;
  final bool enabled;
  final double? directCommissionPercent;
  final double? profitSharePercent;
  final String? referralBaseUrl;

  @override
  List<Object?> get props => [
        configured,
        enabled,
        directCommissionPercent,
        profitSharePercent,
        referralBaseUrl,
      ];
}

class ReferralWalletBucket extends Equatable {
  const ReferralWalletBucket({
    required this.availableNgn,
    required this.availableUsd,
    required this.pendingWithdrawalsNgn,
    required this.pendingWithdrawalsUsd,
    required this.lifetimeEarnedNgn,
    required this.lifetimeEarnedUsd,
    required this.totalWithdrawnNgn,
    required this.totalWithdrawnUsd,
  });

  const ReferralWalletBucket.zero()
      : availableNgn = 0,
        availableUsd = 0,
        pendingWithdrawalsNgn = 0,
        pendingWithdrawalsUsd = 0,
        lifetimeEarnedNgn = 0,
        lifetimeEarnedUsd = 0,
        totalWithdrawnNgn = 0,
        totalWithdrawnUsd = 0;

  factory ReferralWalletBucket.fromMap(Map<String, dynamic> map) {
    return ReferralWalletBucket(
      availableNgn: _asDouble(map['availableNgn']),
      availableUsd: _asDouble(map['availableUsd']),
      pendingWithdrawalsNgn: _asDouble(map['pendingWithdrawalsNgn']),
      pendingWithdrawalsUsd: _asDouble(map['pendingWithdrawalsUsd']),
      lifetimeEarnedNgn: _asDouble(map['lifetimeEarnedNgn']),
      lifetimeEarnedUsd: _asDouble(map['lifetimeEarnedUsd']),
      totalWithdrawnNgn: _asDouble(map['totalWithdrawnNgn']),
      totalWithdrawnUsd: _asDouble(map['totalWithdrawnUsd']),
    );
  }

  final double availableNgn;
  final double availableUsd;
  final double pendingWithdrawalsNgn;
  final double pendingWithdrawalsUsd;
  final double lifetimeEarnedNgn;
  final double lifetimeEarnedUsd;
  final double totalWithdrawnNgn;
  final double totalWithdrawnUsd;

  double availableFor(AppCurrency c) =>
      c == AppCurrency.ngn ? availableNgn : availableUsd;

  double pendingWithdrawalsFor(AppCurrency c) =>
      c == AppCurrency.ngn ? pendingWithdrawalsNgn : pendingWithdrawalsUsd;

  double lifetimeEarnedFor(AppCurrency c) =>
      c == AppCurrency.ngn ? lifetimeEarnedNgn : lifetimeEarnedUsd;

  double totalWithdrawnFor(AppCurrency c) =>
      c == AppCurrency.ngn ? totalWithdrawnNgn : totalWithdrawnUsd;

  @override
  List<Object?> get props => [
        availableNgn,
        availableUsd,
        pendingWithdrawalsNgn,
        pendingWithdrawalsUsd,
        lifetimeEarnedNgn,
        lifetimeEarnedUsd,
        totalWithdrawnNgn,
        totalWithdrawnUsd,
      ];
}

class ReferralWallets extends Equatable {
  const ReferralWallets({
    required this.directReferral,
    required this.profitShare,
  });

  factory ReferralWallets.fromMap(Map<String, dynamic> map) {
    return ReferralWallets(
      directReferral: ReferralWalletBucket.fromMap(_asMap(map['directReferral'])),
      profitShare: ReferralWalletBucket.fromMap(_asMap(map['profitShare'])),
    );
  }

  final ReferralWalletBucket directReferral;
  final ReferralWalletBucket profitShare;

  @override
  List<Object?> get props => [directReferral, profitShare];
}

class ReferralWindowStatus extends Equatable {
  const ReferralWindowStatus({
    required this.isConfigured,
    required this.isOpen,
    required this.businessTimezone,
    this.openTimeLabel,
    this.closeTimeLabel,
    this.nextOpenAt,
    required this.message,
  });

  factory ReferralWindowStatus.fromMap(Map<String, dynamic> map) {
    return ReferralWindowStatus(
      isConfigured: map['isConfigured'] as bool? ?? false,
      isOpen: map['isOpen'] as bool? ?? false,
      businessTimezone:
          map['businessTimezone'] as String? ?? 'Africa/Lagos',
      openTimeLabel: map['openTimeLabel'] as String?,
      closeTimeLabel: map['closeTimeLabel'] as String?,
      nextOpenAt: _asOptionalDateTime(map['nextOpenAt']),
      message: map['message'] as String? ??
          'Profit share withdrawal window status is currently unavailable.',
    );
  }

  final bool isConfigured;
  final bool isOpen;
  final String businessTimezone;
  final String? openTimeLabel;
  final String? closeTimeLabel;
  final DateTime? nextOpenAt;
  final String message;

  bool get canWithdraw => isConfigured && isOpen;

  @override
  List<Object?> get props => [
        isConfigured,
        isOpen,
        businessTimezone,
        openTimeLabel,
        closeTimeLabel,
        nextOpenAt,
        message,
      ];
}

class ReferredUserSummary extends Equatable {
  const ReferredUserSummary({
    required this.id,
    required this.referredDisplayName,
    this.registeredAt,
    required this.subscriptionStatus,
    this.selectedPackageName,
    required this.investmentStatus,
    required this.totalEligibleProfitNgn,
    required this.totalEligibleProfitUsd,
    required this.totalDirectCommissionNgn,
    required this.totalDirectCommissionUsd,
    required this.totalProfitShareCommissionNgn,
    required this.totalProfitShareCommissionUsd,
  });

  factory ReferredUserSummary.fromMap(Map<String, dynamic> map) {
    return ReferredUserSummary(
      id: map['id'] as String? ?? '',
      referredDisplayName:
          map['referredDisplayName'] as String? ?? 'Investor',
      registeredAt: _asOptionalDateTime(map['registeredAt']),
      subscriptionStatus: map['subscriptionStatus'] as String? ?? 'none',
      selectedPackageName: map['selectedPackageName'] as String?,
      investmentStatus: map['investmentStatus'] as String? ?? 'none',
      totalEligibleProfitNgn: _asDouble(map['totalEligibleProfitNgn']),
      totalEligibleProfitUsd: _asDouble(map['totalEligibleProfitUsd']),
      totalDirectCommissionNgn: _asDouble(map['totalDirectCommissionNgn']),
      totalDirectCommissionUsd: _asDouble(map['totalDirectCommissionUsd']),
      totalProfitShareCommissionNgn:
          _asDouble(map['totalProfitShareCommissionNgn']),
      totalProfitShareCommissionUsd:
          _asDouble(map['totalProfitShareCommissionUsd']),
    );
  }

  final String id;
  final String referredDisplayName;
  final DateTime? registeredAt;
  final String subscriptionStatus;
  final String? selectedPackageName;
  final String investmentStatus;
  final double totalEligibleProfitNgn;
  final double totalEligibleProfitUsd;
  final double totalDirectCommissionNgn;
  final double totalDirectCommissionUsd;
  final double totalProfitShareCommissionNgn;
  final double totalProfitShareCommissionUsd;

  double eligibleProfitFor(AppCurrency c) =>
      c == AppCurrency.ngn ? totalEligibleProfitNgn : totalEligibleProfitUsd;

  double directCommissionFor(AppCurrency c) => c == AppCurrency.ngn
      ? totalDirectCommissionNgn
      : totalDirectCommissionUsd;

  double profitShareCommissionFor(AppCurrency c) => c == AppCurrency.ngn
      ? totalProfitShareCommissionNgn
      : totalProfitShareCommissionUsd;

  @override
  List<Object?> get props => [
        id,
        referredDisplayName,
        registeredAt,
        subscriptionStatus,
        selectedPackageName,
        investmentStatus,
        totalEligibleProfitNgn,
        totalEligibleProfitUsd,
        totalDirectCommissionNgn,
        totalDirectCommissionUsd,
        totalProfitShareCommissionNgn,
        totalProfitShareCommissionUsd,
      ];
}

class ReferralWalletTransaction extends Equatable {
  const ReferralWalletTransaction({
    required this.id,
    required this.walletType,
    required this.kind,
    required this.currency,
    required this.amount,
    required this.status,
    required this.reference,
    required this.description,
    this.createdAt,
  });

  factory ReferralWalletTransaction.fromMap(Map<String, dynamic> map) {
    return ReferralWalletTransaction(
      id: map['id'] as String? ?? '',
      walletType: map['walletType'] as String? ?? '',
      kind: map['kind'] as String? ?? '',
      currency: AppCurrency.fromCode(map['currency'] as String?),
      amount: _asDouble(map['amount']),
      status: map['status'] as String? ?? '',
      reference: map['reference'] as String? ?? '',
      description: map['description'] as String? ?? '',
      createdAt: _asOptionalDateTime(map['createdAt']),
    );
  }

  final String id;
  final String walletType;
  final String kind;
  final AppCurrency currency;
  final double amount;
  final String status;
  final String reference;
  final String description;
  final DateTime? createdAt;

  bool get isCredit =>
      amount > 0 &&
      (kind == 'commission_credit' ||
          kind == 'withdrawal_refunded' ||
          kind == 'commission_adjustment' ||
          kind == 'withdrawal_refund' ||
          kind == 'revision_credit');

  String get kindLabel {
    return switch (kind) {
      'commission_credit' => 'Commission credited',
      'withdrawal_refunded' || 'withdrawal_refund' => 'Withdrawal refunded',
      'commission_adjustment' || 'revision_credit' => 'Commission adjustment',
      'commission_reversal' => 'Commission reversal',
      'withdrawal_reserved' => 'Withdrawal requested',
      'withdrawal_paid' => 'Withdrawal paid',
      _ => kind,
    };
  }

  @override
  List<Object?> get props => [
        id,
        walletType,
        kind,
        currency,
        amount,
        status,
        reference,
        description,
        createdAt,
      ];
}

class ReferralDashboardData extends Equatable {
  const ReferralDashboardData({
    required this.referralCode,
    this.referralLink,
    required this.config,
    required this.totalReferrals,
    required this.activeReferrals,
    required this.wallets,
    required this.profitShareWithdrawalWindow,
    required this.referrals,
    this.nextReferralsCursor,
    required this.directReferralTransactions,
    required this.profitShareTransactions,
  });

  factory ReferralDashboardData.fromMap(Map<String, dynamic> map) {
    final summary = _asMap(map['summary']);
    final rawReferrals = map['referrals'];
    final referralsList = rawReferrals is List
        ? rawReferrals
            .whereType<Map>()
            .map((e) => ReferredUserSummary.fromMap(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <ReferredUserSummary>[];

    final rawDirectTx = map['directReferralTransactions'];
    final directTxList = rawDirectTx is List
        ? rawDirectTx
            .whereType<Map>()
            .map(
              (e) =>
                  ReferralWalletTransaction.fromMap(Map<String, dynamic>.from(e)),
            )
            .toList(growable: false)
        : const <ReferralWalletTransaction>[];

    final rawProfitTx = map['profitShareTransactions'];
    final profitTxList = rawProfitTx is List
        ? rawProfitTx
            .whereType<Map>()
            .map(
              (e) =>
                  ReferralWalletTransaction.fromMap(Map<String, dynamic>.from(e)),
            )
            .toList(growable: false)
        : const <ReferralWalletTransaction>[];

    final linkRaw = map['referralLink'] as String?;

    return ReferralDashboardData(
      referralCode: map['referralCode'] as String? ?? '',
      referralLink:
          (linkRaw == null || linkRaw.trim().isEmpty) ? null : linkRaw.trim(),
      config: ReferralConfigStatus.fromMap(_asMap(map['config'])),
      totalReferrals: _asInt(summary['totalReferrals']),
      activeReferrals: _asInt(summary['activeReferrals']),
      wallets: ReferralWallets.fromMap(_asMap(map['wallets'])),
      profitShareWithdrawalWindow: ReferralWindowStatus.fromMap(
        _asMap(map['profitShareWithdrawalWindow']),
      ),
      referrals: referralsList,
      nextReferralsCursor: map['nextReferralsCursor'] as String?,
      directReferralTransactions: directTxList,
      profitShareTransactions: profitTxList,
    );
  }

  final String referralCode;
  final String? referralLink;
  final ReferralConfigStatus config;
  final int totalReferrals;
  final int activeReferrals;
  final ReferralWallets wallets;
  final ReferralWindowStatus profitShareWithdrawalWindow;
  final List<ReferredUserSummary> referrals;
  final String? nextReferralsCursor;
  final List<ReferralWalletTransaction> directReferralTransactions;
  final List<ReferralWalletTransaction> profitShareTransactions;

  bool get hasMoreReferrals =>
      nextReferralsCursor != null && nextReferralsCursor!.isNotEmpty;

  ReferralDashboardData copyWith({
    List<ReferredUserSummary>? referrals,
    String? nextReferralsCursor,
    bool clearNextCursor = false,
  }) {
    return ReferralDashboardData(
      referralCode: referralCode,
      referralLink: referralLink,
      config: config,
      totalReferrals: totalReferrals,
      activeReferrals: activeReferrals,
      wallets: wallets,
      profitShareWithdrawalWindow: profitShareWithdrawalWindow,
      referrals: referrals ?? this.referrals,
      nextReferralsCursor: clearNextCursor
          ? null
          : (nextReferralsCursor ?? this.nextReferralsCursor),
      directReferralTransactions: directReferralTransactions,
      profitShareTransactions: profitShareTransactions,
    );
  }

  @override
  List<Object?> get props => [
        referralCode,
        referralLink,
        config,
        totalReferrals,
        activeReferrals,
        wallets,
        profitShareWithdrawalWindow,
        referrals,
        nextReferralsCursor,
        directReferralTransactions,
        profitShareTransactions,
      ];
}

class ReferralCodeValidationResult extends Equatable {
  const ReferralCodeValidationResult({
    required this.valid,
    this.code,
    this.referrerFirstName,
    this.reason,
  });

  factory ReferralCodeValidationResult.fromMap(Map<String, dynamic> map) {
    return ReferralCodeValidationResult(
      valid: map['valid'] as bool? ?? false,
      code: map['code'] as String?,
      referrerFirstName: map['referrerFirstName'] as String?,
      reason: map['reason'] as String?,
    );
  }

  final bool valid;
  final String? code;
  final String? referrerFirstName;
  final String? reason;

  @override
  List<Object?> get props => [valid, code, referrerFirstName, reason];
}
