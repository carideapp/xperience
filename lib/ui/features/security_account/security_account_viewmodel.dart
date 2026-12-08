import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

enum KycDocumentSide { front, back, selfie }

enum KycDocumentType {
  nationalId('national_id', 'National identity card', 'Front and back required', true),
  passport('passport', 'International passport', 'Photo information page', false),
  driversLicence('drivers_licence', 'Driver\'s licence', 'Front and back required', true);

  const KycDocumentType(
    this.id,
    this.label,
    this.subtitle,
    this.requiresBack,
  );

  final String id;
  final String label;
  final String subtitle;
  final bool requiresBack;

  static KycDocumentType fromId(String? id) {
    return KycDocumentType.values.firstWhere(
      (e) => e.id == id,
      orElse: () => KycDocumentType.nationalId,
    );
  }
}

class SecurityAccountViewModel extends ChangeNotifier {
  SecurityAccountViewModel({
    required SecurityKycRepository securityKycRepository,
    required AuthRepository authRepository,
    required UserRepository userRepository,
    ImagePicker? imagePicker,
    LocalAuthentication? localAuth,
  })  : _securityRepo = securityKycRepository,
        _authRepo = authRepository,
        _userRepo = userRepository,
        _imagePicker = imagePicker ?? ImagePicker(),
        _localAuth = localAuth ?? LocalAuthentication() {
    _subscribe();
  }

  final SecurityKycRepository _securityRepo;
  final AuthRepository _authRepo;
  final UserRepository _userRepo;
  final ImagePicker _imagePicker;
  final LocalAuthentication _localAuth;

  StreamSubscription<SecurityOverview>? _overviewSub;
  StreamSubscription<List<ActiveSession>>? _sessionsSub;
  StreamSubscription<List<SecurityEvent>>? _eventsSub;
  StreamSubscription<KycRecord>? _kycSub;
  StreamSubscription<UserProfile?>? _profileSub;

  SecurityOverview? _overview;
  List<ActiveSession> _sessions = const [];
  List<SecurityEvent> _events = const [];
  KycRecord? _kycRecord;
  UserProfile? _profile;

  bool _isLoadingOverview = true;
  bool _isLoadingSessions = true;
  bool _isLoadingEvents = true;
  bool _isLoadingKyc = true;

  AppException? _overviewError;
  AppException? _sessionsError;
  AppException? _eventsError;
  AppException? _kycError;

  bool _isSubmitting = false;
  AppException? _actionError;

  // TOTP enrollment & recovery codes state
  String? _totpSecretKey;
  String? _totpOtpAuthUri;
  List<String>? _latestRecoveryCodes;

  // Device biometric capability
  bool? _biometricSupported;
  bool _biometricUnlockEnabled = false;

  // KYC flow draft state
  String _kycFirstName = '';
  String _kycLastName = '';
  String _kycDateOfBirth = '';
  String _kycNationality = '';
  String _kycAddress = '';
  KycDocumentType _selectedDocumentType = KycDocumentType.nationalId;
  String? _frontFilePath;
  int? _frontFileSizeBytes;
  String? _backFilePath;
  int? _backFileSizeBytes;
  String? _selfieFilePath;

  SecurityOverview? get overview => _overview;
  List<ActiveSession> get sessions => _sessions;
  List<SecurityEvent> get events => _events;
  KycRecord? get kycRecord => _kycRecord;
  UserProfile? get profile => _profile;

  bool get isLoadingOverview => _isLoadingOverview;
  bool get isLoadingSessions => _isLoadingSessions;
  bool get isLoadingEvents => _isLoadingEvents;
  bool get isLoadingKyc => _isLoadingKyc;

  AppException? get overviewError => _overviewError;
  AppException? get sessionsError => _sessionsError;
  AppException? get eventsError => _eventsError;
  AppException? get kycError => _kycError;

  bool get isSubmitting => _isSubmitting;
  AppException? get actionError => _actionError;

  String? get totpSecretKey => _totpSecretKey;
  String? get totpOtpAuthUri => _totpOtpAuthUri;
  List<String>? get latestRecoveryCodes => _latestRecoveryCodes;

  bool? get biometricSupported => _biometricSupported;
  bool get biometricUnlockEnabled => _biometricUnlockEnabled;

  String get kycFirstName => _kycFirstName;
  String get kycLastName => _kycLastName;
  String get kycDateOfBirth => _kycDateOfBirth;
  String get kycNationality => _kycNationality;
  String get kycAddress => _kycAddress;
  KycDocumentType get selectedDocumentType => _selectedDocumentType;
  String? get frontFilePath => _frontFilePath;
  int? get frontFileSizeBytes => _frontFileSizeBytes;
  String? get backFilePath => _backFilePath;
  int? get backFileSizeBytes => _backFileSizeBytes;
  String? get selfieFilePath => _selfieFilePath;

