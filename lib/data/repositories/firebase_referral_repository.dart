import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseReferralRepository implements ReferralRepository {
  FirebaseReferralRepository(this._firebase);

  final FirebaseService _firebase;

  @override
  Future<ReferralCodeValidationResult> validateReferralCode(String code) async {
    final res = await _firebase.callFunction('validateReferralCode', {
      'code': code.trim().toUpperCase(),
    });
    return ReferralCodeValidationResult.fromMap(res);
  }

  @override
  Future<ReferralDashboardData> getReferralDashboard({
    int referralsLimit = 20,
    String? referralsCursor,
  }) async {
    final payload = <String, dynamic>{
      'referralsLimit': referralsLimit,
      if (referralsCursor != null && referralsCursor.trim().isNotEmpty)
        'referralsCursor': referralsCursor.trim(),
    };
    final res = await _firebase.callFunction('getReferralDashboard', payload);
    return ReferralDashboardData.fromMap(res);
  }
}
