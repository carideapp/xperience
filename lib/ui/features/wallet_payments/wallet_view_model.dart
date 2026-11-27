import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

enum WalletHistoryTab {
  all,
  deposits,
  withdrawals,
}

enum DepositStepState {
  idle,
  processing,
  pendingConfirmation,
  succeeded,
  failed,
}

/// ViewModel managing Wallet balances, transaction history, filters,
/// and the end-to-end deposit flow.
class WalletViewModel extends ChangeNotifier {
  WalletViewModel({
    required this._walletRepository,
    required this._packageRepository,
  }) {
    _init();
  }

  final WalletRepository _walletRepository;
  final PackageSubscriptionRepository _packageRepository;

  StreamSubscription<WalletSummary?>? _summarySub;
  StreamSubscription<List<WalletTransaction>>? _transactionsSub;

  // Wallet overview state
  AppCurrency _selectedCurrency = AppCurrency.ngn;
  WalletSummary? _summary;
  List<WalletTransaction> _transactions = const [];
  PlatformConfig? _platformConfig;

  bool _isLoadingSummary = true;
  bool _isLoadingTransactions = true;
  bool _isLoadingConfig = true;
  AppException? _summaryError;
  AppException? _transactionsError;

  // Transaction history filter state
  WalletHistoryTab _historyTab = WalletHistoryTab.all;
  DateTimeRange? _filterDateRange;
  Set<TransactionType> _filterTypes = {};
  AppCurrency? _filterCurrency;
  TransactionStatus? _filterStatus;

  // Deposit flow state
  AppCurrency _depositCurrency = AppCurrency.ngn;
  double? _depositAmount;
  String? _selectedPaymentMethod;
  DepositStepState _depositStepState = DepositStepState.idle;
  bool _isInitiatingDeposit = false;
  bool _isVerifyingDeposit = false;
  String? _activeDepositReference;
  String? _activePaymentUrl;
  WalletTransaction? _verifiedDepositTransaction;
  AppException? _depositError;

  // Getters
  AppCurrency get selectedCurrency => _selectedCurrency;
  WalletSummary? get summary => _summary;
  List<WalletTransaction> get transactions => _transactions;
  PlatformConfig? get platformConfig => _platformConfig;

  bool get isLoading =>
      _isLoadingSummary || _isLoadingTransactions || _isLoadingConfig;
  bool get isLoadingSummary => _isLoadingSummary;
  bool get isLoadingTransactions => _isLoadingTransactions;
  AppException? get summaryError => _summaryError;
  AppException? get transactionsError => _transactionsError;

  bool get isPaymentProviderConfigured =>
      _platformConfig?.paymentProviderConfigured == true;

  bool get canInitiateDeposit =>
      isPaymentProviderConfigured && !_isInitiatingDeposit;

  List<String> get enabledPaymentMethods =>
      _platformConfig?.enabledPaymentMethods ?? const [];

  bool isCurrencyEnabled(AppCurrency currency) {
    final config = _platformConfig;
    if (config == null) return false;
    return currency == AppCurrency.ngn ? config.ngnEnabled : config.usdEnabled;
  }

  // History filters getters
  WalletHistoryTab get historyTab => _historyTab;
  DateTimeRange? get filterDateRange => _filterDateRange;
  Set<TransactionType> get filterTypes => Set.unmodifiable(_filterTypes);
  AppCurrency? get filterCurrency => _filterCurrency;
  TransactionStatus? get filterStatus => _filterStatus;

  bool get hasActiveFilters =>
      _filterDateRange != null ||
      _filterTypes.isNotEmpty ||
      _filterCurrency != null ||
      _filterStatus != null;

  int get activeFilterCount {
    int count = 0;
    if (_filterDateRange != null) count++;
    if (_filterTypes.isNotEmpty) count++;
    if (_filterCurrency != null) count++;
    if (_filterStatus != null) count++;
    return count;
  }

  List<WalletTransaction> get recentTransactionsForSelectedCurrency {
    return _transactions
        .where((tx) => tx.currency == _selectedCurrency)
        .take(5)
        .toList(growable: false);
  }

