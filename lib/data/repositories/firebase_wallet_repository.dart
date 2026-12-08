import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseWalletRepository implements WalletRepository {
  FirebaseWalletRepository(this._firebase);

  final FirebaseService _firebase;

  WalletSummary _walletFromMap(String uid, Map<String, dynamic> data) {
    return WalletSummary(
      userId: uid,
      availableNgn: FirebaseService.parseDouble(data['availableNgn']),
      availableUsd: FirebaseService.parseDouble(data['availableUsd']),
      allocatedCapitalNgn:
          FirebaseService.parseDouble(data['allocatedCapitalNgn']),
      allocatedCapitalUsd:
          FirebaseService.parseDouble(data['allocatedCapitalUsd']),
      currentEquityNgn: FirebaseService.parseDouble(data['currentEquityNgn']),
      currentEquityUsd: FirebaseService.parseDouble(data['currentEquityUsd']),
      reportedProfitLossNgn:
          FirebaseService.parseDouble(data['reportedProfitLossNgn']),
      reportedProfitLossUsd:
          FirebaseService.parseDouble(data['reportedProfitLossUsd']),
      eligibleProfitNgn: FirebaseService.parseDouble(data['eligibleProfitNgn']),
      eligibleProfitUsd: FirebaseService.parseDouble(data['eligibleProfitUsd']),
      pendingDepositsNgn:
          FirebaseService.parseDouble(data['pendingDepositsNgn']),
      pendingDepositsUsd:
          FirebaseService.parseDouble(data['pendingDepositsUsd']),
      pendingWithdrawalsNgn:
          FirebaseService.parseDouble(data['pendingWithdrawalsNgn']),
      pendingWithdrawalsUsd:
          FirebaseService.parseDouble(data['pendingWithdrawalsUsd']),
    );
  }

  TransactionType _parseType(String? raw) {
    return TransactionType.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => TransactionType.manualAdjustment,
    );
  }

  TransactionStatus _parseStatus(String? raw) {
    return TransactionStatus.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => TransactionStatus.pending,
    );
  }

  WalletTransaction _txFromMap(String id, Map<String, dynamic> data) {
    return WalletTransaction(
      id: id,
      userId: data['userId'] as String? ?? '',
      reference: data['reference'] as String? ?? id,
      type: _parseType(data['type'] as String?),
      currency: AppCurrency.fromCode(data['currency'] as String?),
      amount: FirebaseService.parseDouble(data['amount']),
      status: _parseStatus(data['status'] as String?),
      createdAt: FirebaseService.parseDateTime(data['createdAt']),
      description: data['description'] as String? ?? '',
      paymentProvider: data['paymentProvider'] as String?,
      paymentMethod: data['paymentMethod'] as String?,
      relatedEntityId: data['relatedEntityId'] as String?,
      relatedEntityLabel: data['relatedEntityLabel'] as String?,
    );
  }

  @override
  Stream<WalletSummary?> watchWalletSummary() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _firebase.firestore
        .collection('wallets')
        .doc(uid)
        .snapshots()
        .map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return _walletFromMap(snap.id, data);
    });
  }

  @override
  Stream<VirtualAccount?> watchVirtualAccount() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _firebase.firestore
        .collection('virtual_accounts')
        .doc(uid)
        .snapshots()
        .map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return VirtualAccount.fromMap(data, fallbackUserId: snap.id);
    });
  }

  @override
  Future<VirtualAccount> generateVirtualAccount({required String bvn}) async {
    final res = await _firebase.callFunction('generateVirtualAccount', {
      'bvn': bvn.trim(),
    });
    final payload = res['virtualAccount'] is Map
        ? Map<String, dynamic>.from(res['virtualAccount'] as Map)
        : res;
    final account = VirtualAccount.fromMap(
      payload,
      fallbackUserId: _firebase.auth.currentUser?.uid,
    );
    if (account.accountNumber.isEmpty) {
      throw const AppException(
        kind: AppErrorKind.server,
        message: 'Unable to retrieve your virtual account details. Please try again.',
      );
    }
    return account;
  }

  @override
  Stream<List<WalletTransaction>> watchTransactions({
    AppCurrency? currency,
    TransactionType? type,
    TransactionStatus? status,
  }) {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);

    Query<Map<String, dynamic>> query = _firebase.firestore
        .collection('wallet_transactions')
        .where('userId', isEqualTo: uid);

    if (currency != null) {
      query = query.where('currency', isEqualTo: currency.code);
    }
    if (type != null) {
      query = query.where('type', isEqualTo: type.name);
    }
    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => _txFromMap(d.id, d.data())).toList());
  }

  @override
  Future<WalletTransaction?> getTransactionById(String id) async {
    try {
      final snap = await _firebase.firestore
          .collection('wallet_transactions')
          .doc(id)
          .get();
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return _txFromMap(snap.id, data);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<DepositInitiationResult> initiateDeposit({
    required AppCurrency currency,
    required double amount,
    required String paymentMethod,
  }) async {
    final res = await _firebase.callFunction('initiateDepositPayment', {
      'currency': currency.code,
      'amount': amount,
      'paymentMethod': paymentMethod,
    });
    final paymentUrl = (res['paymentUrl'] as String? ?? '').trim();
    final reference = (res['reference'] as String? ?? '').trim();
    final rawBankTransfer = res['bankTransfer'];
    final BankTransferInstructions? bankTransfer = rawBankTransfer is Map
        ? BankTransferInstructions.fromMap(
            Map<String, dynamic>.from(rawBankTransfer),
            fallbackReference: reference,
            fallbackAmount: amount,
            fallbackCurrency: currency.code,
          )
        : null;

    if (bankTransfer != null) {
      if (bankTransfer.accountNumber.isEmpty) {
        throw const AppException(
          kind: AppErrorKind.server,
          message:
              'Unable to retrieve bank transfer account details. Please try again.',
        );
      }
    } else if (paymentUrl.isEmpty) {
      throw const AppException(
        kind: AppErrorKind.server,
        message: 'Unable to open the payment page. Please try again.',
      );
    }

    return DepositInitiationResult(
      paymentUrl: paymentUrl,
      reference: reference,
      bankTransfer: bankTransfer,
    );
  }

  @override
  Future<WalletTransaction?> verifyDeposit(String reference) async {
    await _firebase.callFunction('verifyPaymentStatus', {
      'reference': reference,
    });
    return getTransactionById(reference);
  }
}
