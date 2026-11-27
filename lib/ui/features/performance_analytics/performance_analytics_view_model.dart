import 'dart:async';

import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter/foundation.dart';

import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/xfx_line_chart.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

enum PerformanceChartMode {
  daily('Daily'),
  cumulative('Cumulative');

  const PerformanceChartMode(this.label);
  final String label;
}

enum PerformanceChartRange {
  oneWeek('1W', 7),
  oneMonth('1M', 30),
  threeMonths('3M', 90),
  all('All', null);

  const PerformanceChartRange(this.label, this.days);
  final String label;
  final int? days;
}

enum PerformanceResultFilter {
  all('All'),
  positive('Positive'),
  negative('Negative');

  const PerformanceResultFilter(this.label);
  final String label;
}

class PerformanceFilterState {
  const PerformanceFilterState({
    this.dateRange,
    this.packageId,
    this.investmentId,
    this.result = PerformanceResultFilter.all,
  });

  final DateTimeRange? dateRange;
  final String? packageId;
  final String? investmentId;
  final PerformanceResultFilter result;

  bool get isActive =>
      dateRange != null ||
      packageId != null ||
      investmentId != null ||
      result != PerformanceResultFilter.all;

  PerformanceFilterState copyWith({
    DateTimeRange? dateRange,
    bool clearDateRange = false,
    String? packageId,
    bool clearPackageId = false,
    String? investmentId,
    bool clearInvestmentId = false,
    PerformanceResultFilter? result,
  }) {
    return PerformanceFilterState(
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
      packageId: clearPackageId ? null : (packageId ?? this.packageId),
      investmentId:
          clearInvestmentId ? null : (investmentId ?? this.investmentId),
      result: result ?? this.result,
    );
  }
}

/// ViewModel for Performance & Analytics screens.
///
/// Subscribes to [PerformanceRepository], [InvestmentRepository], and
/// [PackageSubscriptionRepository]. Keeps NGN and USD strictly separate
/// and never invents fallback financial figures.
class PerformanceAnalyticsViewModel extends ChangeNotifier {
  PerformanceAnalyticsViewModel({
    required PerformanceRepository performanceRepository,
    required InvestmentRepository investmentRepository,
    required PackageSubscriptionRepository packageSubscriptionRepository,
  })  : _performanceRepository = performanceRepository, // ignore: prefer_initializing_formals
        _investmentRepository = investmentRepository, // ignore: prefer_initializing_formals
        _packageSubscriptionRepository = packageSubscriptionRepository { // ignore: prefer_initializing_formals
    _subscribe();
  }

  final PerformanceRepository _performanceRepository;
  final InvestmentRepository _investmentRepository;
  final PackageSubscriptionRepository _packageSubscriptionRepository;

  StreamSubscription<List<PerformanceRecord>>? _performanceSub;
  StreamSubscription<List<InvestmentRecord>>? _investmentsSub;
  StreamSubscription<List<PackageConfig>>? _packagesSub;

  bool _isLoading = true;
  bool _performanceLoaded = false;
  bool _investmentsLoaded = false;
  AppException? _error;

  List<PerformanceRecord> _allRecords = const [];
  List<InvestmentRecord> _investments = const [];
  List<PackageConfig> _packages = const [];

  AppCurrency _selectedCurrency = AppCurrency.ngn;
  PerformanceChartMode _chartMode = PerformanceChartMode.daily;
  PerformanceChartRange _chartRange = PerformanceChartRange.oneWeek;
  PerformanceFilterState _filters = const PerformanceFilterState();

  bool get isLoading => _isLoading;
  AppException? get error => _error;
  List<PerformanceRecord> get allRecords => _allRecords;
  List<InvestmentRecord> get investments => _investments;
  List<PackageConfig> get packages => _packages;
  AppCurrency get selectedCurrency => _selectedCurrency;
  PerformanceChartMode get chartMode => _chartMode;
  PerformanceChartRange get chartRange => _chartRange;
  PerformanceFilterState get filters => _filters;
  bool get hasActiveFilters => _filters.isActive;

