// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

enum InvestmentsTab { active, matured, history }

enum ChartTimeframe { oneMonth, threeMonths, all }

enum CreateInvestmentStep {
  packageSelection,
  amountEntry,
  durationSelection,
  review,
  confirm,
  pendingAllocation,
  allocationConfirmed,
  allocationFailed,
}

class InvestmentsViewModel extends ChangeNotifier {
  InvestmentsViewModel({
    required InvestmentRepository investmentRepository,
    required PackageSubscriptionRepository packageSubscriptionRepository,
    required WalletRepository walletRepository,
    required PerformanceRepository performanceRepository,
  })  : _investmentRepository = investmentRepository,
        _packageSubscriptionRepository = packageSubscriptionRepository,
        _walletRepository = walletRepository,
        _performanceRepository = performanceRepository {
    _subscribe();
  }

  final InvestmentRepository _investmentRepository;
  final PackageSubscriptionRepository _packageSubscriptionRepository;
  final WalletRepository _walletRepository;
  final PerformanceRepository _performanceRepository;

  StreamSubscription<List<InvestmentRecord>>? _investmentsSub;
  StreamSubscription<List<PackageConfig>>? _packagesSub;
  StreamSubscription<SubscriptionRecord?>? _subscriptionSub;
  StreamSubscription<WalletSummary?>? _walletSub;

  // Overview state
  bool _isLoading = true;
  AppException? _error;
  List<InvestmentRecord> _investments = const [];
  List<PackageConfig> _packages = const [];
  SubscriptionRecord? _activeSubscription;
  WalletSummary? _walletSummary;

  InvestmentsTab _selectedTab = InvestmentsTab.active;
  AppCurrency _selectedCurrency = AppCurrency.ngn;

  // History filters
  InvestmentStatus? _statusFilter;
  String? _packageFilterId;
  DateTime? _startDateFilter;
  DateTime? _endDateFilter;

  // Create Investment flow state
  CreateInvestmentStep _createStep = CreateInvestmentStep.packageSelection;
  PackageConfig? _selectedPackage;
  String _amountInput = '';
  String? _amountValidationError;
  int? _selectedDurationMonths;
  bool _riskAcknowledged = false;
  bool _isSubmitting = false;
  AppException? _submissionError;
  InvestmentRecord? _createdInvestment;

  // Public getters
  bool get isLoading => _isLoading;
  AppException? get error => _error;
  List<InvestmentRecord> get allInvestments => _investments;
  List<PackageConfig> get packages => _packages;
  SubscriptionRecord? get activeSubscription => _activeSubscription;
  WalletSummary? get walletSummary => _walletSummary;
  InvestmentsTab get selectedTab => _selectedTab;
  AppCurrency get selectedCurrency => _selectedCurrency;

  InvestmentStatus? get statusFilter => _statusFilter;
  String? get packageFilterId => _packageFilterId;
  DateTime? get startDateFilter => _startDateFilter;
  DateTime? get endDateFilter => _endDateFilter;
  bool get hasActiveFilters =>
      _statusFilter != null ||
      _packageFilterId != null ||
      _startDateFilter != null ||
      _endDateFilter != null;

  bool get hasActiveSubscription =>
      _activeSubscription != null &&
      _activeSubscription!.isActive &&
      _activeSubscription!.remainingFullMonths > 0;

  List<InvestmentRecord> get currencyInvestments =>
      _investments.where((i) => i.currency == _selectedCurrency).toList();

  List<InvestmentRecord> get activeInvestments => currencyInvestments
      .where((i) =>
          i.status == InvestmentStatus.active ||
          i.status == InvestmentStatus.pending)
      .toList();

  List<InvestmentRecord> get maturedInvestments => currencyInvestments
      .where((i) =>
          i.status == InvestmentStatus.matured ||
          i.status == InvestmentStatus.partiallyWithdrawn ||
          i.status == InvestmentStatus.withdrawalRequested)
      .toList();

  List<InvestmentRecord> get filteredHistoryInvestments {
    return currencyInvestments.where((inv) {
      if (_statusFilter != null && inv.status != _statusFilter) return false;
      if (_packageFilterId != null && inv.packageId != _packageFilterId) {
        return false;
      }
      if (_startDateFilter != null &&
          inv.startDate.isBefore(_startDateFilter!)) {
        return false;
      }
      if (_endDateFilter != null && inv.startDate.isAfter(_endDateFilter!)) {
        return false;
      }
      return true;
    }).toList();
  }

  double? get currentEquity {
    if (_walletSummary == null && _investments.isEmpty) return null;
    if (activeInvestments.isEmpty) {
      return _walletSummary?.equityFor(_selectedCurrency) ?? 0.0;
    }
    return activeInvestments.fold<double>(
      0.0,
      (sum, item) => sum + item.currentEquity,
    );
  }

