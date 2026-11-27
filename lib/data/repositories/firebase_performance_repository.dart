import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebasePerformanceRepository implements PerformanceRepository {
  FirebasePerformanceRepository(this._firebase);

  final FirebaseService _firebase;

  PerformanceRecord _fromInvestorPerfMap(
      String id, Map<String, dynamic> data) {
    return PerformanceRecord(
      id: id,
      tradingDate: FirebaseService.parseDateTime(data['tradingDate']),
      packageId: data['packageId'] as String? ?? '',
      packageName: data['packageName'] as String? ?? '',
      dailyPercentage: FirebaseService.parseDouble(data['dailyPercentage']),
      status: data['status'] as String? ?? 'approved',
      investmentId: data['investmentId'] as String?,
      investmentReference: data['investmentReference'] as String?,
      investmentImpactAmount:
          FirebaseService.parseOptionalDouble(data['investmentImpactAmount']),
      currency: data['currency'] != null
          ? AppCurrency.fromCode(data['currency'] as String?)
          : null,
      notes: data['notes'] as String?,
    );
  }

  PerformanceRecord _fromGlobalPerfMap(String id, Map<String, dynamic> data) {
    return PerformanceRecord(
      id: id,
      tradingDate: FirebaseService.parseDateTime(data['tradingDate']),
      packageId: data['packageId'] as String? ?? '',
      packageName: data['packageName'] as String? ?? '',
      dailyPercentage: FirebaseService.parseDouble(data['dailyPercentage']),
      status: data['status'] as String? ?? 'approved',
      notes: data['notes'] as String?,
    );
  }

  @override
  Stream<List<PerformanceRecord>> watchPerformanceHistory({
    String? packageId,
    String? investmentId,
  }) {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);

    if (investmentId != null && investmentId.isNotEmpty) {
      return _firebase.firestore
          .collection('investor_performance')
          .where('userId', isEqualTo: uid)
          .where('investmentId', isEqualTo: investmentId)
          .orderBy('tradingDate', descending: true)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => _fromInvestorPerfMap(d.id, d.data()))
              .toList());
    }

    Query<Map<String, dynamic>> query = _firebase.firestore
        .collection('performance_records')
        .where('status', whereIn: ['approved', 'revised']);

    if (packageId != null && packageId.isNotEmpty) {
      query = query.where('packageId', isEqualTo: packageId);
    }

    return query
        .orderBy('tradingDate', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => _fromGlobalPerfMap(d.id, d.data())).toList());
  }

  @override
  Future<PerformanceRecord?> getPerformanceById(String id) async {
    try {
      final invSnap = await _firebase.firestore
          .collection('investor_performance')
          .doc(id)
          .get();
      if (invSnap.exists && invSnap.data() != null) {
        return _fromInvestorPerfMap(invSnap.id, invSnap.data()!);
      }

      final globalSnap = await _firebase.firestore
          .collection('performance_records')
          .doc(id)
          .get();
      if (globalSnap.exists && globalSnap.data() != null) {
        return _fromGlobalPerfMap(globalSnap.id, globalSnap.data()!);
      }
      return null;
    } catch (e) {
      throw AppException.from(e);
    }
  }
}
