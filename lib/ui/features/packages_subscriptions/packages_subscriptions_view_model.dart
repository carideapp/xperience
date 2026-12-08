import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

/// Steps in the subscription purchase or renewal payment lifecycle.
enum SubscriptionPaymentStep {
  checkout,
  initiation,
  processing,
  pending,
  successful,
  failed,
}

/// Manages package discovery, comparison, active subscription status,
/// subscription history, and live-only subscription payment flows.
class PackagesSubscriptionsViewModel extends ChangeNotifier {
  PackagesSubscriptionsViewModel({
    required this._repository,
    this._walletRepository,
  }) {
    _subscribe();
  }

  final PackageSubscriptionRepository _repository;
  final WalletRepository? _walletRepository;

  StreamSubscription<List<PackageConfig>>? _packagesSub;
  StreamSubscription<SubscriptionRecord?>? _activeSub;
  StreamSubscription<List<SubscriptionRecord>>? _historySub;
  StreamSubscription<WalletSummary?>? _walletSub;

  // Loading & error state
  bool _isLoadingPackages = true;
  bool _isLoadingSubscription = true;
  bool _isLoadingHistory = true;
  bool _isLoadingConfig = true;
  bool _isLoadingWalletSummary = false;
  AppException? _error;

  // Data
  List<PackageConfig> _packages = const [];
  SubscriptionRecord? _activeSubscription;
  List<SubscriptionRecord> _history = const [];
  PlatformConfig? _platformConfig;
  WalletSummary? _walletSummary;

  // Listing / filter state
  AppCurrency _selectedCurrency = AppCurrency.ngn;
  String _searchQuery = '';
  bool _onlyConfigured = false;

  // Checkout & payment state
  PackageConfig? _selectedPackage;
  String? _selectedPaymentMethod = 'wallet';
  bool _termsAccepted = false;
  String? _termsValidationError;
  bool _isRenewFlow = false;
  bool _isSubmitting = false;
  SubscriptionPaymentStep _paymentStep = SubscriptionPaymentStep.checkout;
  String? _paymentReference;
  String? _paymentUrl;
  AppException? _paymentError;
  SubscriptionRecord? _verifiedSubscription;
  InsufficientWalletBalanceDetails? _insufficientBalanceDetails;

  // Getters
  bool get isLoading =>
      _isLoadingPackages && _packages.isEmpty && _error == null;
  bool get isLoadingPackages => _isLoadingPackages;
  bool get isLoadingSubscription => _isLoadingSubscription;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isLoadingConfig => _isLoadingConfig;
  AppException? get error => _error;

  List<PackageConfig> get allPackages => _packages;
  SubscriptionRecord? get activeSubscription => _activeSubscription;
  List<SubscriptionRecord> get history => _history;
  PlatformConfig? get platformConfig => _platformConfig;
  WalletSummary? get walletSummary => _walletSummary;
  bool get isLoadingWalletSummary => _isLoadingWalletSummary;
  double? get availableWalletBalanceForSelectedCurrency =>
      _walletSummary?.availableFor(_selectedCurrency);
  InsufficientWalletBalanceDetails? get insufficientBalanceDetails =>
      _insufficientBalanceDetails;

  AppCurrency get selectedCurrency => _selectedCurrency;
  String get searchQuery => _searchQuery;
  bool get onlyConfigured => _onlyConfigured;
  bool get hasActiveFilters => _searchQuery.trim().isNotEmpty || _onlyConfigured;

  List<AppCurrency> get enabledCurrencies {
    final config = _platformConfig;
    if (config == null) return const [AppCurrency.ngn, AppCurrency.usd];
    final list = <AppCurrency>[
      if (config.ngnEnabled) AppCurrency.ngn,
      if (config.usdEnabled) AppCurrency.usd,
    ];
    return list.isEmpty ? const [AppCurrency.ngn] : list;
  }

  List<String> get enabledPaymentMethods =>
      _platformConfig?.enabledPaymentMethods ?? const [];

  bool get isPaymentServiceConfigured =>
      _platformConfig?.paymentProviderConfigured ?? false;

  List<PackageConfig> get availablePackages =>
      _packages.where((p) => p.isAvailable).toList();