  double? get reportedProfitLoss {
    if (_walletSummary == null && _investments.isEmpty) return null;
    if (activeInvestments.isEmpty) {
      return _walletSummary?.profitLossFor(_selectedCurrency) ?? 0.0;
    }
    return activeInvestments.fold<double>(
      0.0,
      (sum, item) => sum + item.reportedProfitLoss,
    );
  }

  double? get totalAllocatedCapital {
    if (_walletSummary == null && _investments.isEmpty) return null;
    if (activeInvestments.isEmpty) {
      return _walletSummary?.allocatedFor(_selectedCurrency) ?? 0.0;
    }
    return activeInvestments.fold<double>(
      0.0,
      (sum, item) => sum + item.initialCapital,
    );
  }

  double get eligibleMaturedCapital => maturedInvestments.fold<double>(
        0.0,
        (sum, item) => sum + item.eligibleCapitalRemaining,
      );

  // Create Investment getters
  CreateInvestmentStep get createStep => _createStep;
  PackageConfig? get selectedPackage => _selectedPackage;
  String get amountInput => _amountInput;
  String? get amountValidationError => _amountValidationError;
  int? get selectedDurationMonths => _selectedDurationMonths;
  bool get riskAcknowledged => _riskAcknowledged;
  bool get isSubmitting => _isSubmitting;
  AppException? get submissionError => _submissionError;
  InvestmentRecord? get createdInvestment => _createdInvestment;