  List<WalletTransaction> get filteredTransactions {
    return _transactions.where((tx) {
      // Segment tab filter
      if (_historyTab == WalletHistoryTab.deposits &&
          tx.type != TransactionType.deposit &&
          tx.type != TransactionType.depositReversal) {
        return false;
      }
      if (_historyTab == WalletHistoryTab.withdrawals &&
          tx.type != TransactionType.profitWithdrawal &&
          tx.type != TransactionType.capitalWithdrawal &&
          tx.type != TransactionType.withdrawalReversal) {
        return false;
      }

      // Sheet filters
      if (_filterCurrency != null && tx.currency != _filterCurrency) {
        return false;
      }
      if (_filterStatus != null && tx.status != _filterStatus) {
        return false;
      }
      if (_filterTypes.isNotEmpty && !_filterTypes.contains(tx.type)) {
        return false;
      }
      if (_filterDateRange != null) {
        final localDate = tx.createdAt.toLocal();
        final start = DateTime(
          _filterDateRange!.start.year,
          _filterDateRange!.start.month,
          _filterDateRange!.start.day,
        );
        final end = DateTime(
          _filterDateRange!.end.year,
          _filterDateRange!.end.month,
          _filterDateRange!.end.day,
          23,
          59,
          59,
          999,
        );
        if (localDate.isBefore(start) || localDate.isAfter(end)) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);
  }

  // Deposit getters
  AppCurrency get depositCurrency => _depositCurrency;
  double? get depositAmount => _depositAmount;
  String? get selectedPaymentMethod => _selectedPaymentMethod;
  DepositStepState get depositStepState => _depositStepState;
  bool get isInitiatingDeposit => _isInitiatingDeposit;
  bool get isVerifyingDeposit => _isVerifyingDeposit;
  String? get activeDepositReference => _activeDepositReference;
  String? get activePaymentUrl => _activePaymentUrl;
  WalletTransaction? get verifiedDepositTransaction =>
      _verifiedDepositTransaction;
  AppException? get depositError => _depositError;

  WalletTransaction? get latestPendingDeposit {
    for (final tx in _transactions) {
      if (tx.type == TransactionType.deposit &&
          tx.currency == _selectedCurrency &&
          (tx.status == TransactionStatus.pending ||
              tx.status == TransactionStatus.initiated)) {
        return tx;
      }
    }
    return null;
  }

  void _init() {
    _subscribeStreams();
    loadPlatformConfig();
  }

  void _subscribeStreams() {
    _summarySub?.cancel();
    _transactionsSub?.cancel();

    _isLoadingSummary = true;
    _isLoadingTransactions = true;
    _summaryError = null;
    _transactionsError = null;
    notifyListeners();

    _summarySub = _walletRepository.watchWalletSummary().listen(
      (data) {
        _summary = data;
        _isLoadingSummary = false;
        _summaryError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingSummary = false;
        _summaryError = AppException.from(error);
        notifyListeners();
      },
    );

    _transactionsSub = _walletRepository.watchTransactions().listen(
      (data) {
        _transactions = data;
        _isLoadingTransactions = false;
        _transactionsError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoadingTransactions = false;
        _transactionsError = AppException.from(error);
        notifyListeners();
      },
    );
  }

  Future<void> loadPlatformConfig() async {
    _isLoadingConfig = true;
    notifyListeners();
    try {
      _platformConfig = await _packageRepository.getPlatformConfig();
      final methods = enabledPaymentMethods;
      if (_selectedPaymentMethod == null && methods.isNotEmpty) {
        _selectedPaymentMethod = methods.first;
      }
    } catch (_) {
      // Keep null config -> paymentProviderConfigured remains false (fail closed).
      _platformConfig = null;
    } finally {
      _isLoadingConfig = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    _subscribeStreams();
    await loadPlatformConfig();
  }

  void selectCurrency(AppCurrency currency) {
    if (_selectedCurrency == currency) return;
    _selectedCurrency = currency;
    notifyListeners();
  }

  void setHistoryTab(WalletHistoryTab tab) {
    if (_historyTab == tab) return;
    _historyTab = tab;
    notifyListeners();
  }

  void applyFilters({
    DateTimeRange? dateRange,
    Set<TransactionType>? types,
    AppCurrency? currency,
    TransactionStatus? status,
  }) {
    _filterDateRange = dateRange;
    _filterTypes = types ?? {};
    _filterCurrency = currency;
    _filterStatus = status;
    notifyListeners();
  }

  void clearFilters() {
    _filterDateRange = null;
    _filterTypes = {};
    _filterCurrency = null;
    _filterStatus = null;
    notifyListeners();
  }

  // Deposit flow mutations
  void startDepositFlow({AppCurrency? initialCurrency}) {
    _depositCurrency = initialCurrency ?? _selectedCurrency;
    _depositAmount = null;
    _depositStepState = DepositStepState.idle;
    _isInitiatingDeposit = false;
    _isVerifyingDeposit = false;
    _activeDepositReference = null;
    _activePaymentUrl = null;
    _verifiedDepositTransaction = null;
    _depositError = null;
    final methods = enabledPaymentMethods;
    _selectedPaymentMethod = methods.isNotEmpty ? methods.first : null;
    notifyListeners();
  }

  void setDepositCurrency(AppCurrency currency) {
    _depositCurrency = currency;
    notifyListeners();
  }

  void setDepositAmount(double amount) {
    _depositAmount = amount;
    notifyListeners();
  }

  void setPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  /// Initiates a deposit via the backend repository.
  /// Prevents duplicate submissions while a request is in flight.
  Future<bool> initiateDeposit() async {
    if (!canInitiateDeposit) return false;
    final amount = _depositAmount;
    final method = _selectedPaymentMethod;
    if (amount == null || amount <= 0 || method == null || method.isEmpty) {
      return false;
    }

    _isInitiatingDeposit = true;
    _depositError = null;
    _depositStepState = DepositStepState.processing;
    notifyListeners();

    try {
      final result = await _walletRepository.initiateDeposit(
        currency: _depositCurrency,
        amount: amount,
        paymentMethod: method,
      );
      _activeDepositReference = result.reference;
      _activePaymentUrl = result.paymentUrl;
      _depositStepState = DepositStepState.pendingConfirmation;
      _isInitiatingDeposit = false;
      notifyListeners();

      final uri = Uri.tryParse(result.paymentUrl);
      if (uri != null && (uri.isScheme('https') || uri.isScheme('http'))) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return true;
    } catch (error) {
      _depositError = AppException.from(error);
      _depositStepState = DepositStepState.failed;
      _isInitiatingDeposit = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> verifyActiveDeposit() async {
    final ref = _activeDepositReference;
    if (ref == null || _isVerifyingDeposit) return;
    await verifyDepositByReference(ref);
  }

  Future<void> verifyDepositByReference(String reference) async {
    if (_isVerifyingDeposit) return;
    _isVerifyingDeposit = true;
    _depositError = null;
    notifyListeners();

    try {
      final tx = await _walletRepository.verifyDeposit(reference);
      _verifiedDepositTransaction = tx;
      if (tx == null ||
          tx.status == TransactionStatus.pending ||
          tx.status == TransactionStatus.initiated) {
        _depositStepState = DepositStepState.pendingConfirmation;
      } else if (tx.status == TransactionStatus.successful) {
        _depositStepState = DepositStepState.succeeded;
      } else {
        _depositStepState = DepositStepState.failed;
      }
    } catch (error) {
      _depositError = AppException.from(error);
    } finally {
      _isVerifyingDeposit = false;
      notifyListeners();
    }
  }

  Future<WalletTransaction?> getTransactionById(String id) async {
    for (final tx in _transactions) {
      if (tx.id == id) return tx;
    }
    return _walletRepository.getTransactionById(id);
  }

  @override
  void dispose() {
    _summarySub?.cancel();
    _transactionsSub?.cancel();
    super.dispose();
  }
}
