import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseInvestmentRepository implements InvestmentRepository {
  FirebaseInvestmentRepository(this._firebase);

  final FirebaseService _firebase;

  InvestmentStatus _parseStatus(String? raw) {
    return InvestmentStatus.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => InvestmentStatus.active,
    );
  }

  InvestmentRecord _fromMap(String id, Map<String, dynamic> data) {
    return InvestmentRecord(
      id: id,
      reference: data['reference'] as String? ?? id,
      userId: data['userId'] as String? ?? '',
      packageId: data['packageId'] as String? ?? '',
      packageName: data['packageName'] as String? ?? '',
      currency: AppCurrency.fromCode(data['currency'] as String?),
      initialCapital: FirebaseService.parseDouble(data['initialCapital']),
      currentEquity: FirebaseService.parseDouble(data['currentEquity']),
      reportedProfitLoss:
          FirebaseService.parseDouble(data['reportedProfitLoss']),
      eligibleCapitalRemaining:
          FirebaseService.parseDouble(data['eligibleCapitalRemaining']),
      durationMonths:
          FirebaseService.parseOptionalInt(data['durationMonths']) ?? 0,
      startDate: FirebaseService.parseDateTime(data['startDate']),
      maturityDate: FirebaseService.parseDateTime(data['maturityDate']),
      status: _parseStatus(data['status'] as String?),
    );
  }

  @override
  Stream<List<InvestmentRecord>> watchInvestments() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('investments')
        .where('userId', isEqualTo: uid)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => _fromMap(d.id, d.data())).toList(),
        );
  }

  @override
  Stream<InvestmentRecord?> watchInvestmentById(String investmentId) {
    return _firebase.firestore
        .collection('investments')
        .doc(investmentId)
        .snapshots()
        .map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return _fromMap(snap.id, data);
    });
  }

  @override
  Future<InvestmentRecord> createInvestment({
    required String packageId,
    required AppCurrency currency,
    required double amount,
    required int durationMonths,
  }) async {
    final res = await _firebase.callFunction('createInvestment', {
      'packageId': packageId,
      'currency': currency.code,
      'amount': amount,
      'durationMonths': durationMonths,
    });
    final id = res['id'] as String?;
    if (id == null || id.isEmpty) {
      throw const AppException(
        kind: AppErrorKind.server,
        message: 'Investment created but record ID was missing.',
      );
    }
    final snap =
        await _firebase.firestore.collection('investments').doc(id).get();
    final data = snap.data();
    if (!snap.exists || data == null) {
      throw const AppException(
        kind: AppErrorKind.notFound,
        message: 'Unable to load newly created investment.',
      );
    }
    return _fromMap(snap.id, data);
  }
}
