import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseSecurityKycRepository implements SecurityKycRepository {
  FirebaseSecurityKycRepository(this._firebase);

  final FirebaseService _firebase;

  @override
  Stream<SecurityOverview> watchSecurityOverview() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value(
        const SecurityOverview(
          mfaEnabled: false,
          passkeyCount: 0,
          unusedRecoveryCodesCount: 0,
          transactionPinEnabled: false,
          activeSessionsCount: 0,
          trustedDevicesCount: 0,
        ),
      );
    }
    return _firebase.firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) {
      final data = snap.data() ?? const <String, dynamic>{};
      final summary = data['securitySummary'];
      final map = summary is Map
          ? Map<String, dynamic>.from(summary)
          : const <String, dynamic>{};
      return SecurityOverview(
        mfaEnabled: map['mfaEnabled'] as bool? ?? false,
        passkeyCount: FirebaseService.parseOptionalInt(map['passkeyCount']) ?? 0,
        unusedRecoveryCodesCount:
            FirebaseService.parseOptionalInt(map['unusedRecoveryCodesCount']) ??
                0,
        transactionPinEnabled:
            map['transactionPinEnabled'] as bool? ?? false,
        activeSessionsCount:
            FirebaseService.parseOptionalInt(map['activeSessionsCount']) ?? 1,
        trustedDevicesCount:
            FirebaseService.parseOptionalInt(map['trustedDevicesCount']) ?? 0,
        lastPasswordChangedAt:
            FirebaseService.parseOptionalDateTime(map['lastPasswordChangedAt']),
      );
    });
  }

  @override
  Stream<List<ActiveSession>> watchActiveSessions() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('user_sessions')
        .where('userId', isEqualTo: uid)
        .orderBy('lastActiveAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map((doc) {
            final d = doc.data();
            return ActiveSession(
              id: doc.id,
              deviceName: d['deviceName'] as String? ?? 'Device',
              platform: d['platform'] as String? ?? '',
              lastActiveAt:
                  FirebaseService.parseDateTime(d['lastActiveAt']),
              isCurrent: d['isCurrent'] as bool? ?? false,
              ipAddressMasked: d['ipAddressMasked'] as String?,
              location: d['location'] as String?,
            );
          }).toList(),
        );
  }

  @override
  Stream<List<SecurityEvent>> watchSecurityEvents() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('security_events')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map((doc) {
            final d = doc.data();
            return SecurityEvent(
              id: doc.id,
              eventType: d['eventType'] as String? ?? '',
              description: d['description'] as String? ?? '',
              createdAt: FirebaseService.parseDateTime(d['createdAt']),
              deviceName: d['deviceName'] as String?,
              location: d['location'] as String?,
            );
          }).toList(),
        );
  }

  @override
  Stream<KycRecord> watchKycStatus() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value(const KycRecord(status: 'not_started'));
    }
    return _firebase.firestore
        .collection('kyc_records')
        .doc(uid)
        .snapshots()
        .map((snap) {
      final d = snap.data();
      if (!snap.exists || d == null) {
        return const KycRecord(status: 'not_started');
      }
      return KycRecord(
        status: d['status'] as String? ?? 'not_started',
        documentType: d['documentType'] as String?,
        submittedAt: FirebaseService.parseOptionalDateTime(d['submittedAt']),
        reviewedAt: FirebaseService.parseOptionalDateTime(d['reviewedAt']),
        rejectionReason: d['rejectionReason'] as String?,
      );
    });
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    await _firebase.callFunction('revokeSession', {'sessionId': sessionId});
  }

  @override
  Future<void> setOrChangeTransactionPin({
    String? currentPin,
    required String newPin,
  }) async {
    await _firebase.callFunction('manageTransactionPin', {
      'currentPin': ?currentPin,
      'newPin': newPin,
    });
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _firebase.auth.currentUser;
      final email = user?.email;
      if (user == null || email == null) {
        throw const AppException(
          kind: AppErrorKind.unauthenticated,
          message: 'Please sign in again to change your password.',
        );
      }
      final cred = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<({String secretKey, String otpAuthUri})> beginTotpEnrollment() async {
    final res = await _firebase.callFunction('enrollTotp', {'action': 'begin'});
    return (
      secretKey: res['secretKey'] as String? ?? '',
      otpAuthUri: res['otpAuthUri'] as String? ?? '',
    );
  }

  @override
  Future<List<String>> confirmTotpEnrollment(String code) async {
    final res = await _firebase.callFunction('enrollTotp', {
      'action': 'confirm',
      'code': code.trim(),
    });
    final raw = res['recoveryCodes'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  @override
  Future<void> disableTotp(String passwordOrCode) async {
    await _firebase.callFunction('disableTotp', {
      'code': passwordOrCode.trim(),
    });
  }

  @override
  Future<List<String>> regenerateRecoveryCodes() async {
    final res = await _firebase.callFunction('regenerateRecoveryCodes');
    final raw = res['recoveryCodes'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  @override
  Future<void> submitKyc({
    required String documentType,
    required String frontFilePath,
    String? backFilePath,
    String? selfiePath,
  }) async {
    try {
      final uid = _firebase.requireUid();
      final ts = DateTime.now().millisecondsSinceEpoch;

      Future<String> uploadFile(String localPath, String label) async {
        final file = File(localPath);
        if (!await file.exists()) {
          throw const AppException(
            kind: AppErrorKind.validation,
            message: 'Selected document file could not be found.',
          );
        }
        final storagePath = 'kyc_documents/$uid/${ts}_$label';
        await _firebase.storage.ref(storagePath).putFile(file);
        return storagePath;
      }

      final frontStoragePath = await uploadFile(frontFilePath, 'front');
      final backStoragePath = backFilePath != null && backFilePath.isNotEmpty
          ? await uploadFile(backFilePath, 'back')
          : null;
      final selfieStoragePath = selfiePath != null && selfiePath.isNotEmpty
          ? await uploadFile(selfiePath, 'selfie')
          : null;

      await _firebase.callFunction('submitKyc', {
        'documentType': documentType,
        'frontStoragePath': frontStoragePath,
        'backStoragePath': ?backStoragePath,
        'selfieStoragePath': ?selfieStoragePath,
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }
}