  /// Currencies present across the user's investments and performance records.
  List<AppCurrency> get availableCurrencies {
    final set = <AppCurrency>{};
    for (final inv in _investments) {
      set.add(inv.currency);
    }
    for (final rec in _allRecords) {
      if (rec.currency != null) set.add(rec.currency!);
    }
    if (set.isEmpty) return const [AppCurrency.ngn];
    final list = set.toList();
    list.sort((a, b) => a.index.compareTo(b.index));
    return list;
  }

  /// Investments matching the currently selected currency.
  List<InvestmentRecord> get currencyInvestments => _investments
      .where((inv) => inv.currency == _selectedCurrency)
      .toList();

  /// Approved/revised performance records matching the selected currency
  /// (records without an explicit currency are included when matching the
  /// selected package/investment or when no currency-specific filter applies).
  List<PerformanceRecord> get currencyRecords {
    final currencyInvestmentIds =
        currencyInvestments.map((e) => e.id).toSet();
    return _allRecords.where((rec) {
      if (rec.currency != null) {
        return rec.currency == _selectedCurrency;
      }
      if (rec.investmentId != null && currencyInvestmentIds.isNotEmpty) {
        return currencyInvestmentIds.contains(rec.investmentId);
      }
      return true;
    }).toList();
  }

  /// Records after applying user-selected filters (date range, package,
  /// investment, and positive/negative result).
  List<PerformanceRecord> get filteredRecords {
    final list = currencyRecords.where((rec) {
      if (_filters.dateRange != null) {
        final start = DateTime(
          _filters.dateRange!.start.year,
          _filters.dateRange!.start.month,
          _filters.dateRange!.start.day,
        );
        final end = DateTime(
          _filters.dateRange!.end.year,
          _filters.dateRange!.end.month,
          _filters.dateRange!.end.day,
          23,
          59,
          59,
        );
        final date = rec.tradingDate.toLocal();
        if (date.isBefore(start) || date.isAfter(end)) return false;
      }
      if (_filters.packageId != null && rec.packageId != _filters.packageId) {
        return false;
      }
      if (_filters.investmentId != null &&
          rec.investmentId != _filters.investmentId) {
        return false;
      }
      switch (_filters.result) {
        case PerformanceResultFilter.all:
          break;
        case PerformanceResultFilter.positive:
          if (rec.dailyPercentage <= 0) return false;
        case PerformanceResultFilter.negative:
          if (rec.dailyPercentage >= 0) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) => b.tradingDate.compareTo(a.tradingDate));
    return list;
  }

  /// Records within the selected chart range, sorted chronologically.
  List<PerformanceRecord> get chartRecords {
    final base = filteredRecords;
    if (base.isEmpty) return const [];
    final sorted = [...base]
      ..sort((a, b) => a.tradingDate.compareTo(b.tradingDate));
    final days = _chartRange.days;
    if (days == null) return sorted;

    final anchor = sorted.last.tradingDate.toLocal();
    final cutoff = anchor.subtract(Duration(days: days));
    return sorted
        .where((r) => !r.tradingDate.toLocal().isBefore(cutoff))
        .toList();
  }

  /// Chart data points for [XfxLineChart] in Daily or Cumulative mode.
  List<XfxChartPoint> get chartPoints {
    final records = chartRecords;
    if (records.isEmpty) return const [];

    if (_chartMode == PerformanceChartMode.daily) {
      return records
          .map(
            (r) => XfxChartPoint(
              label: AppFormatters.formatShortDate(r.tradingDate),
              value: r.dailyPercentage,
            ),
          )
          .toList();
    }

    double cumulative = 0;
    return records.map((r) {
      cumulative += r.dailyPercentage;
      return XfxChartPoint(
        label: AppFormatters.formatShortDate(r.tradingDate),
        value: cumulative,
      );
    }).toList();
  }

  /// Total reported profit / loss in [selectedCurrency].
  /// Returns `null` when there are no investments and no impact records.
  double? get totalReportedProfitLoss {
    final invs = currencyInvestments;
    if (invs.isNotEmpty) {
      return invs.fold<double>(0, (sum, i) => sum + i.reportedProfitLoss);
    }
    final impacts = filteredRecords
        .where((r) => r.investmentImpactAmount != null)
        .toList();
    if (impacts.isNotEmpty) {
      return impacts.fold<double>(
        0,
        (sum, r) => sum + (r.investmentImpactAmount ?? 0),
      );
    }
    return null;
  }

  /// Current investment equity in [selectedCurrency].
  double? get currentInvestmentEquity {
    final invs = currencyInvestments;
    if (invs.isEmpty) return null;
    return invs.fold<double>(0, (sum, i) => sum + i.currentEquity);
  }

  /// Cumulative percentage across [filteredRecords].
  double? get cumulativePercentage {
    final records = filteredRecords;
    if (records.isEmpty) return null;
    return records.fold<double>(0, (sum, r) => sum + r.dailyPercentage);
  }

  /// Latest approved performance record (most recent trading date).
  PerformanceRecord? get latestRecord {
    final records = filteredRecords;
    if (records.isEmpty) return null;
    return records.first;
  }

  /// Cumulative percentage for the current calendar month (or latest record's
  /// month if no records exist in the current calendar month).
  ({DateTime month, double? percentage}) get thisMonthSummary {
    final now = DateTime.now();
    final records = filteredRecords;
    if (records.isEmpty) {
      return (month: now, percentage: null);
    }
    final currentMonthRecords = records.where((r) {
      final d = r.tradingDate.toLocal();
      return d.year == now.year && d.month == now.month;
    }).toList();

    if (currentMonthRecords.isEmpty) {
      return (month: now, percentage: null);
    }

    final total = currentMonthRecords.fold<double>(
      0,
      (sum, r) => sum + r.dailyPercentage,
    );
    return (month: now, percentage: total);
  }

  void setCurrency(AppCurrency currency) {
    if (_selectedCurrency == currency) return;
    _selectedCurrency = currency;
    notifyListeners();
  }

  void setChartMode(PerformanceChartMode mode) {
    if (_chartMode == mode) return;
    _chartMode = mode;
    notifyListeners();
  }

  void setChartRange(PerformanceChartRange range) {
    if (_chartRange == range) return;
    _chartRange = range;
    notifyListeners();
  }

  void applyFilters(PerformanceFilterState nextFilters) {
    _filters = nextFilters;
    notifyListeners();
  }

  void clearFilters() {
    if (!_filters.isActive) return;
    _filters = const PerformanceFilterState();
    notifyListeners();
  }

  Future<PerformanceRecord?> fetchRecordById(String id) {
    return _performanceRepository.getPerformanceById(id);
  }

  Future<void> refresh() async {
    _isLoading = true;
    _error = null;
    _performanceLoaded = false;
    _investmentsLoaded = false;
    notifyListeners();
    _subscribe();
  }

  void _subscribe() {
    _performanceSub?.cancel();
    _investmentsSub?.cancel();
    _packagesSub?.cancel();

    _performanceSub = _performanceRepository.watchPerformanceHistory().listen(
      (records) {
        _allRecords = records;
        _performanceLoaded = true;
        _error = null;
        _syncLoading();
      },
      onError: (Object err) {
        _error = AppException.from(err);
        _performanceLoaded = true;
        _isLoading = false;
        notifyListeners();
      },
    );

    _investmentsSub = _investmentRepository.watchInvestments().listen(
      (items) {
        _investments = items;
        _investmentsLoaded = true;
        if (items.isNotEmpty &&
            !availableCurrencies.contains(_selectedCurrency)) {
          _selectedCurrency = availableCurrencies.first;
        }
        _syncLoading();
      },
      onError: (Object err) {
        // Investments enhance equity/impact totals; only surface error if
        // performance stream hasn't already succeeded.
        _investmentsLoaded = true;
        _syncLoading();
      },
    );

    _packagesSub = _packageSubscriptionRepository.watchPackages().listen(
      (items) {
        _packages = items;
        notifyListeners();
      },
      onError: (_) {
        // Packages list is used for filter labels; fall back to record names.
      },
    );
  }

  void _syncLoading() {
    if (_performanceLoaded && _investmentsLoaded) {
      _isLoading = false;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _performanceSub?.cancel();
    _investmentsSub?.cancel();
    _packagesSub?.cancel();
    super.dispose();
  }
}