  double? get parsedAmount {
    final cleaned = _amountInput.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  double? get availableWalletBalance =>
      _walletSummary?.availableFor(_selectedCurrency);

  double? get balanceAfterAllocation {
    final available = availableWalletBalance;
    final amount = parsedAmount;
    if (available == null || amount == null) return available;
    return available - amount;
  }

  DateTime? get estimatedMaturityDate {
    final months = _selectedDurationMonths;
    if (months == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month + months, now.day);
  }

  /// Durations from the selected package that do NOT exceed the active
  /// subscription's `remainingFullMonths`.
  bool isDurationAllowed(int months) {
    final sub = _activeSubscription;
    if (sub == null || !sub.isActive) return false;
    return months <= sub.remainingFullMonths;
  }

  void _subscribe() {
    _isLoading = true;
    _error = null;
    notifyListeners();

    _investmentsSub?.cancel();
    _packagesSub?.cancel();
    _subscriptionSub?.cancel();
    _walletSub?.cancel();

    _investmentsSub = _investmentRepository.watchInvestments().listen(
      (records) {
        _investments = records;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object err) {
        _error = AppException.from(err);
        _isLoading = false;
        notifyListeners();
      },
    );

    _packagesSub = _packageSubscriptionRepository.watchPackages().listen(
      (pkgs) {
        _packages = pkgs;
        _syncDefaultPackage();
        notifyListeners();
      },
      onError: (Object err) {
        _error ??= AppException.from(err);
        notifyListeners();
      },
    );

    _subscriptionSub =
        _packageSubscriptionRepository.watchActiveSubscription().listen(
      (sub) {
        _activeSubscription = sub;
        _syncDefaultPackage();
        notifyListeners();
      },
      onError: (Object err) {
        _error ??= AppException.from(err);
        notifyListeners();
      },
    );

    _walletSub = _walletRepository.watchWalletSummary().listen(
      (summary) {
        _walletSummary = summary;
        notifyListeners();
      },
      onError: (Object err) {
        _error ??= AppException.from(err);
        notifyListeners();
      },
    );
  }

  void _syncDefaultPackage() {
    if (_packages.isEmpty) return;
    if (_selectedPackage != null) {
      final updated = _packages.where((p) => p.id == _selectedPackage!.id);
      if (updated.isNotEmpty) {
        _selectedPackage = updated.first;
        return;
      }
    }
    final subPkgId = _activeSubscription?.packageId;
    if (subPkgId != null) {
      final match = _packages.where((p) => p.id == subPkgId);
      if (match.isNotEmpty) {
        _selectedPackage = match.first;
        return;
      }
    }
    _selectedPackage = _packages.first;
  }

  void refresh() {
    _subscribe();
  }

  void setTab(InvestmentsTab tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  void setCurrency(AppCurrency currency) {
    if (_selectedCurrency == currency) return;
    _selectedCurrency = currency;
    _amountValidationError = null;
    notifyListeners();
  }

  void applyHistoryFilters({
    InvestmentStatus? status,
    String? packageId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    _statusFilter = status;
    _packageFilterId = packageId;
    _startDateFilter = startDate;
    _endDateFilter = endDate;
    notifyListeners();
  }

  void clearHistoryFilters() {
    _statusFilter = null;
    _packageFilterId = null;
    _startDateFilter = null;
    _endDateFilter = null;
    notifyListeners();
  }

  // Create Investment Flow Actions
  void startCreateFlow({double? prefillAmount, AppCurrency? currency}) {
    if (currency != null) {
      _selectedCurrency = currency;
    }
    _createStep = CreateInvestmentStep.packageSelection;
    _amountInput =
        prefillAmount != null ? prefillAmount.toStringAsFixed(0) : '';
    _amountValidationError = null;
    _selectedDurationMonths = null;
    _riskAcknowledged = false;
    _isSubmitting = false;
    _submissionError = null;
    _createdInvestment = null;
    _syncDefaultPackage();
    notifyListeners();
  }

  void selectPackage(PackageConfig pkg) {
    _selectedPackage = pkg;
    _selectedDurationMonths = null;
    notifyListeners();
  }

  void setAmountInput(String value) {
    _amountInput = value;
    _amountValidationError = _validateAmount(value);
    notifyListeners();
  }

  String? _validateAmount(String value) {
    final pkg = _selectedPackage;
    final min = _selectedCurrency == AppCurrency.ngn
        ? pkg?.minInvestmentNgn
        : pkg?.minInvestmentUsd;
    final max = _selectedCurrency == AppCurrency.ngn
        ? pkg?.maxInvestmentNgn
        : pkg?.maxInvestmentUsd;

    final baseError = AppValidators.amount(
      value,
      min: min,
      max: max,
      currencySymbol: _selectedCurrency.symbol,
    );
    if (baseError != null) return baseError;

    final amount = double.tryParse(value.replaceAll(',', '').trim());
    final available = availableWalletBalance;
    if (amount != null && available != null && amount > available) {
      final formattedAvailable = AppFormatters.formatCurrency(
        available,
        currency: _selectedCurrency,
        decimalDigits: 0,
      );
      return 'This exceeds your available ${_selectedCurrency.code} balance of $formattedAvailable.';
    }
    return null;
  }

  bool validateAndAdvanceToDuration() {
    _amountValidationError = _validateAmount(_amountInput);
    if (_amountValidationError != null) {
      notifyListeners();
      return false;
    }
    _createStep = CreateInvestmentStep.durationSelection;
    // Pre-select first allowed duration if none selected
    if (_selectedDurationMonths == null ||
        !isDurationAllowed(_selectedDurationMonths!)) {
      final allowed = _selectedPackage?.availableDurationsMonths
              .where(isDurationAllowed)
              .toList() ??
          const [];
      _selectedDurationMonths = allowed.isNotEmpty ? allowed.first : null;
    }
    notifyListeners();
    return true;
  }

  void selectDuration(int months) {
    if (!isDurationAllowed(months)) return;
    _selectedDurationMonths = months;
    notifyListeners();
  }

  void setCreateStep(CreateInvestmentStep step) {
    _createStep = step;
    notifyListeners();
  }

  void setRiskAcknowledged(bool acknowledged) {
    _riskAcknowledged = acknowledged;
    notifyListeners();
  }

  Future<void> submitInvestment() async {
    if (_isSubmitting) return;
    final pkg = _selectedPackage;
    final amount = parsedAmount;
    final duration = _selectedDurationMonths;
    if (pkg == null ||
        amount == null ||
        duration == null ||
        !_riskAcknowledged ||
        !hasActiveSubscription ||
        !isDurationAllowed(duration)) {
      return;
    }

    _isSubmitting = true;
    _submissionError = null;
    _createStep = CreateInvestmentStep.pendingAllocation;
    notifyListeners();

    try {
      final created = await _investmentRepository.createInvestment(
        packageId: pkg.id,
        currency: _selectedCurrency,
        amount: amount,
        durationMonths: duration,
      );
      _createdInvestment = created;
      _createStep = CreateInvestmentStep.allocationConfirmed;
    } catch (err) {
      _submissionError = AppException.from(err);
      _createStep = CreateInvestmentStep.allocationFailed;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Detail & sub-screen streams
  Stream<InvestmentRecord?> watchInvestmentById(String investmentId) =>
      _investmentRepository.watchInvestmentById(investmentId);

  Stream<List<PerformanceRecord>> watchPerformanceForInvestment(
    String investmentId,
  ) =>
      _performanceRepository.watchPerformanceHistory(
        investmentId: investmentId,
      );

  Stream<List<WalletTransaction>> watchTransactionsForInvestment(
    String investmentId,
  ) =>
      _walletRepository.watchTransactions().map(
            (txs) => txs
                .where((tx) => tx.relatedEntityId == investmentId)
                .toList(),
          );

  @override
  void dispose() {
    _investmentsSub?.cancel();
    _packagesSub?.cancel();
    _subscriptionSub?.cancel();
    _walletSub?.cancel();
    super.dispose();
  }
}
