import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/utils/app_error.dart';

/// Centralized Firebase SDK accessors and Firestore parsing helpers.
class FirebaseService {
  FirebaseService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
    FirebaseMessaging? messaging,
  })  : auth = auth ?? FirebaseAuth.instance,
        firestore = firestore ?? FirebaseFirestore.instance,
        functions = functions ?? FirebaseFunctions.instanceFor(region: 'us-central1'),
        storage = storage ?? FirebaseStorage.instance,
        messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final FirebaseFunctions functions;
  final FirebaseStorage storage;
  final FirebaseMessaging messaging;

  String requireUid() {
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      throw const AppException(
        kind: AppErrorKind.unauthenticated,
        message: 'Your session has expired. Please sign in again.',
        code: 'unauthenticated',
      );
    }
    return uid;
  }

  Future<Map<String, dynamic>> callFunction(
    String name, [
    Map<String, dynamic>? payload,
  ]) async {
    try {
      final callable = functions.httpsCallable(name);
      final result = await callable.call<dynamic>(payload ?? const <String, dynamic>{});
      final data = result.data;
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      return const <String, dynamic>{};
    } catch (e) {
      throw AppException.from(e);
    }
  }

  static DateTime parseDateTime(dynamic value, {DateTime? fallback}) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  static DateTime? parseOptionalDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static double? parseOptionalDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static double parseDouble(dynamic value, {double fallback = 0.0}) {
    return parseOptionalDouble(value) ?? fallback;
  }

  static int? parseOptionalInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}
