import '../../core/utils/app_error.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._firebase);

  final FirebaseService _firebase;

  @override
  Stream<String?> watchAuthUserId() {
    return _firebase.auth.authStateChanges().map((user) => user?.uid);
  }

  @override
  String? get currentUserId => _firebase.auth.currentUser?.uid;

  @override
  Future<void> signInWithEmailOrPhone({
    required String identifier,
    required String password,
    required bool rememberDevice,
  }) async {
    try {
      final trimmed = identifier.trim();
      if (!trimmed.contains('@')) {
        throw const AppException(
          kind: AppErrorKind.validation,
          message: 'Please sign in with your registered email address.',
        );
      }
      await _firebase.auth.signInWithEmailAndPassword(
        email: trimmed,
        password: password,
      );
      await _firebase.callFunction('bootstrapUserProfile');
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String country,
    required String password,
    String? referralCode,
  }) async {
    try {
      final cred = await _firebase.auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName('$firstName $lastName'.trim());
      final trimmedRef = referralCode?.trim() ?? '';
      await _firebase.callFunction('bootstrapUserProfile', {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phoneNumber': phoneNumber.trim(),
        'country': country.trim(),
        if (trimmedRef.isNotEmpty) 'referralCode': trimmedRef.toUpperCase(),
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    try {
      final user = _firebase.auth.currentUser;
      if (user == null) {
        throw const AppException(
          kind: AppErrorKind.unauthenticated,
          message: 'Please sign in to verify your email.',
        );
      }
      await _firebase.callFunction('sendEmailOtp', {
        if (user.email != null && user.email!.isNotEmpty) 'email': user.email,
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> verifyEmailOtp(String otpCode) async {
    try {
      await _firebase.callFunction('verifyEmailOtp', {
        'otpCode': otpCode.trim(),
      });
      await _firebase.auth.currentUser?.reload();
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<bool> checkEmailVerified() async {
    try {
      final user = _firebase.auth.currentUser;
      if (user == null) return false;
      await user.reload();
      return _firebase.auth.currentUser?.emailVerified ?? false;
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> sendPhoneOtp(String phoneNumber) async {
    await _firebase.callFunction('sendPhoneOtp', {
      'phoneNumber': phoneNumber.trim(),
    });
  }

  @override
  Future<void> verifyPhoneOtp(String otpCode) async {
    await _firebase.callFunction('verifyPhoneOtp', {
      'otpCode': otpCode.trim(),
    });
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _firebase.auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebase.auth.signOut();
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> signOutOtherDevices() async {
    await _firebase.callFunction('revokeSession', {'revokeAllOthers': true});
  }
}
