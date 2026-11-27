// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/repositories/repositories.dart';

/// ViewModel managing post-auth security setup: biometric device unlock,
/// passkey enrollment/verification, and TOTP authenticator + recovery codes.
class AuthSecuritySetupViewModel extends ChangeNotifier {
  AuthSecuritySetupViewModel({
    required SecurityKycRepository securityKycRepository,
    LocalAuthentication? localAuth,
  })  : _securityKycRepository = securityKycRepository,
        _localAuth = localAuth ?? LocalAuthentication();

  final SecurityKycRepository _securityKycRepository;
  final LocalAuthentication _localAuth;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  AppException? _error;
  AppException? get error => _error;

  bool _biometricsAvailable = false;
  bool get biometricsAvailable => _biometricsAvailable;

  String? _totpSecretKey;
  String? get totpSecretKey => _totpSecretKey;

  String? _totpOtpAuthUri;
  String? get totpOtpAuthUri => _totpOtpAuthUri;

  List<String> _recoveryCodes = const [];
  List<String> get recoveryCodes => _recoveryCodes;

  DateTime? _passkeyAddedAt;
  DateTime? get passkeyAddedAt => _passkeyAddedAt;

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<bool> checkBiometricSupport() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      _biometricsAvailable = supported || canCheck;
      notifyListeners();
      return _biometricsAvailable;
    } catch (_) {
      _biometricsAvailable = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics({
    String reason = 'Authenticate to unlock your XperienceFx account',
  }) async {
    if (_isLoading) return false;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) {
        _error = const AppException(
          kind: AppErrorKind.unconfigured,
          message: 'Device authentication is not available on this device.',
        );
        return false;
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
      );
      if (!authenticated) {
        _error = const AppException(
          kind: AppErrorKind.validation,
          message: 'Device authentication was cancelled or did not succeed.',
        );
        return false;
      }
      _passkeyAddedAt = DateTime.now();
      return true;
    } catch (e) {
      _error = AppException.from(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> beginTotpEnrollment() async {
    return _runGuarded(() async {
      final result = await _securityKycRepository.beginTotpEnrollment();
      _totpSecretKey = result.secretKey;
      _totpOtpAuthUri = result.otpAuthUri;
    });
  }

  Future<bool> confirmTotpEnrollment(String code) async {
    return _runGuarded(() async {
      final codes = await _securityKycRepository.confirmTotpEnrollment(
        code.trim(),
      );
      _recoveryCodes = List.unmodifiable(codes);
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
}
