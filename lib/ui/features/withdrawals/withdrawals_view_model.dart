import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

/// Filter criteria for the withdrawal history screen.
class WithdrawalHistoryFilter {
  const WithdrawalHistoryFilter({
    this.searchQuery = '',
    this.type,
    this.status,
    this.currency,
    this.dateRange,
  });

  final String searchQuery;
  final WithdrawalType? type;
  final WithdrawalStatus? status;
  final AppCurrency? currency;
  final DateTimeRange? dateRange;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      type != null ||
      status != null ||
      currency != null ||
      dateRange != null;

  WithdrawalHistoryFilter copyWith({
    String? searchQuery,
    WithdrawalType? type,
    bool clearType = false,
    WithdrawalStatus? status,
    bool clearStatus = false,
    AppCurrency? currency,
    bool clearCurrency = false,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
  }) {
    return WithdrawalHistoryFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      type: clearType ? null : (type ?? this.type),
      status: clearStatus ? null : (status ?? this.status),
      currency: clearCurrency ? null : (currency ?? this.currency),
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
    );
  }
}

/// ViewModel for the Withdrawals feature: overview, profit & capital
/// withdrawal flows, bank account management, history, and status tracking.
class WithdrawalsViewModel extends ChangeNotifier {
  WithdrawalsViewModel({
    required this._withdrawalRepository,
    required this._walletRepository,
    required this._investmentRepository,
    this._securityKycRepository,
  }) {
    _init();
  }

  final WithdrawalRepository _withdrawalRepository;
  final WalletRepository _walletRepository;
  final InvestmentRepository _investmentRepository;
  final SecurityKycRepository? _securityKycRepository;

  StreamSubscription<List<WithdrawalRecord>>? _withdrawalsSub;
  StreamSubscription<List<BankAccount>>? _banksSub;
  StreamSubscription<WalletSummary?>? _walletSub;
  StreamSubscription<List<InvestmentRecord>>? _investmentsSub;
  StreamSubscription<SecurityOverview>? _securitySub;

  AppCurrency _selectedCurrency = AppCurrency.ngn;
  List<WithdrawalRecord> _withdrawals = const [];
  List<BankAccount> _bankAccounts = const [];
  WalletSummary? _walletSummary;
  List<InvestmentRecord> _investments = const [];
  WithdrawalWindowStatus? _windowStatus;
  SecurityOverview? _securityOverview;

  bool _isLoadingWithdrawals = true;
  bool _isLoadingBanks = true;
  bool _isLoadingWallet = true;
  bool _isLoadingInvestments = true;
  bool _isLoadingWindow = false;
  bool _isSubmittingWithdrawal = false;
  bool _isManagingBank = false;
  bool _isVerifyingBankName = false;

  AppException? _withdrawalsError;
  AppException? _banksError;
  AppException? _walletError;
  AppException? _investmentsError;
  AppException? _windowError;
  AppException? _actionError;

  // History filter state
  WithdrawalHistoryFilter _historyFilter = const WithdrawalHistoryFilter();

  // Profit withdrawal draft
  double? _profitDraftAmount;
  BankAccount? _profitDraftBank;

  // Capital withdrawal draft
  InvestmentRecord? _capitalDraftInvestment;
  double? _capitalDraftAmount;
  BankAccount? _capitalDraftBank;

  // Bank addition draft & live provider bank directory
  String? _verifiedAccountName;
  final Map<AppCurrency, List<BankDirectoryEntry>> _bankDirectoryCache = {};
  bool _isLoadingBankDirectory = false;
  AppException? _bankDirectoryError;

  // Last submitted withdrawal
  WithdrawalRecord? _lastSubmittedWithdrawal;

  // Getters
  AppCurrency get selectedCurrency => _selectedCurrency;
  List<WithdrawalRecord> get withdrawals => _withdrawals;
  List<BankAccount> get bankAccounts => _bankAccounts;
  WalletSummary? get walletSummary => _walletSummary;
  List<InvestmentRecord> get investments => _investments;
  WithdrawalWindowStatus? get windowStatus => _windowStatus;
  SecurityOverview? get securityOverview => _securityOverview;

