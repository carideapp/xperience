import 'dart:async';
import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Categorised application errors for consistent UI state rendering.
enum AppErrorKind {
  network,
  timeout,
  permissionDenied,
  unauthenticated,
  notFound,
  unconfigured,
  validation,
  server,
  unknown,
}

class AppException implements Exception {
  const AppException({
    required this.kind,
    required this.message,
    this.code,
  });

  final AppErrorKind kind;
  final String message;
  final String? code;

  @override
  String toString() => 'AppException($kind, $code): $message';

  factory AppException.from(Object error) {
    if (error is AppException) return error;

    if (error is SocketException) {
      return const AppException(
        kind: AppErrorKind.network,
        message: 'No internet connection. Check your network and try again.',
      );
    }

    if (error is TimeoutException) {
      return const AppException(
        kind: AppErrorKind.timeout,
        message: 'The request timed out. Please try again.',
      );
    }

    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'network-request-failed' => const AppException(
            kind: AppErrorKind.network,
            message: 'No internet connection. Check your network and try again.',
            code: 'network-request-failed',
          ),
        'user-not-found' || 'wrong-password' || 'invalid-credential' =>
          const AppException(
            kind: AppErrorKind.validation,
            message: 'Invalid email or password.',
            code: 'invalid-credential',
          ),
        'email-already-in-use' => const AppException(
            kind: AppErrorKind.validation,
            message: 'An account with this email already exists.',
            code: 'email-already-in-use',
          ),
        'too-many-requests' => const AppException(
            kind: AppErrorKind.validation,
            message: 'Too many attempts. Please wait a moment and try again.',
            code: 'too-many-requests',
          ),
        'requires-recent-login' => const AppException(
            kind: AppErrorKind.unauthenticated,
            message: 'Please sign in again to complete this action.',
            code: 'requires-recent-login',
          ),
        _ => AppException(
            kind: AppErrorKind.unknown,
            message: error.message ?? 'Authentication failed. Please try again.',
            code: error.code,
          ),
      };
    }

    if (error is FirebaseFunctionsException) {
      final code = error.code;
      if (code == 'permission-denied') {
        return const AppException(
          kind: AppErrorKind.permissionDenied,
          message: 'You do not have permission to perform this action.',
          code: 'permission-denied',
        );
      }
      if (code == 'unauthenticated') {
        return const AppException(
          kind: AppErrorKind.unauthenticated,
          message: 'Your session has expired. Please sign in again.',
          code: 'unauthenticated',
        );
      }
      if (code == 'failed-precondition') {
        final msg = error.message ?? 'This feature is currently unavailable.';
        final isUnconfigured = msg.toLowerCase().contains('not configured');
        return AppException(
          kind: isUnconfigured
              ? AppErrorKind.unconfigured
              : AppErrorKind.validation,
          message: msg,
          code: code,
        );
      }
      if (code == 'invalid-argument') {
        return AppException(
          kind: AppErrorKind.validation,
          message: error.message ?? 'Please check your input and try again.',
          code: code,
        );
      }
      if (code == 'unavailable' || code == 'deadline-exceeded') {
        return const AppException(
          kind: AppErrorKind.network,
          message: 'Service temporarily unavailable. Please try again.',
          code: 'unavailable',
        );
      }
      return AppException(
        kind: AppErrorKind.server,
        message: error.message ?? 'Something went wrong on the server.',
        code: code,
      );
    }

    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return const AppException(
          kind: AppErrorKind.permissionDenied,
          message: 'You do not have access to this information.',
          code: 'permission-denied',
        );
      }
      if (error.code == 'unavailable') {
        return const AppException(
          kind: AppErrorKind.network,
          message: 'Unable to reach the server. Please check your connection.',
          code: 'unavailable',
        );
      }
      return AppException(
        kind: AppErrorKind.server,
        message: 'Unable to retrieve your information. Please try again.',
        code: error.code,
      );
    }

    return const AppException(
      kind: AppErrorKind.unknown,
      message: 'An unexpected error occurred. Please try again.',
    );
  }
}