  List<ActiveSession> get otherSessions =>
      _sessions.where((s) => !s.isCurrent).toList();

  ActiveSession? get currentSession {
    for (final s in _sessions) {
      if (s.isCurrent) return s;
    }
    return null;
  }

  void _subscribe() {
    _overviewSub?.cancel();
    _sessionsSub?.cancel();
    _eventsSub?.cancel();
    _kycSub?.cancel();
    _profileSub?.cancel();

    _isLoadingOverview = true;
    _isLoadingSessions = true;
    _isLoadingEvents = true;
    _isLoadingKyc = true;
    _overviewError = null;
    _sessionsError = null;
    _eventsError = null;
    _kycError = null;
    notifyListeners();

    _overviewSub = _securityRepo.watchSecurityOverview().listen(
      (data) {
        _overview = data;
        _isLoadingOverview = false;
        _overviewError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingOverview = false;
        _overviewError = AppException.from(error);
        notifyListeners();
      },
    );

    _sessionsSub = _securityRepo.watchActiveSessions().listen(
      (data) {
        _sessions = data;
        _isLoadingSessions = false;
        _sessionsError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingSessions = false;
        _sessionsError = AppException.from(error);
        notifyListeners();
      },
    );

    _eventsSub = _securityRepo.watchSecurityEvents().listen(
      (data) {
        _events = data;
        _isLoadingEvents = false;
        _eventsError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingEvents = false;
        _eventsError = AppException.from(error);
        notifyListeners();
      },
    );

    _kycSub = _securityRepo.watchKycStatus().listen(
      (data) {
        _kycRecord = data;
        _isLoadingKyc = false;
        _kycError = null;
        if (data.documentType != null) {
          _selectedDocumentType = KycDocumentType.fromId(data.documentType);
        }
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingKyc = false;
        _kycError = AppException.from(error);
        notifyListeners();
      },
    );

    _profileSub = _userRepo.watchProfile().listen(
      (user) {
        _profile = user;
        if (user != null) {
          if (_kycFirstName.isEmpty) _kycFirstName = user.firstName;
          if (_kycLastName.isEmpty) _kycLastName = user.lastName;
          if (_kycNationality.isEmpty) _kycNationality = user.country;
          if (_kycAddress.isEmpty && user.address != null) {
            _kycAddress = user.address!;
          }
        }
        notifyListeners();
      },
      onError: (_) {},
    );

    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      _biometricSupported = supported;
      notifyListeners();
    } catch (_) {
      _biometricSupported = false;
      notifyListeners();
    }
  }

  void retryAll() {
    _subscribe();
  }

  void clearActionError() {
    if (_actionError != null) {
      _actionError = null;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return _runAction(() async {
      await _securityRepo.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      await _authRepo.signOutOtherDevices();
    });
  }

  Future<bool> beginTotpEnrollment() async {
    return _runAction(() async {
      final result = await _securityRepo.beginTotpEnrollment();
      _totpSecretKey = result.secretKey;
      _totpOtpAuthUri = result.otpAuthUri;
    });
  }

  Future<bool> confirmTotpEnrollment(String code) async {
    return _runAction(() async {
      final codes = await _securityRepo.confirmTotpEnrollment(code);
      _latestRecoveryCodes = codes;
      _totpSecretKey = null;
      _totpOtpAuthUri = null;
    });
  }

  Future<bool> disableTotp(String passwordOrCode) async {
    return _runAction(() async {
      await _securityRepo.disableTotp(passwordOrCode);
      _latestRecoveryCodes = null;
    });
  }

  Future<bool> regenerateRecoveryCodes() async {
    return _runAction(() async {
      _latestRecoveryCodes = await _securityRepo.regenerateRecoveryCodes();
    });
  }

  Future<bool> setOrChangeTransactionPin({
    String? currentPin,
    required String newPin,
  }) async {
    return _runAction(() async {
      await _securityRepo.setOrChangeTransactionPin(
        currentPin: currentPin,
        newPin: newPin,
      );
    });
  }

  Future<bool> revokeSession(String sessionId) async {
    return _runAction(() async {
      await _securityRepo.revokeSession(sessionId);
    });
  }

  Future<bool> signOutOtherDevices() async {
    return _runAction(() async {
      await _authRepo.signOutOtherDevices();
    });
  }

  Future<bool> authenticateWithDeviceBiometrics({
    required String reason,
  }) async {
    _actionError = null;
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) {
        _actionError = const AppException(
          kind: AppErrorKind.unconfigured,
          message:
              'Device biometric or screen lock authentication is not available on this device.',
        );
        notifyListeners();
        return false;
      }
      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
      );
      if (authenticated) {
        _biometricUnlockEnabled = true;
        notifyListeners();
      }
      return authenticated;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled ||
          e.code == LocalAuthExceptionCode.userRequestedFallback) {
        notifyListeners();
        return false;
      }
      final message = switch (e.code) {
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noCredentialsSet =>
          'No screen lock or biometrics are set up on this device. Enable a PIN, pattern, or biometric lock in device settings and try again.',
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
          'Biometric hardware is currently unavailable on this device.',
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          'Too many failed attempts. Unlock your device with your passcode and try again later.',
        _ =>
          e.description ??
              'Device authentication could not be completed. Please try again.',
      };
      _actionError = AppException(
        kind: AppErrorKind.unconfigured,
        message: message,
      );
      notifyListeners();
      return false;
    } on PlatformException catch (e) {
      _actionError = AppException(
        kind: AppErrorKind.unconfigured,
        message: e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Device authentication is unavailable on this device.',
      );
      notifyListeners();
      return false;
    } catch (e) {
      _actionError = AppException.from(e);
      notifyListeners();
      return false;
    }
  }

  void setBiometricUnlockEnabled(bool enabled) {
    _biometricUnlockEnabled = enabled;
    notifyListeners();
  }

  void updateKycPersonalDetails({
    required String firstName,
    required String lastName,
    required String dateOfBirth,
    required String nationality,
    required String address,
  }) {
    _kycFirstName = firstName.trim();
    _kycLastName = lastName.trim();
    _kycDateOfBirth = dateOfBirth.trim();
    _kycNationality = nationality.trim();
    _kycAddress = address.trim();
    notifyListeners();
  }

  Future<bool> saveKycPersonalDetails({
    required String firstName,
    required String lastName,
    required String dateOfBirth,
    required String nationality,
    required String address,
  }) async {
    updateKycPersonalDetails(
      firstName: firstName,
      lastName: lastName,
      dateOfBirth: dateOfBirth,
      nationality: nationality,
      address: address,
    );
    return _runAction(() async {
      await _userRepo.updatePersonalInfo(
        firstName: _kycFirstName,
        lastName: _kycLastName,
        country: _kycNationality,
        address: _kycAddress,
      );
    });
  }

  void selectKycDocumentType(KycDocumentType type) {
    _selectedDocumentType = type;
    if (!type.requiresBack) {
      _backFilePath = null;
      _backFileSizeBytes = null;
    }
    notifyListeners();
  }

  Future<bool> pickKycDocument({
    required KycDocumentSide side,
    required ImageSource source,
  }) async {
    _actionError = null;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2048,
      );
      if (picked == null) return false;

      final file = File(picked.path);
      final sizeBytes = await file.length();
      // Reject files larger than 10 MB before upload.
      if (sizeBytes > 10 * 1024 * 1024) {
        _actionError = const AppException(
          kind: AppErrorKind.validation,
          message:
              'Selected file exceeds the maximum allowed size. Choose a smaller image.',
        );
        notifyListeners();
        return false;
      }

      switch (side) {
        case KycDocumentSide.front:
          _frontFilePath = picked.path;
          _frontFileSizeBytes = sizeBytes;
        case KycDocumentSide.back:
          _backFilePath = picked.path;
          _backFileSizeBytes = sizeBytes;
        case KycDocumentSide.selfie:
          _selfieFilePath = picked.path;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _actionError = AppException.from(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitKyc() async {
    if (_frontFilePath == null) {
      _actionError = const AppException(
        kind: AppErrorKind.validation,
        message: 'Upload the front of your identity document before submitting.',
      );
      notifyListeners();
      return false;
    }
    if (_selectedDocumentType.requiresBack && _backFilePath == null) {
      _actionError = const AppException(
        kind: AppErrorKind.validation,
        message: 'Upload the back of your identity document before submitting.',
      );
      notifyListeners();
      return false;
    }
    return _runAction(() async {
      await _securityRepo.submitKyc(
        documentType: _selectedDocumentType.id,
        frontFilePath: _frontFilePath!,
        backFilePath: _backFilePath,
        selfiePath: _selfieFilePath,
      );
    });
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();
    try {
      await action();
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isSubmitting = false;
      _actionError = AppException.from(e);
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _overviewSub?.cancel();
    _sessionsSub?.cancel();
    _eventsSub?.cancel();
    _kycSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