  bool get isLoadingOverview =>
      _isLoadingWithdrawals ||
      _isLoadingWallet ||
      _isLoadingInvestments ||
      _isLoadingBanks;
  bool get isLoadingWithdrawals => _isLoadingWithdrawals;
  bool get isLoadingBanks => _isLoadingBanks;
  bool get isLoadingWindow => _isLoadingWindow;
  bool get isSubmittingWithdrawal => _isSubmittingWithdrawal;
  bool get isManagingBank => _isManagingBank;
  bool get isVerifyingBankName => _isVerifyingBankName;
  bool get isLoadingBankDirectory => _isLoadingBankDirectory;
  AppException? get bankDirectoryError => _bankDirectoryError;

  List<BankDirectoryEntry> bankDirectoryFor(AppCurrency currency) =>
      _bankDirectoryCache[currency] ?? const [];

  AppException? get overviewError =>
      _withdrawalsError ?? _walletError ?? _investmentsError;
  AppException? get withdrawalsError => _withdrawalsError;
  AppException? get banksError => _banksError;
  AppException? get windowError => _windowError;
  AppException? get actionError => _actionError;

  WithdrawalHistoryFilter get historyFilter => _historyFilter;
  double? get profitDraftAmount => _profitDraftAmount;
  BankAccount? get profitDraftBank => _profitDraftBank;
  InvestmentRecord? get capitalDraftInvestment => _capitalDraftInvestment;
  double? get capitalDraftAmount => _capitalDraftAmount;
  BankAccount? get capitalDraftBank => _capitalDraftBank;
  String? get verifiedAccountName => _verifiedAccountName;
  WithdrawalRecord? get lastSubmittedWithdrawal => _lastSubmittedWithdrawal;

  bool get isTotpEnabled => _securityOverview?.mfaEnabled ?? false;

  double? get eligibleProfitForSelectedCurrency =>
      _walletSummary?.eligibleProfitFor(_selectedCurrency);

  List<InvestmentRecord> get maturedInvestmentsForSelectedCurrency =>
      _investments
          .where(
            (inv) =>
                inv.currency == _selectedCurrency && inv.canWithdrawCapital,
          )
          .toList();

  List<InvestmentRecord> get allMaturedInvestments =>
      _investments.where((inv) => inv.canWithdrawCapital).toList();

  double? get maturedCapitalTotalForSelectedCurrency {
    if (_isLoadingInvestments && _investments.isEmpty) return null;
    return maturedInvestmentsForSelectedCurrency.fold<double>(
      0,
      (sum, inv) => sum + inv.eligibleCapitalRemaining,
    );
  }

  List<WithdrawalRecord> get pendingWithdrawalsForSelectedCurrency =>
      _withdrawals
          .where(
            (w) =>
                w.currency == _selectedCurrency &&
                (w.status == WithdrawalStatus.requested ||
                    w.status == WithdrawalStatus.underReview ||
                    w.status == WithdrawalStatus.approved ||
                    w.status == WithdrawalStatus.processing),
          )
          .toList();

  double get pendingWithdrawalsTotalForSelectedCurrency =>
      pendingWithdrawalsForSelectedCurrency.fold<double>(
        0,
        (sum, w) => sum + w.amount,
      );

  List<WithdrawalRecord> get completedWithdrawalsForSelectedCurrency =>
      _withdrawals
          .where(
            (w) =>
                w.currency == _selectedCurrency &&
                w.status == WithdrawalStatus.paid,
          )
          .toList();

  double get completedWithdrawalsTotalForSelectedCurrency =>
      completedWithdrawalsForSelectedCurrency.fold<double>(
        0,
        (sum, w) => sum + w.amount,
      );

