import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseUserRepository implements UserRepository {
  FirebaseUserRepository(this._firebase);

  final FirebaseService _firebase;

  UserProfile _fromMap(String uid, Map<String, dynamic> data) {
    final prefsMap = data['notificationPreferences'];
    final prefs = prefsMap is Map
        ? NotificationPreferences(
            pushEnabled: prefsMap['pushEnabled'] as bool? ?? true,
            emailEnabled: prefsMap['emailEnabled'] as bool? ?? true,
            performanceAlerts: prefsMap['performanceAlerts'] as bool? ?? true,
            marketingEnabled: prefsMap['marketingEnabled'] as bool? ?? false,
          )
        : const NotificationPreferences();

    return UserProfile(
      uid: uid,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phoneNumber: data['phoneNumber'] as String? ?? '',
      country: data['country'] as String? ?? '',
      address: data['address'] as String?,
      emailVerified: data['emailVerified'] as bool? ?? false,
      phoneVerified: data['phoneVerified'] as bool? ?? false,
      kycStatus: data['kycStatus'] as String? ?? 'not_started',
      accountStatus: data['accountStatus'] as String? ?? 'active',
      createdAt: FirebaseService.parseDateTime(data['createdAt']),
      preferredLanguage: data['preferredLanguage'] as String? ?? 'en',
      notificationPreferences: prefs,
      referralCode: data['referralCode'] as String?,
      referredBy: data['referredBy'] as String?,
      referredByCode: data['referredByCode'] as String?,
      referredAt: FirebaseService.parseOptionalDateTime(data['referredAt']),
    );
  }

  @override
  Stream<UserProfile?> watchProfile() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _firebase.firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return _fromMap(snap.id, data);
    });
  }

  @override
  Future<UserProfile?> getProfile() async {
    try {
      final uid = _firebase.requireUid();
      final snap = await _firebase.firestore.collection('users').doc(uid).get();
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return _fromMap(snap.id, data);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> updatePersonalInfo({
    required String firstName,
    required String lastName,
    required String country,
    String? address,
  }) async {
    try {
      final uid = _firebase.requireUid();
      await _firebase.firestore.collection('users').doc(uid).update({
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'country': country.trim(),
        'address': address?.trim(),
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> updateNotificationPreferences(NotificationPreferences prefs) async {
    try {
      final uid = _firebase.requireUid();
      await _firebase.firestore.collection('users').doc(uid).update({
        'notificationPreferences': {
          'pushEnabled': prefs.pushEnabled,
          'emailEnabled': prefs.emailEnabled,
          'performanceAlerts': prefs.performanceAlerts,
          'marketingEnabled': prefs.marketingEnabled,
        },
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> updatePreferredLanguage(String languageCode) async {
    try {
      final uid = _firebase.requireUid();
      await _firebase.firestore.collection('users').doc(uid).update({
        'preferredLanguage': languageCode.trim(),
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> requestEmailChange(String newEmail) async {
    await _firebase.callFunction('requestEmailChange', {
      'newEmail': newEmail.trim(),
    });
  }

  @override
  Future<void> requestPhoneChange(String newPhone) async {
    await _firebase.callFunction('requestPhoneChange', {
      'newPhone': newPhone.trim(),
    });
  }

  @override
  Future<void> requestAccountClosure(String reason) async {
    await _firebase.callFunction('requestAccountClosure', {
      'reason': reason.trim(),
    });
  }

  @override
  Future<void> submitSupportRequest({
    required String subject,
    required String message,
  }) async {
    await _firebase.callFunction('submitSupportRequest', {
      'subject': subject.trim(),
      'message': message.trim(),
    });
  }
}