  List<PackageConfig> get filteredPackages {
    final query = _searchQuery.trim().toLowerCase();
    return availablePackages.where((pkg) {
      if (_onlyConfigured && !pkg.isConfiguredFor(_selectedCurrency)) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchesName = pkg.name.toLowerCase().contains(query);
        final matchesRisk = pkg.riskClassification.toLowerCase().contains(query);
        final matchesApproach = pkg.tradingApproach.toLowerCase().contains(query);
        if (!matchesName && !matchesRisk && !matchesApproach) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  PackageConfig? get selectedPackage => _selectedPackage;
  String? get selectedPaymentMethod => _selectedPaymentMethod;
  bool get termsAccepted => _termsAccepted;
  String? get termsValidationError => _termsValidationError;
  bool get isRenewFlow => _isRenewFlow;
  bool get isSubmitting => _isSubmitting;
  SubscriptionPaymentStep get paymentStep => _paymentStep;
  String? get paymentReference => _paymentReference;
  String? get paymentUrl => _paymentUrl;
  AppException? get paymentError => _paymentError;
  SubscriptionRecord? get verifiedSubscription => _verifiedSubscription;

  bool get canProceedCheckout {
    final pkg = _selectedPackage;
    if (pkg == null) return false;
    if (!pkg.isConfiguredFor(_selectedCurrency)) return false;
    return _termsAccepted;
  }

  void _subscribe() {
    _isLoadingPackages = true;
    _isLoadingSubscription = true;
    _isLoadingHistory = true;
    _error = null;
    notifyListeners();

    _packagesSub?.cancel();
    _packagesSub = _repository.watchPackages().listen(
      (items) {
        _packages = items;
        _isLoadingPackages = false;
        _error = null;
        if (_selectedPackage != null) {
          final updated = items.where((p) => p.id == _selectedPackage!.id);
          if (updated.isNotEmpty) {
            _selectedPackage = updated.first;
          }
        }
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingPackages = false;
        _error = AppException.from(err);
        notifyListeners();
      },
    );

    _activeSub?.cancel();
    _activeSub = _repository.watchActiveSubscription().listen(
      (sub) {
        _activeSubscription = sub;
        _isLoadingSubscription = false;
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingSubscription = false;
        _error ??= AppException.from(err);
        notifyListeners();
      },
    );

    _historySub?.cancel();
    _historySub = _repository.watchSubscriptionHistory().listen(
      (items) {
        _history = items;
        _isLoadingHistory = false;
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingHistory = false;
        _error ??= AppException.from(err);
        notifyListeners();
      },
    );

    _walletSub?.cancel();
    if (_walletRepository != null) {
      _isLoadingWalletSummary = true;
      _walletSub = _walletRepository.watchWalletSummary().listen(
        (summary) {
          _walletSummary = summary;
          _isLoadingWalletSummary = false;
          notifyListeners();
        },
        onError: (_) {
          _isLoadingWalletSummary = false;
          notifyListeners();
        },
      );
    }

    loadPlatformConfig();
  }

  Future<void> loadPlatformConfig() async {
    _isLoadingConfig = true;
    notifyListeners();
    try {
      final config = await _repository.getPlatformConfig();
      _platformConfig = config;
      if (config != null) {
        if (!enabledCurrencies.contains(_selectedCurrency)) {
          _selectedCurrency = enabledCurrencies.first;
        }
      }
    } catch (err) {
      _error ??= AppException.from(err);
    } finally {
      _isLoadingConfig = false;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    _subscribe();
  }

  void setCurrency(AppCurrency currency) {
    if (_selectedCurrency == currency) return;
    _selectedCurrency = currency;
    _insufficientBalanceDetails = null;
    notifyListeners();
  }

  void clearInsufficientBalance() {
    if (_insufficientBalanceDetails == null) return;
    _insufficientBalanceDetails = null;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setOnlyConfigured(bool value) {
    if (_onlyConfigured == value) return;
    _onlyConfigured = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _onlyConfigured = false;
    notifyListeners();
  }

  /// Prepares the checkout state for a new subscription or renewal.
  void startCheckout(
    PackageConfig package, {
    bool isRenew = false,
  }) {
    _selectedPackage = package;
    _isRenewFlow = isRenew;
    _selectedPaymentMethod = 'wallet';
    _termsAccepted = false;
    _termsValidationError = null;
    _paymentError = null;
    _paymentReference = null;
    _paymentUrl = null;
    _verifiedSubscription = null;
    _insufficientBalanceDetails = null;
    _paymentStep = SubscriptionPaymentStep.checkout;
    notifyListeners();
  }

  /// Prepares renewal for the currently active/expired subscription's package.
  PackageConfig? resolvePackageForRenewal() {
    final sub = _activeSubscription;
    if (sub == null) return null;
    for (final pkg in _packages) {
      if (pkg.id == sub.packageId) return pkg;
    }
    return null;
  }

  void setPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  void setTermsAccepted(bool accepted) {
    _termsAccepted = accepted;
    if (accepted) {
      _termsValidationError = null;
    }
    notifyListeners();
  }

  /// Validates checkout terms and pays for the subscription from the user's wallet.
  Future<bool> initiatePayment() async {
    if (_isSubmitting) return false;

    _insufficientBalanceDetails = null;

    final pkg = _selectedPackage;
    if (pkg == null) {
      _paymentError = const AppException(
        kind: AppErrorKind.validation,
        message: 'Select a package before continuing.',
      );
      notifyListeners();
      return false;
    }

    final price = pkg.priceFor(_selectedCurrency);
    if (!pkg.isConfiguredFor(_selectedCurrency) || price == null) {
      _paymentError = const AppException(
        kind: AppErrorKind.unconfigured,
        message: 'Price not configured for the selected currency.',
      );
      notifyListeners();
      return false;
    }

    if (!_termsAccepted) {
      _termsValidationError =
          'Accept the terms and risk disclosure before continuing.';
      notifyListeners();
      return false;
    }

    if (_walletSummary != null) {
      final available = _walletSummary!.availableFor(_selectedCurrency);
      if (available + 0.0001 < price) {
        _insufficientBalanceDetails = InsufficientWalletBalanceDetails(
          currency: _selectedCurrency,
          requiredAmount: price,
          availableBalance: available,
        );
        notifyListeners();
        return false;
      }
    }

    _isSubmitting = true;
    _paymentError = null;
    _termsValidationError = null;
    notifyListeners();

    try {
      final result = await _repository.initiateSubscriptionPayment(
        packageId: pkg.id,
        currency: _selectedCurrency,
        paymentMethod: 'wallet',
      );
      _paymentReference = result.reference;
      _paymentUrl = result.paymentUrl;
      _verifiedSubscription = result.subscription;
      _paymentStep = SubscriptionPaymentStep.successful;
      return true;
    } on InsufficientWalletBalanceException catch (err) {
      _insufficientBalanceDetails = err.details;
      return false;
    } catch (err) {
      _paymentError = AppException.from(err);
      _paymentStep = SubscriptionPaymentStep.failed;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void markPaymentProcessing() {
    _paymentStep = SubscriptionPaymentStep.processing;
    _paymentError = null;
    notifyListeners();
  }

  /// Verifies payment server-side via the repository. Never trusts client redirect.
  Future<void> verifyPayment() async {
    final ref = _paymentReference;
    if (ref == null || ref.isEmpty || _isSubmitting) return;

    _isSubmitting = true;
    _paymentError = null;
    notifyListeners();

    try {
      final record = await _repository.verifySubscriptionPayment(ref);
      if (record == null ||
          record.status == SubscriptionStatus.pendingPayment) {
        _paymentStep = SubscriptionPaymentStep.pending;
      } else if (record.status == SubscriptionStatus.active ||
          record.status == SubscriptionStatus.expiringSoon) {
        _verifiedSubscription = record;
        _paymentStep = SubscriptionPaymentStep.successful;
      } else {
        _paymentStep = SubscriptionPaymentStep.failed;
      }
    } catch (err) {
      _paymentError = AppException.from(err);
      _paymentStep = SubscriptionPaymentStep.failed;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void resetToCheckout() {
    _paymentStep = SubscriptionPaymentStep.checkout;
    _paymentError = null;
    notifyListeners();
  }

  /// Calculates projected new expiry date for renewal review.
  DateTime? projectedRenewalExpiry(PackageConfig package) {
    final months = package.validityMonths;
    if (months == null) return null;
    final now = DateTime.now();
    final active = _activeSubscription;
    final base = (active != null && active.expiryDate.isAfter(now))
        ? active.expiryDate
        : now;
    return DateTime(base.year, base.month + months, base.day);
  }

  @override
  void dispose() {
    _packagesSub?.cancel();
    _activeSub?.cancel();
    _historySub?.cancel();
    _walletSub?.cancel();
    super.dispose();
  }
}