  List<BankAccount> bankAccountsFor(AppCurrency currency) =>
      _bankAccounts.where((b) => b.currency == currency).toList();

  BankAccount? defaultBankFor(AppCurrency currency) {
    final matching = bankAccountsFor(currency);
    if (matching.isEmpty) return null;
    for (final bank in matching) {
      if (bank.isDefault) return bank;
    }
    return matching.first;
  }

  List<WithdrawalRecord> get filteredWithdrawals {
    final q = _historyFilter.searchQuery.trim().toLowerCase();
    return _withdrawals.where((w) {
      if (_historyFilter.type != null && w.type != _historyFilter.type) {
        return false;
      }
      if (_historyFilter.status != null && w.status != _historyFilter.status) {
        return false;
      }
      if (_historyFilter.currency != null &&
          w.currency != _historyFilter.currency) {
        return false;
      }
      if (_historyFilter.dateRange != null) {
        final start = DateTime(
          _historyFilter.dateRange!.start.year,
          _historyFilter.dateRange!.start.month,
          _historyFilter.dateRange!.start.day,
        );
        final end = DateTime(
          _historyFilter.dateRange!.end.year,
          _historyFilter.dateRange!.end.month,
          _historyFilter.dateRange!.end.day,
          23,
          59,
          59,
        );
        if (w.requestedAt.isBefore(start) || w.requestedAt.isAfter(end)) {
          return false;
        }
      }
      if (q.isNotEmpty) {
        final matchesRef = w.reference.toLowerCase().contains(q);
        final matchesDest = w.destinationSummary.toLowerCase().contains(q);
        if (!matchesRef && !matchesDest) return false;
      }
      return true;
    }).toList();
  }

  void _init() {
    _subscribeStreams();
    refreshWindowStatus();
  }

  void _subscribeStreams() {
    _withdrawalsSub?.cancel();
    _banksSub?.cancel();
    _walletSub?.cancel();
    _investmentsSub?.cancel();
    _securitySub?.cancel();

    _isLoadingWithdrawals = true;
    _isLoadingBanks = true;
    _isLoadingWallet = true;
    _isLoadingInvestments = true;
    _withdrawalsError = null;
    _banksError = null;
    _walletError = null;
    _investmentsError = null;
    notifyListeners();

    _withdrawalsSub = _withdrawalRepository.watchWithdrawals().listen(
      (items) {
        _withdrawals = items;
        _isLoadingWithdrawals = false;
        _withdrawalsError = null;
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingWithdrawals = false;
        _withdrawalsError = AppException.from(err);
        notifyListeners();
      },
    );

    _banksSub = _withdrawalRepository.watchBankAccounts().listen(
      (items) {
        _bankAccounts = items;
        _isLoadingBanks = false;
        _banksError = null;
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingBanks = false;
        _banksError = AppException.from(err);
        notifyListeners();
      },
    );

    _walletSub = _walletRepository.watchWalletSummary().listen(
      (summary) {
        _walletSummary = summary;
        _isLoadingWallet = false;
        _walletError = null;
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingWallet = false;
        _walletError = AppException.from(err);
        notifyListeners();
      },
    );

    _investmentsSub = _investmentRepository.watchInvestments().listen(
      (items) {
        _investments = items;
        _isLoadingInvestments = false;
        _investmentsError = null;
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingInvestments = false;
        _investmentsError = AppException.from(err);
        notifyListeners();
      },
    );

    final secRepo = _securityKycRepository;
    if (secRepo != null) {
      _securitySub = secRepo.watchSecurityOverview().listen(
        (overview) {
          _securityOverview = overview;
          notifyListeners();
        },
        onError: (_) {},
      );
    }
  }

  void retryOverview() {
    _subscribeStreams();
    refreshWindowStatus();
  }

  void setSelectedCurrency(AppCurrency currency) {
    if (_selectedCurrency == currency) return;
    _selectedCurrency = currency;
    notifyListeners();
  }

