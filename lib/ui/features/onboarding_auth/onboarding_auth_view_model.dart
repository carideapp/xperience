// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

/// ViewModel managing onboarding, registration, sign-in, email/phone
/// verification, and password recovery flows.
class OnboardingAuthViewModel extends ChangeNotifier {
  OnboardingAuthViewModel({
    required AuthRepository authRepository,
    UserRepository? userRepository,
    ReferralRepository? referralRepository,
  })  : _authRepository = authRepository,
        _userRepository = userRepository,
        _referralRepository = referralRepository;

  final AuthRepository _authRepository;
  final UserRepository? _userRepository;
  final ReferralRepository? _referralRepository;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  AppException? _error;
  AppException? get error => _error;

  String? _pendingEmail;
  String? get pendingEmail => _pendingEmail;

  String? _pendingPhone;
  String? get pendingPhone => _pendingPhone;

  String? _resetEmail;
  String? get resetEmail => _resetEmail;

  String? _resetCode;
  String? get resetCode => _resetCode;

  String? _newPasswordDraft;
  String? get newPasswordDraft => _newPasswordDraft;

  int _resendCooldownSeconds = 0;
  int get resendCooldownSeconds => _resendCooldownSeconds;
  bool get canResend => _resendCooldownSeconds == 0 && !_isLoading;

  int _codeExpirySeconds = 300;
  int get codeExpirySeconds => _codeExpirySeconds;

  Timer? _cooldownTimer;
  Timer? _expiryTimer;

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String identifier,
    required String password,
    required bool rememberDevice,
  }) async {
    return _runGuarded(() async {
      await _authRepository.signInWithEmailOrPhone(
        identifier: identifier.trim(),
        password: password,
        rememberDevice: rememberDevice,
      );
    });
  }

  Future<bool> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String country,
    required String password,
    String? referralCode,
  }) async {
    return _runGuarded(() async {
      final trimmedEmail = email.trim();
      final trimmedPhone = phoneNumber.trim();
      final trimmedRef = referralCode?.trim();
      await _authRepository.register(
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: trimmedEmail,
        phoneNumber: trimmedPhone,
        country: country.trim(),
        password: password,
        referralCode:
            (trimmedRef != null && trimmedRef.isNotEmpty) ? trimmedRef : null,
      );
      _pendingEmail = trimmedEmail;
      _pendingPhone = trimmedPhone;
      await _authRepository.sendEmailVerification();
      _startResendCooldown();
      _startCodeExpiry(600);
    });
  }

  Future<ReferralCodeValidationResult> validateReferralCode(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) {
      return const ReferralCodeValidationResult(valid: true);
    }
    final repo = _referralRepository;
    if (repo == null) {
      return const ReferralCodeValidationResult(
        valid: false,
        reason: 'Referral validation is currently unavailable.',
      );
    }
    try {
      return await repo.validateReferralCode(trimmed);
    } catch (e) {
      final err = AppException.from(e);
      return ReferralCodeValidationResult(
        valid: false,
        reason: err.message,
      );
    }
  }

  Future<bool> sendEmailVerification() async {
    return _runGuarded(() async {
      await _authRepository.sendEmailVerification();
      _startResendCooldown();
      _startCodeExpiry(600);
    });
  }

  Future<bool> verifyEmailOtp(String otpCode) async {
    return _runGuarded(() async {
      await _authRepository.verifyEmailOtp(otpCode.trim());
    });
  }

  Future<bool> checkEmailVerified() async {
    bool verified = false;
    await _runGuarded(() async {
      verified = await _authRepository.checkEmailVerified();
      if (!verified) {
        throw const AppException(
          kind: AppErrorKind.validation,
          message:
              'Your email is not verified yet. Please check your inbox and try again.',
        );
      }
    });
    return verified;
  }

  Future<bool> updatePendingEmail(String newEmail) async {
    return _runGuarded(() async {
      final trimmed = newEmail.trim();
      if (_userRepository != null) {
        await _userRepository.requestEmailChange(trimmed);
      }
      _pendingEmail = trimmed;
      await _authRepository.sendEmailVerification();
      _startResendCooldown();
      _startCodeExpiry();
    });
  }

  Future<bool> sendPhoneOtp(String phoneNumber) async {
    return _runGuarded(() async {
      final trimmed = phoneNumber.trim();
      await _authRepository.sendPhoneOtp(trimmed);
      _pendingPhone = trimmed;
      _startResendCooldown();
      _startCodeExpiry();
    });
  }

  Future<bool> verifyPhoneOtp(String otpCode) async {
    return _runGuarded(() async {
      await _authRepository.verifyPhoneOtp(otpCode.trim());
    });
  }

  Future<bool> updatePendingPhone(String newPhone) async {
    return _runGuarded(() async {
      final trimmed = newPhone.trim();
      if (_userRepository != null) {
        await _userRepository.requestPhoneChange(trimmed);
      }
      await _authRepository.sendPhoneOtp(trimmed);
      _pendingPhone = trimmed;
      _startResendCooldown();
      _startCodeExpiry();
    });
  }

  Future<bool> sendPasswordReset(String email) async {
    return _runGuarded(() async {
      final trimmed = email.trim();
      await _authRepository.sendPasswordReset(trimmed);
      _resetEmail = trimmed;
      _startResendCooldown();
      _startCodeExpiry();
    });
  }

  void setResetCode(String code) {
    _resetCode = code.trim();
    notifyListeners();
  }

  void setNewPasswordDraft(String password) {
    _newPasswordDraft = password;
    notifyListeners();
  }

  Future<bool> signOut() async {
    return _runGuarded(() async {
      await _authRepository.signOut();
    });
  }

  Future<bool> _runGuarded(Future<void> Function() action) async {
    if (_isLoading) return false;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (e) {
      _error = AppException.from(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _startResendCooldown([int seconds = 30]) {
    _cooldownTimer?.cancel();
    _resendCooldownSeconds = seconds;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCooldownSeconds <= 1) {
        _resendCooldownSeconds = 0;
        timer.cancel();
      } else {
        _resendCooldownSeconds -= 1;
      }
      notifyListeners();
    });
  }

  void _startCodeExpiry([int seconds = 300]) {
    _expiryTimer?.cancel();
    _codeExpirySeconds = seconds;
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_codeExpirySeconds <= 1) {
        _codeExpirySeconds = 0;
        timer.cancel();
      } else {
        _codeExpirySeconds -= 1;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _expiryTimer?.cancel();
    super.dispose();
  }
}
