import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/xfx_line_chart.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

enum PerformanceRange {
  oneWeek('1W', 7),
  oneMonth('1M', 30),
  threeMonths('3M', 90),
  all('All', null);

  const PerformanceRange(this.label, this.days);
  final String label;
  final int? days;
}

enum DashboardStatus {
  loading,
  ready,
  error,
}

/// ViewModel for [DashboardScreen].
///
/// Aggregates real-time streams from user profile, subscription, wallet,
/// investments, performance history, notifications, and activity feed.
/// Never invents fallback financial values or combines NGN and USD.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this.userRepository,
    required this.subscriptionRepository,
    required this.walletRepository,
    required this.investmentRepository,
    required this.performanceRepository,
    required this.notificationsActivityRepository,
  });

  final UserRepository userRepository;
  final PackageSubscriptionRepository subscriptionRepository;
  final WalletRepository walletRepository;
  final InvestmentRepository investmentRepository;
  final PerformanceRepository performanceRepository;
  final NotificationsActivityRepository notificationsActivityRepository;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  DashboardStatus _status = DashboardStatus.loading;
  AppException? _error;
  bool _hasCachedOverview = false;
  bool _dismissedNewAccountOnboarding = false;

  AppCurrency _selectedCurrency = AppCurrency.ngn;
  PerformanceRange _selectedRange = PerformanceRange.oneWeek;

  UserProfile? _profile;
  SubscriptionRecord? _activeSubscription;
  WalletSummary? _walletSummary;
  List<InvestmentRecord> _investments = const [];
  List<PerformanceRecord> _performanceHistory = const [];
  List<NotificationItem> _notifications = const [];
  List<ActivityItem> _activityFeed = const [];

  bool _profileLoaded = false;
  bool _subscriptionLoaded = false;
  bool _walletLoaded = false;
  bool _investmentsLoaded = false;
  bool _performanceLoaded = false;

  DashboardStatus get status => _status;
  AppException? get error => _error;
  bool get hasCachedOverview => _hasCachedOverview;
  AppCurrency get selectedCurrency => _selectedCurrency;
  PerformanceRange get selectedRange => _selectedRange;

  UserProfile? get profile => _profile;
  SubscriptionRecord? get activeSubscription => _activeSubscription;
  WalletSummary? get walletSummary => _walletSummary;
  List<InvestmentRecord> get investments => _investments;
  List<PerformanceRecord> get performanceHistory => _performanceHistory;
  List<NotificationItem> get notifications => _notifications;
  List<ActivityItem> get activityFeed => _activityFeed;

  /// Time-of-day greeting with the investor's first name when available.
  String greetingFor(DateTime now) {
    final hour = now.hour;
    final prefix = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final firstName = _profile?.firstName.trim() ?? '';
    return firstName.isEmpty ? prefix : '$prefix, $firstName';
  }

  String get userInitials => _profile?.initials ?? '';

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  bool get hasActiveSubscription => _activeSubscription?.isActive ?? false;

  bool get isSubscriptionExpired =>
      _activeSubscription != null && !_activeSubscription!.isActive;

  double? get currentEquity => _walletSummary?.equityFor(_selectedCurrency);

  double? get reportedProfitLoss =>
      _walletSummary?.profitLossFor(_selectedCurrency);

  double? get investmentCapital =>
      _walletSummary?.allocatedFor(_selectedCurrency);

  double? get availableWallet =>
      _walletSummary?.availableFor(_selectedCurrency);

  double? get pendingWithdrawals =>
      _walletSummary?.pendingWithdrawalsFor(_selectedCurrency);

  int get activeInvestmentsCount =>
      _investments.where((i) => i.status == InvestmentStatus.active).length;

  int get maturedInvestmentsCount => _investments
      .where(
        (i) =>
            i.status == InvestmentStatus.matured ||
            i.status == InvestmentStatus.completed,
      )
      .length;

  DateTime? get nextMaturityDate {
    final active = _investments
        .where((i) => i.status == InvestmentStatus.active)
        .toList()
      ..sort((a, b) => a.maturityDate.compareTo(b.maturityDate));
    return active.isEmpty ? null : active.first.maturityDate;
  }

  bool get showNewAccountOnboarding {
    if (_dismissedNewAccountOnboarding) return false;
    final availableNgn = _walletSummary?.availableNgn ?? 0;
    final availableUsd = _walletSummary?.availableUsd ?? 0;
    return _investments.isEmpty &&
        !hasActiveSubscription &&
        availableNgn == 0 &&
        availableUsd == 0 &&
        _activityFeed.isEmpty;
  }

  List<PerformanceRecord> get filteredPerformanceRecords {
    final days = _selectedRange.days;
    final cutoff =
        days == null ? null : DateTime.now().subtract(Duration(days: days));

    final filtered = _performanceHistory.where((record) {
      if (record.currency != null && record.currency != _selectedCurrency) {
        return false;
      }
      if (cutoff != null && record.tradingDate.isBefore(cutoff)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.tradingDate.compareTo(b.tradingDate));

    return filtered;
  }

  List<XfxChartPoint> get performanceChartPoints {
    final records = filteredPerformanceRecords;
    if (records.isEmpty) return const [];

    double cumulative = investmentCapital ?? 0;
    final hasAmounts = records.any((r) => r.investmentImpactAmount != null);

    return records.map((record) {
      if (hasAmounts) {
        cumulative += record.investmentImpactAmount ?? 0;
      } else {
        cumulative += record.dailyPercentage;
      }
      return XfxChartPoint(
        label: AppFormatters.formatShortDate(record.tradingDate),
        value: cumulative,
      );
    }).toList();
  }

  String? get performanceDateRangeLabel {
    final records = filteredPerformanceRecords;
    if (records.isEmpty) return null;
    if (records.length == 1) {
      return AppFormatters.formatDate(records.first.tradingDate);
    }
    return '${AppFormatters.formatShortDate(records.first.tradingDate)} – '
        '${AppFormatters.formatDate(records.last.tradingDate)}';
  }

  ActivityItem? get latestActivity =>
      _activityFeed.isEmpty ? null : _activityFeed.first;

  void start() {
    _cancelSubscriptions();
    _status = DashboardStatus.loading;
    _error = null;
    _profileLoaded = false;
    _subscriptionLoaded = false;
    _walletLoaded = false;
    _investmentsLoaded = false;
    _performanceLoaded = false;
    notifyListeners();

    _subscriptions.addAll([
      userRepository.watchProfile().listen(
        (data) {
          _profile = data;
          _profileLoaded = true;
          _markReadyIfCoreLoaded();
        },
        onError: _handleStreamError,
      ),
      subscriptionRepository.watchActiveSubscription().listen(
        (data) {
          _activeSubscription = data;
          _subscriptionLoaded = true;
          _markReadyIfCoreLoaded();
        },
        onError: _handleStreamError,
      ),
      walletRepository.watchWalletSummary().listen(
        (data) {
          _walletSummary = data;
          _walletLoaded = true;
          _markReadyIfCoreLoaded();
        },
        onError: _handleStreamError,
      ),
      investmentRepository.watchInvestments().listen(
        (data) {
          _investments = data;
          _investmentsLoaded = true;
          _markReadyIfCoreLoaded();
        },
        onError: _handleStreamError,
      ),
      performanceRepository.watchPerformanceHistory().listen(
        (data) {
          _performanceHistory = data;
          _performanceLoaded = true;
          _markReadyIfCoreLoaded();
        },
        onError: _handleStreamError,
      ),
      notificationsActivityRepository.watchNotifications().listen(
        (data) {
          _notifications = data;
          notifyListeners();
        },
        onError: (_) {
          // Non-critical feed error; keep overview responsive.
        },
      ),
      notificationsActivityRepository.watchActivityFeed().listen(
        (data) {
          _activityFeed = data;
          notifyListeners();
        },
        onError: (_) {
          // Non-critical feed error; keep overview responsive.
        },
      ),
    ]);
  }

  void _markReadyIfCoreLoaded() {
    if (_profileLoaded &&
        _subscriptionLoaded &&
        _walletLoaded &&
        _investmentsLoaded &&
        _performanceLoaded) {
      _status = DashboardStatus.ready;
      _error = null;
      _hasCachedOverview = true;
    }
    notifyListeners();
  }

  void _handleStreamError(Object error) {
    _error = AppException.from(error);
    _status = DashboardStatus.error;
    notifyListeners();
  }

  Future<void> refresh() async {
    start();
  }

  void viewLastOverview() {
    if (!_hasCachedOverview) return;
    _status = DashboardStatus.ready;
    _error = null;
    notifyListeners();
  }

  void dismissNewAccountOnboarding() {
    _dismissedNewAccountOnboarding = true;
    notifyListeners();
  }

  void setCurrency(AppCurrency currency) {
    if (_selectedCurrency == currency) return;
    _selectedCurrency = currency;
    notifyListeners();
  }

  void setPerformanceRange(PerformanceRange range) {
    if (_selectedRange == range) return;
    _selectedRange = range;
    notifyListeners();
  }

  void _cancelSubscriptions() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }
}
