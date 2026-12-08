import 'package:cloud_functions/cloud_functions.dart';

import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebasePackageSubscriptionRepository
    implements PackageSubscriptionRepository {
  FirebasePackageSubscriptionRepository(this._firebase);

  final FirebaseService _firebase;

  PackageConfig _packageFromMap(String id, Map<String, dynamic> data) {
    final durationsRaw = data['availableDurationsMonths'];
    final benefitsRaw = data['benefits'];
    return PackageConfig(
      id: id,
      name: data['name'] as String? ?? id,
      description: data['description'] as String? ?? '',
      subscriptionPriceNgn:
          FirebaseService.parseOptionalDouble(data['subscriptionPriceNgn']),
      subscriptionPriceUsd:
          FirebaseService.parseOptionalDouble(data['subscriptionPriceUsd']),
      validityMonths: FirebaseService.parseOptionalInt(data['validityMonths']),
      indicativeMonthlyReturnMin: FirebaseService.parseOptionalDouble(
          data['indicativeMonthlyReturnMin']),
      indicativeMonthlyReturnMax: FirebaseService.parseOptionalDouble(
          data['indicativeMonthlyReturnMax']),
      riskClassification: data['riskClassification'] as String? ?? '',
      tradingApproach: data['tradingApproach'] as String? ?? '',
      availableDurationsMonths: durationsRaw is List
          ? durationsRaw.map((e) => (e as num).toInt()).toList()
          : const [],
      isAvailable: data['isAvailable'] as bool? ?? false,
      minInvestmentNgn:
          FirebaseService.parseOptionalDouble(data['minInvestmentNgn']),
      maxInvestmentNgn:
          FirebaseService.parseOptionalDouble(data['maxInvestmentNgn']),
      minInvestmentUsd:
          FirebaseService.parseOptionalDouble(data['minInvestmentUsd']),
      maxInvestmentUsd:
          FirebaseService.parseOptionalDouble(data['maxInvestmentUsd']),
      benefits: benefitsRaw is List
          ? benefitsRaw.map((e) => e.toString()).toList()
          : const [],
    );
  }

  SubscriptionStatus _parseSubStatus(String? status) {
    return switch (status) {
      'active' => SubscriptionStatus.active,
      'expiringSoon' || 'expiring_soon' => SubscriptionStatus.expiringSoon,
      'expired' => SubscriptionStatus.expired,
      'pendingPayment' || 'pending_payment' => SubscriptionStatus.pendingPayment,
      'cancelled' => SubscriptionStatus.cancelled,
      _ => SubscriptionStatus.expired,
    };
  }

  SubscriptionRecord _subFromMap(String id, Map<String, dynamic> data) {
    return SubscriptionRecord(
      id: id,
      userId: data['userId'] as String? ?? '',
      packageId: data['packageId'] as String? ?? '',
      packageName: data['packageName'] as String? ?? '',
      pricePaid: FirebaseService.parseDouble(data['pricePaid']),
      currency: AppCurrency.fromCode(data['currency'] as String?),
      validityMonths: FirebaseService.parseOptionalInt(data['validityMonths']) ?? 0,
      startDate: FirebaseService.parseDateTime(data['startDate']),
      expiryDate: FirebaseService.parseDateTime(data['expiryDate']),
      status: _parseSubStatus(data['status'] as String?),
      paymentReference: data['paymentReference'] as String?,
    );
  }

  @override
  Stream<List<PackageConfig>> watchPackages() {
    return _firebase.firestore.collection('packages').snapshots().map(
          (snap) => snap.docs
              .map((doc) => _packageFromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<SubscriptionRecord?> watchActiveSubscription() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _firebase.firestore
        .collection('subscriptions')
        .where('userId', isEqualTo: uid)
        .where('status', whereIn: ['active', 'expiringSoon'])
        .orderBy('expiryDate', descending: true)
        .limit(1)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      final doc = snap.docs.first;
      return _subFromMap(doc.id, doc.data());
    });
  }

  @override
  Stream<List<SubscriptionRecord>> watchSubscriptionHistory() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('subscriptions')
        .where('userId', isEqualTo: uid)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => _subFromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<PlatformConfig?> watchPlatformConfig() {
    return _firebase.firestore
        .collection('platform_settings')
        .doc('global')
        .snapshots()
        .map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return PlatformConfig.fromMap(data);
    });
  }

  @override
  Future<PlatformConfig?> getPlatformConfig() async {
    try {
      final snap = await _firebase.firestore
          .collection('platform_settings')
          .doc('global')
          .get();
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return PlatformConfig.fromMap(data);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<SubscriptionPaymentResult> initiateSubscriptionPayment({
    required String packageId,
    required AppCurrency currency,
    required String paymentMethod,
  }) async {
    try {
      final callable =
          _firebase.functions.httpsCallable('initiateSubscriptionPayment');
      final result = await callable.call<dynamic>({
        'packageId': packageId,
        'currency': currency.code,
        'paymentMethod': 'wallet',
      });
      final raw = result.data;
      final res = raw is Map
          ? Map<String, dynamic>.from(raw)
          : const <String, dynamic>{};
      final reference = (res['reference'] as String? ?? '').trim();
      final paymentUrl = (res['paymentUrl'] as String? ?? '').trim();
      final rawSub = res['subscription'];
      final SubscriptionRecord? subscription = rawSub is Map
          ? SubscriptionRecord.fromMap(
              Map<String, dynamic>.from(rawSub),
              fallbackId: reference,
            )
          : null;
      return SubscriptionPaymentResult(
        reference: reference,
        paymentUrl: paymentUrl,
        subscription: subscription,
      );
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      if (details is Map && details['code'] == 'INSUFFICIENT_WALLET_BALANCE') {
        final map = Map<String, dynamic>.from(details);
        final reqCurrency = map['currency'] != null
            ? AppCurrency.fromCode(map['currency'].toString())
            : currency;
        throw InsufficientWalletBalanceException(
          InsufficientWalletBalanceDetails(
            currency: reqCurrency,
            requiredAmount: FirebaseService.parseDouble(map['requiredAmount']),
            availableBalance:
                FirebaseService.parseDouble(map['availableBalance']),
          ),
          message: e.message ??
              'Insufficient wallet balance to complete this subscription.',
        );
      }
      throw AppException.from(e);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<SubscriptionRecord?> verifySubscriptionPayment(String reference) async {
    await _firebase.callFunction('verifyPaymentStatus', {
      'reference': reference,
    });
    final snap = await _firebase.firestore
        .collection('subscriptions')
        .doc(reference)
        .get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return _subFromMap(snap.id, data);
  }
}