  void updateHistoryFilter(WithdrawalHistoryFilter filter) {
    _historyFilter = filter;
    notifyListeners();
  }

  void clearHistoryFilters() {
    _historyFilter = const WithdrawalHistoryFilter();
    notifyListeners();
  }

  /// Queries the server-side withdrawal window status.
  /// Never relies on the device clock.
  Future<void> refreshWindowStatus() async {
    _isLoadingWindow = true;
    _windowError = null;
    notifyListeners();
    try {
      _windowStatus = await _withdrawalRepository.getWithdrawalWindowStatus();
    } catch (e) {
      _windowError = AppException.from(e);
    } finally {
      _isLoadingWindow = false;
      notifyListeners();
    }
  }

  void setProfitDraftAmount(double amount) {
    _profitDraftAmount = amount;
    _profitDraftBank ??= defaultBankFor(_selectedCurrency);
    _actionError = null;
    notifyListeners();
  }

  void setProfitDraftBank(BankAccount bank) {
    _profitDraftBank = bank;
    _actionError = null;
    notifyListeners();
  }

  void selectCapitalInvestment(InvestmentRecord investment) {
    _capitalDraftInvestment = investment;
    _capitalDraftAmount = investment.eligibleCapitalRemaining;
    _capitalDraftBank = defaultBankFor(investment.currency);
    _actionError = null;
    notifyListeners();
  }

  void setCapitalDraftAmount(double amount) {
    _capitalDraftAmount = amount;
    _actionError = null;
    notifyListeners();
  }

  void setCapitalDraftBank(BankAccount bank) {
    _capitalDraftBank = bank;
    _actionError = null;
    notifyListeners();
  }

  void clearActionError() {
    _actionError = null;
    notifyListeners();
  }

  Future<WithdrawalRecord?> submitProfitWithdrawal({
    required String transactionPin,
  }) async {
    if (_isSubmittingWithdrawal) return null;
    final amount = _profitDraftAmount;
    final bank = _profitDraftBank ?? defaultBankFor(_selectedCurrency);
    if (amount == null || amount <= 0 || bank == null) {
      _actionError = const AppException(
        kind: AppErrorKind.validation,
        message: 'Complete the withdrawal amount and payout account first.',
      );
      notifyListeners();
      return null;
    }

    _isSubmittingWithdrawal = true;
    _actionError = null;
    notifyListeners();

    try {
      final record = await _withdrawalRepository.requestProfitWithdrawal(
        currency: _selectedCurrency,
        amount: amount,
        bankAccountId: bank.id,
        transactionPin: transactionPin,
      );
      _lastSubmittedWithdrawal = record;
      _profitDraftAmount = null;
      return record;
    } catch (e) {
      _actionError = AppException.from(e);
      return null;
    } finally {
      _isSubmittingWithdrawal = false;
      notifyListeners();
    }
  }

  Future<WithdrawalRecord?> submitCapitalWithdrawal({
    required String transactionPin,
  }) async {
    if (_isSubmittingWithdrawal) return null;
    final inv = _capitalDraftInvestment;
    final amount = _capitalDraftAmount;
    final bank = _capitalDraftBank ??
        (inv != null ? defaultBankFor(inv.currency) : null);

    if (inv == null || amount == null || amount <= 0 || bank == null) {
      _actionError = const AppException(
        kind: AppErrorKind.validation,
        message: 'Select a matured investment, amount, and payout account.',
      );
      notifyListeners();
      return null;
    }

    _isSubmittingWithdrawal = true;
    _actionError = null;
    notifyListeners();

    try {
      final record = await _withdrawalRepository.requestCapitalWithdrawal(
        investmentId: inv.id,
        amount: amount,
        bankAccountId: bank.id,
        transactionPin: transactionPin,
      );
      _lastSubmittedWithdrawal = record;
      _capitalDraftAmount = null;
      return record;
    } catch (e) {
      _actionError = AppException.from(e);
      return null;
    } finally {
      _isSubmittingWithdrawal = false;
      notifyListeners();
    }
  }

