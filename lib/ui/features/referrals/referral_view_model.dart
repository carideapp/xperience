// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

class ReferralViewModel extends ChangeNotifier {
  ReferralViewModel({
    required ReferralRepository referralRepository,
    required WithdrawalRepository withdrawalRepository,
  })  : _referralRepository = referralRepository,
        _withdrawalRepository = withdrawalRepository {
    _bankSub = _withdrawalRepository.watchBankAccounts().listen(
      (accounts) {
        _bankAccounts = accounts;
        notifyListeners();
      },
      onError: (_) {
        // Bank account stream errors are surfaced gracefully when opening withdrawal sheet.
      },
    );
  }

  final ReferralRepository _referralRepository;
  final WithdrawalRepository _withdrawalRepository;
  StreamSubscription<List<BankAccount>>? _bankSub;

  ReferralDashboardData? _dashboard;
  ReferralDashboardData? get dashboard => _dashboard;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isRefreshing = false;
  bool get isRefreshing => _isRefreshing;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  AppException? _error;
  AppException? get error => _error;

  AppCurrency _selectedCurrency = AppCurrency.ngn;
  AppCurrency get selectedCurrency => _selectedCurrency;

  List<BankAccount> _bankAccounts = const [];
  List<BankAccount> get bankAccounts => List.unmodifiable(_bankAccounts);

  bool _isSubmittingWithdrawal = false;
  bool get isSubmittingWithdrawal => _isSubmittingWithdrawal;

  AppException? _withdrawalError;
  AppException? get withdrawalError => _withdrawalError;

  List<BankAccount> verifiedBankAccountsFor(AppCurrency currency) {
    return _bankAccounts
        .where((b) => b.currency == currency && b.isVerified)
        .toList(growable: false);
  }

  void selectCurrency(AppCurrency currency) {
    if (_selectedCurrency == currency) return;
    _selectedCurrency = currency;
    notifyListeners();
  }

  void clearWithdrawalError() {
    if (_withdrawalError != null) {
      _withdrawalError = null;
      notifyListeners();
    }
  }

  Future<void> loadDashboard({bool refresh = false}) async {
    if (_isLoading || _isRefreshing) return;
    if (refresh && _dashboard != null) {
      _isRefreshing = true;
    } else {
      _isLoading = true;
    }
    _error = null;
    notifyListeners();

    try {
      _dashboard = await _referralRepository.getReferralDashboard();
    } catch (e) {
      _error = AppException.from(e);
    } finally {
      _isLoading = false;
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreReferrals() async {
    final current = _dashboard;
    if (current == null || !current.hasMoreReferrals || _isLoadingMore) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = await _referralRepository.getReferralDashboard(
        referralsCursor: current.nextReferralsCursor,
      );
      final existingIds = current.referrals.map((r) => r.id).toSet();
      final merged = [
        ...current.referrals,
        ...nextPage.referrals.where((r) => !existingIds.contains(r.id)),
      ];
      _dashboard = current.copyWith(
        referrals: merged,
        nextReferralsCursor: nextPage.nextReferralsCursor,
        clearNextCursor: nextPage.nextReferralsCursor == null,
      );
    } catch (e) {
      _error = AppException.from(e);
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<WithdrawalRecord?> submitReferralWithdrawal({
    required WithdrawalType type,
    required AppCurrency currency,
    required double amount,
    required String bankAccountId,
    required String transactionPin,
  }) async {
    if (_isSubmittingWithdrawal) return null;
    _isSubmittingWithdrawal = true;
    _withdrawalError = null;
    notifyListeners();

    try {
      final record = await _withdrawalRepository.requestReferralWithdrawal(
        type: type,
        currency: currency,
        amount: amount,
        bankAccountId: bankAccountId,
        transactionPin: transactionPin,
      );
      // Refresh dashboard balances after successful reservation
      await loadDashboard(refresh: true);
      return record;
    } catch (e) {
      _withdrawalError = AppException.from(e);
      return null;
    } finally {
      _isSubmittingWithdrawal = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _bankSub?.cancel();
    super.dispose();
  }
}
