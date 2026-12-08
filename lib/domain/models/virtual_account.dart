import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

DateTime? _parseOptionalDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim());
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
  return null;
}

String? _parseOptionalString(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

double _parseDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

/// Personal static NGN virtual account assigned to an authenticated user
/// for automatic wallet funding via bank transfer.
class VirtualAccount extends Equatable {
  const VirtualAccount({
    required this.userId,
    required this.accountNumber,
    required this.accountName,
    required this.bankName,
    this.bankCode,
    this.currency = 'NGN',
    this.accountType = 'static',
    required this.status,
    required this.reference,
    this.createdAt,
  });

  factory VirtualAccount.fromMap(
    Map<String, dynamic> data, {
    String? fallbackUserId,
  }) {
    final rawCurrency = _parseOptionalString(data['currency']);
    final rawAccountType = _parseOptionalString(data['accountType']);
    return VirtualAccount(
      userId:
          _parseOptionalString(data['userId']) ?? (fallbackUserId ?? '').trim(),
      accountNumber: (data['accountNumber'] as String? ?? '').trim(),
      accountName: (data['accountName'] as String? ?? '').trim(),
      bankName: (data['bankName'] as String? ?? '').trim(),
      bankCode: _parseOptionalString(data['bankCode']),
      currency: rawCurrency ?? 'NGN',
      accountType: rawAccountType ?? 'static',
      status: (data['status'] as String? ?? '').trim(),
      reference: _parseOptionalString(data['reference']) ??
          _parseOptionalString(data['flwReference']) ??
          '',
      createdAt: _parseOptionalDateTime(data['createdAt']),
    );
  }

  final String userId;
  final String accountNumber;
  final String accountName;
  final String bankName;
  final String? bankCode;
  final String currency;
  final String accountType;
  final String status;
  final String reference;
  final DateTime? createdAt;

  bool get isActive =>
      status.toLowerCase() == 'active' && accountNumber.trim().isNotEmpty;

  @override
  List<Object?> get props => [
        userId,
        accountNumber,
        accountName,
        bankName,
        bankCode,
        currency,
        accountType,
        status,
        reference,
        createdAt,
      ];
}

/// One-time dynamic bank transfer account instructions for a single NGN
/// deposit (does not require BVN).
class BankTransferInstructions extends Equatable {
  const BankTransferInstructions({
    required this.accountNumber,
    required this.accountName,
    required this.bankName,
    required this.amount,
    this.currency = 'NGN',
    required this.reference,
    this.expiresAt,
  });

  factory BankTransferInstructions.fromMap(
    Map<String, dynamic> data, {
    String? fallbackReference,
    double? fallbackAmount,
    String? fallbackCurrency,
  }) {
    final rawCurrency = _parseOptionalString(data['currency']) ??
        _parseOptionalString(fallbackCurrency);
    final rawReference = _parseOptionalString(data['reference']) ??
        _parseOptionalString(data['flwReference']) ??
        _parseOptionalString(fallbackReference) ??
        '';
    return BankTransferInstructions(
      accountNumber: (data['accountNumber'] as String? ?? '').trim(),
      accountName: (data['accountName'] as String? ?? '').trim(),
      bankName: (data['bankName'] as String? ?? '').trim(),
      amount: _parseDouble(data['amount'], fallback: fallbackAmount ?? 0.0),
      currency: rawCurrency ?? 'NGN',
      reference: rawReference,
      expiresAt: _parseOptionalDateTime(data['expiresAt']),
    );
  }

  final String accountNumber;
  final String accountName;
  final String bankName;
  final double amount;
  final String currency;
  final String reference;
  final DateTime? expiresAt;

  @override
  List<Object?> get props => [
        accountNumber,
        accountName,
        bankName,
        amount,
        currency,
        reference,
        expiresAt,
      ];
}