  Future<List<BankDirectoryEntry>> loadBankDirectory(
    AppCurrency currency, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _bankDirectoryCache.containsKey(currency)) {
      return _bankDirectoryCache[currency]!;
    }
    _isLoadingBankDirectory = true;
    _bankDirectoryError = null;
    notifyListeners();

    try {
      final banks = await _withdrawalRepository.listSupportedBanks(
        currency: currency,
      );
      _bankDirectoryCache[currency] = banks;
      _bankDirectoryError = null;
      return banks;
    } catch (e) {
      _bankDirectoryError = AppException.from(e);
      return const [];
    } finally {
      _isLoadingBankDirectory = false;
      notifyListeners();
    }
  }

  Future<String?> verifyBankAccountName({
    required String bankCode,
    required String accountNumber,
  }) async {
    _isVerifyingBankName = true;
    _actionError = null;
    _verifiedAccountName = null;
    notifyListeners();

    try {
      final name = await _withdrawalRepository.verifyBankAccountName(
        bankCode: bankCode,
        accountNumber: accountNumber,
      );
      if (name.trim().isEmpty) {
        _actionError = const AppException(
          kind: AppErrorKind.validation,
          message: 'Account name could not be verified. Check the details.',
        );
        return null;
      }
      _verifiedAccountName = name;
      return name;
    } catch (e) {
      _actionError = AppException.from(e);
      return null;
    } finally {
      _isVerifyingBankName = false;
      notifyListeners();
    }
  }

  Future<BankAccount?> addBankAccount({
    required String bankCode,
    required String bankName,
    required String accountNumber,
    required String accountName,
    required AppCurrency currency,
    required bool setAsDefault,
  }) async {
    if (_isManagingBank) return null;
    _isManagingBank = true;
    _actionError = null;
    notifyListeners();

    try {
      final saved = await _withdrawalRepository.addBankAccount(
        bankCode: bankCode,
        bankName: bankName,
        accountNumber: accountNumber,
        accountName: accountName,
        currency: currency,
        setAsDefault: setAsDefault,
      );
      _verifiedAccountName = null;
      return saved;
    } catch (e) {
      _actionError = AppException.from(e);
      return null;
    } finally {
      _isManagingBank = false;
      notifyListeners();
    }
  }

  Future<bool> setDefaultBankAccount(String bankAccountId) async {
    if (_isManagingBank) return false;
    _isManagingBank = true;
    _actionError = null;
    notifyListeners();

    try {
      await _withdrawalRepository.setDefaultBankAccount(bankAccountId);
      return true;
    } catch (e) {
      _actionError = AppException.from(e);
      return false;
    } finally {
      _isManagingBank = false;
      notifyListeners();
    }
  }

  Future<bool> removeBankAccount({
    required String bankAccountId,
    required String transactionPin,
  }) async {
    if (_isManagingBank) return false;
    _isManagingBank = true;
    _actionError = null;
    notifyListeners();

    try {
      await _withdrawalRepository.removeBankAccount(
        bankAccountId: bankAccountId,
        transactionPin: transactionPin,
      );
      return true;
    } catch (e) {
      _actionError = AppException.from(e);
      return false;
    } finally {
      _isManagingBank = false;
      notifyListeners();
    }
  }

  Future<WithdrawalRecord?> fetchWithdrawalById(String id) async {
    try {
      return await _withdrawalRepository.getWithdrawalById(id);
    } catch (e) {
      _actionError = AppException.from(e);
      notifyListeners();
      return null;
    }
  }

  @override
  void dispose() {
    _withdrawalsSub?.cancel();
    _banksSub?.cancel();
    _walletSub?.cancel();
    _investmentsSub?.cancel();
    _securitySub?.cancel();
    super.dispose();
  }
}
