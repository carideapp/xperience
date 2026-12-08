import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseWithdrawalRepository implements WithdrawalRepository {
  FirebaseWithdrawalRepository(this._firebase);

  final FirebaseService _firebase;

  WithdrawalStatus _parseStatus(String? raw) {
    return WithdrawalStatus.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => WithdrawalStatus.requested,
    );
  }

  WithdrawalType _parseType(String? raw) {
    return switch (raw) {
      'capital' => WithdrawalType.capital,
      'direct_referral' => WithdrawalType.directReferral,
      'profit_share' => WithdrawalType.profitShare,
      _ => WithdrawalType.profit,
    };
  }

  WithdrawalRecord _withdrawalFromMap(String id, Map<String, dynamic> data) {
    final timelineRaw = data['statusTimeline'];
    final timeline = timelineRaw is List
        ? timelineRaw.whereType<Map>().map((step) {
            return WithdrawalTimelineStep(
              status: step['status'] as String? ?? '',
              timestamp: FirebaseService.parseDateTime(step['timestamp']),
              note: step['note'] as String?,
            );
          }).toList()
        : const <WithdrawalTimelineStep>[];

    return WithdrawalRecord(
      id: id,
      reference: data['reference'] as String? ?? id,
      userId: data['userId'] as String? ?? '',
      type: _parseType(data['type'] as String?),
      currency: AppCurrency.fromCode(data['currency'] as String?),
      amount: FirebaseService.parseDouble(data['amount']),
      status: _parseStatus(data['status'] as String?),
      destinationSummary: data['destinationSummary'] as String? ?? '',
      bankAccountId: data['bankAccountId'] as String? ?? '',
      requestedAt: FirebaseService.parseDateTime(data['requestedAt']),
      investmentId: data['investmentId'] as String?,
      rejectionReason: data['rejectionReason'] as String?,
      paidAt: FirebaseService.parseOptionalDateTime(data['paidAt']),
      statusTimeline: timeline,
    );
  }

  BankAccount _bankFromMap(String id, Map<String, dynamic> data) {
    return BankAccount(
      id: id,
      bankCode: data['bankCode'] as String? ?? '',
      bankName: data['bankName'] as String? ?? '',
      accountNumber: data['accountNumber'] as String? ?? '',
      accountName: data['accountName'] as String? ?? '',
      currency: AppCurrency.fromCode(data['currency'] as String?),
      isDefault: data['isDefault'] as bool? ?? false,
      isVerified: data['isVerified'] as bool? ?? false,
    );
  }

  @override
  Future<WithdrawalWindowStatus> getWithdrawalWindowStatus() async {
    final res = await _firebase.callFunction('getWithdrawalWindowStatus');
    return WithdrawalWindowStatus(
      isConfigured: res['isConfigured'] as bool? ?? false,
      isOpen: res['isOpen'] as bool? ?? false,
      businessTimezone:
          res['businessTimezone'] as String? ?? 'Africa/Lagos',
      openTimeLabel: res['openTimeLabel'] as String?,
      closeTimeLabel: res['closeTimeLabel'] as String?,
      nextWindowOpensAt:
          FirebaseService.parseOptionalDateTime(res['nextWindowOpensAt']),
      minWithdrawalNgn:
          FirebaseService.parseOptionalDouble(res['minWithdrawalNgn']),
      minWithdrawalUsd:
          FirebaseService.parseOptionalDouble(res['minWithdrawalUsd']),
    );
  }

  @override
  Stream<List<WithdrawalRecord>> watchWithdrawals() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('withdrawals')
        .where('userId', isEqualTo: uid)
        .orderBy('requestedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => _withdrawalFromMap(d.id, d.data()))
              .toList(),
        );
  }

  @override
  Future<WithdrawalRecord?> getWithdrawalById(String id) async {
    try {
      final snap =
          await _firebase.firestore.collection('withdrawals').doc(id).get();
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return _withdrawalFromMap(snap.id, data);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<WithdrawalRecord> requestProfitWithdrawal({
    required AppCurrency currency,
    required double amount,
    required String bankAccountId,
    required String transactionPin,
  }) async {
    final res = await _firebase.callFunction('requestWithdrawal', {
      'type': 'profit',
      'currency': currency.code,
      'amount': amount,
      'bankAccountId': bankAccountId,
      'transactionPin': transactionPin,
    });
    final id = res['id'] as String?;
    if (id == null) {
      throw const AppException(
        kind: AppErrorKind.server,
        message: 'Withdrawal submitted but record ID was missing.',
      );
    }
    final record = await getWithdrawalById(id);
    if (record == null) {
      throw const AppException(
        kind: AppErrorKind.notFound,
        message: 'Unable to load withdrawal record.',
      );
    }
    return record;
  }

  @override
  Future<WithdrawalRecord> requestCapitalWithdrawal({
    required String investmentId,
    required double amount,
    required String bankAccountId,
    required String transactionPin,
  }) async {
    final res = await _firebase.callFunction('requestWithdrawal', {
      'type': 'capital',
      'investmentId': investmentId,
      'amount': amount,
      'bankAccountId': bankAccountId,
      'transactionPin': transactionPin,
    });
    final id = res['id'] as String?;
    if (id == null) {
      throw const AppException(
        kind: AppErrorKind.server,
        message: 'Withdrawal submitted but record ID was missing.',
      );
    }
    final record = await getWithdrawalById(id);
    if (record == null) {
      throw const AppException(
        kind: AppErrorKind.notFound,
        message: 'Unable to load withdrawal record.',
      );
    }
    return record;
  }

  @override
  Future<WithdrawalRecord> requestReferralWithdrawal({
    required WithdrawalType type,
    required AppCurrency currency,
    required double amount,
    required String bankAccountId,
    required String transactionPin,
  }) async {
    if (type != WithdrawalType.directReferral &&
        type != WithdrawalType.profitShare) {
      throw const AppException(
        kind: AppErrorKind.validation,
        message: 'Unsupported referral withdrawal type.',
      );
    }
    final typeCode = type == WithdrawalType.directReferral
        ? 'direct_referral'
        : 'profit_share';
    final res = await _firebase.callFunction('requestWithdrawal', {
      'type': typeCode,
      'currency': currency.code,
      'amount': amount,
      'bankAccountId': bankAccountId,
      'transactionPin': transactionPin,
    });
    final id = res['id'] as String?;
    if (id == null) {
      throw const AppException(
        kind: AppErrorKind.server,
        message: 'Withdrawal submitted but record ID was missing.',
      );
    }
    final record = await getWithdrawalById(id);
    if (record == null) {
      throw const AppException(
        kind: AppErrorKind.notFound,
        message: 'Unable to load withdrawal record.',
      );
    }
    return record;
  }

  @override
  Stream<List<BankAccount>> watchBankAccounts() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('bank_accounts')
        .where('userId', isEqualTo: uid)
        .orderBy('isDefault', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => _bankFromMap(d.id, d.data())).toList(),
        );
  }

  @override
  Future<List<BankDirectoryEntry>> listSupportedBanks({
    required AppCurrency currency,
  }) async {
    final res = await _firebase.callFunction('manageBankAccount', {
      'action': 'list_banks',
      'currency': currency.code,
    });
    final rawList = res['banks'];
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map>()
        .map((item) {
          final code = (item['code'] as String? ?? '').trim();
          final name = (item['name'] as String? ?? '').trim();
          if (code.isEmpty || name.isEmpty) return null;
          return BankDirectoryEntry(
            code: code,
            name: name,
            currency: currency,
          );
        })
        .whereType<BankDirectoryEntry>()
        .toList();
  }

  @override
  Future<String> verifyBankAccountName({
    required String bankCode,
    required String accountNumber,
  }) async {
    final res = await _firebase.callFunction('manageBankAccount', {
      'action': 'verify',
      'bankCode': bankCode.trim(),
      'accountNumber': accountNumber.trim(),
    });
    return res['accountName'] as String? ?? '';
  }

  @override
  Future<BankAccount> addBankAccount({
    required String bankCode,
    required String bankName,
    required String accountNumber,
    required String accountName,
    required AppCurrency currency,
    required bool setAsDefault,
  }) async {
    final res = await _firebase.callFunction('manageBankAccount', {
      'action': 'add',
      'bankCode': bankCode.trim(),
      'bankName': bankName.trim(),
      'accountNumber': accountNumber.trim(),
      'accountName': accountName.trim(),
      'currency': currency.code,
      'setAsDefault': setAsDefault,
    });
    final id = res['id'] as String? ?? '';
    return BankAccount(
      id: id,
      bankCode: bankCode.trim(),
      bankName: bankName.trim(),
      accountNumber: accountNumber.trim(),
      accountName: accountName.trim(),
      currency: currency,
      isDefault: res['isDefault'] as bool? ?? setAsDefault,
      isVerified: true,
    );
  }

  @override
  Future<void> setDefaultBankAccount(String bankAccountId) async {
    await _firebase.callFunction('manageBankAccount', {
      'action': 'set_default',
      'bankAccountId': bankAccountId,
    });
  }

  @override
  Future<void> removeBankAccount({
    required String bankAccountId,
    required String transactionPin,
  }) async {
    await _firebase.callFunction('manageBankAccount', {
      'action': 'remove',
      'bankAccountId': bankAccountId,
      'transactionPin': transactionPin,
    });
  }
}
