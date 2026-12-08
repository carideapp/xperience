import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_error.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';

enum ActivityFilter {
  all('All'),
  financial('Financial'),
  investment('Investments'),
  security('Security');

  const ActivityFilter(this.label);
  final String label;
}

enum NotificationFilter {
  all('All'),
  unread('Unread'),
  financial('Financial'),
  investment('Investment'),
  security('Security');

  const NotificationFilter(this.label);
  final String label;
}

/// ViewModel for the Notifications, Activity, Profile, and Account Settings
/// feature module.
class NotificationsProfileViewModel extends ChangeNotifier {
  NotificationsProfileViewModel({
    required this._notificationsRepository,
    required this._userRepository,
    required this._authRepository,
    this._investmentRepository,
    this._withdrawalRepository,
    this.supportRepository,
    this.packageSubscriptionRepository,
  });

  final NotificationsActivityRepository _notificationsRepository;
  final UserRepository _userRepository;
  final AuthRepository _authRepository;
  final InvestmentRepository? _investmentRepository;
  final WithdrawalRepository? _withdrawalRepository;
  final SupportRepository? supportRepository;
  final PackageSubscriptionRepository? packageSubscriptionRepository;

  StreamSubscription<List<NotificationItem>>? _notificationsSub;
  StreamSubscription<List<ActivityItem>>? _activitySub;
  StreamSubscription<UserProfile?>? _profileSub;
  StreamSubscription<List<InvestmentRecord>>? _investmentsSub;
  StreamSubscription<List<WithdrawalRecord>>? _withdrawalsSub;
  StreamSubscription<List<SupportConversation>>? _supportSub;
  StreamSubscription<PlatformConfig?>? _platformConfigSub;

  // Notifications state
  List<NotificationItem> _notifications = const [];
  bool _notificationsLoading = true;
  AppException? _notificationsError;
  NotificationFilter _notificationFilter = NotificationFilter.all;
  String _notificationSearchQuery = '';
  bool _justMarkedAllRead = false;

  // Activity state
  List<ActivityItem> _activities = const [];
  bool _activityLoading = true;
  AppException? _activityError;
  ActivityFilter _activityFilter = ActivityFilter.all;

  // Profile state
  UserProfile? _profile;
  bool _profileLoading = true;
  AppException? _profileError;

  // Account closure context (live counts when repositories are provided)
  int? _activeInvestmentsCount;
  int? _pendingWithdrawalsCount;

  // Support conversations & platform settings context
  List<SupportConversation> _supportConversations = const [];
  PlatformConfig? _platformConfig;

  // Mutation state
  bool _isSubmitting = false;
  AppException? _actionError;

  // Getters
  List<NotificationItem> get allNotifications => _notifications;
  bool get notificationsLoading => _notificationsLoading;
  AppException? get notificationsError => _notificationsError;
  NotificationFilter get notificationFilter => _notificationFilter;
  String get notificationSearchQuery => _notificationSearchQuery;
  bool get justMarkedAllRead => _justMarkedAllRead;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  List<NotificationItem> get filteredNotifications {
    Iterable<NotificationItem> items = _notifications;
    items = switch (_notificationFilter) {
      NotificationFilter.all => items,
      NotificationFilter.unread => items.where((n) => !n.isRead),
      NotificationFilter.financial => items.where(
          (n) =>
              n.category == NotificationCategory.financial ||
              n.category == NotificationCategory.subscription,
        ),
      NotificationFilter.investment =>
        items.where((n) => n.category == NotificationCategory.investment),
      NotificationFilter.security =>
        items.where((n) => n.category == NotificationCategory.security),
    };

    final query = _notificationSearchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      items = items.where(
        (n) =>
            n.title.toLowerCase().contains(query) ||
            n.body.toLowerCase().contains(query),
      );
    }

    final list = items.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  bool get hasActiveNotificationFilters =>
      _notificationFilter != NotificationFilter.all ||
      _notificationSearchQuery.trim().isNotEmpty;

  List<ActivityItem> get allActivities => _activities;
  bool get activityLoading => _activityLoading;
  AppException? get activityError => _activityError;
  ActivityFilter get activityFilter => _activityFilter;

  List<ActivityItem> get filteredActivities {
    Iterable<ActivityItem> items = _activities;
    items = switch (_activityFilter) {
      ActivityFilter.all => items,
      ActivityFilter.financial => items.where(
          (a) =>
              a.category == 'deposit' ||
              a.category == 'withdrawal' ||
              a.category == 'subscription',
        ),
      ActivityFilter.investment => items.where(
          (a) => a.category == 'investment' || a.category == 'performance',
        ),
      ActivityFilter.security =>
        items.where((a) => a.category == 'security'),
    };
    final list = items.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  UserProfile? get profile => _profile;
  bool get profileLoading => _profileLoading;
  AppException? get profileError => _profileError;

  int? get activeInvestmentsCount => _activeInvestmentsCount;
  int? get pendingWithdrawalsCount => _pendingWithdrawalsCount;

  List<SupportConversation> get supportConversations => _supportConversations;
  int get unreadSupportCount =>
      _supportConversations.fold(0, (sum, c) => sum + c.unreadByUserCount);
  PlatformConfig? get platformConfig => _platformConfig;

  bool get isSubmitting => _isSubmitting;
  AppException? get actionError => _actionError;

  void startListening() {
    _listenNotifications();
    _listenActivity();
    _listenProfile();
    _listenClosureContext();
    _listenSupportAndConfig();
  }

  /// Starts the notifications stream if it has not been subscribed yet.
  void ensureNotificationsListening() {
    if (_notificationsSub == null) {
      _listenNotifications();
    }
  }

  /// Starts the activity feed stream if it has not been subscribed yet.
  void ensureActivityListening() {
    if (_activitySub == null) {
      _listenActivity();
    }
  }

  void refreshNotifications() {
    _listenNotifications();
  }

  void refreshActivity() {
    _listenActivity();
  }

  void refreshProfile() {
    _listenProfile();
  }

  void _listenNotifications() {
    _notificationsSub?.cancel();
    _notificationsLoading = true;
    _notificationsError = null;
    notifyListeners();

    _notificationsSub = _notificationsRepository.watchNotifications().listen(
      (items) {
        _notifications = items;
        _notificationsLoading = false;
        _notificationsError = null;
        if (items.any((n) => !n.isRead)) {
          _justMarkedAllRead = false;
        }
        notifyListeners();
      },
      onError: (Object error) {
        _notificationsLoading = false;
        _notificationsError = AppException.from(error);
        notifyListeners();
      },
    );
  }

  void _listenActivity() {
    _activitySub?.cancel();
    _activityLoading = true;
    _activityError = null;
    notifyListeners();

    _activitySub = _notificationsRepository.watchActivityFeed().listen(
      (items) {
        _activities = items;
        _activityLoading = false;
        _activityError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _activityLoading = false;
        _activityError = AppException.from(error);
        notifyListeners();
      },
    );
  }

  void _listenProfile() {
    _profileSub?.cancel();
    _profileLoading = true;
    _profileError = null;
    notifyListeners();

    _profileSub = _userRepository.watchProfile().listen(
      (userProfile) {
        _profile = userProfile;
        _profileLoading = false;
        _profileError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _profileLoading = false;
        _profileError = AppException.from(error);
        notifyListeners();
      },
    );
  }

  void _listenClosureContext() {
    if (_investmentRepository != null) {
      _investmentsSub?.cancel();
      _investmentsSub = _investmentRepository.watchInvestments().listen(
        (items) {
          _activeInvestmentsCount =
              items.where((i) => i.status == InvestmentStatus.active).length;
          notifyListeners();
        },
        onError: (_) {},
      );
    }
    if (_withdrawalRepository != null) {
      _withdrawalsSub?.cancel();
      _withdrawalsSub = _withdrawalRepository.watchWithdrawals().listen(
        (items) {
          _pendingWithdrawalsCount = items
              .where(
                (w) =>
                    w.status == WithdrawalStatus.requested ||
                    w.status == WithdrawalStatus.underReview ||
                    w.status == WithdrawalStatus.approved ||
                    w.status == WithdrawalStatus.processing,
              )
              .length;
          notifyListeners();
        },
        onError: (_) {},
      );
    }
  }

  void _listenSupportAndConfig() {
    if (supportRepository != null) {
      _supportSub?.cancel();
      _supportSub = supportRepository!.watchConversations().listen(
        (items) {
          _supportConversations = items;
          notifyListeners();
        },
        onError: (_) {},
      );
    }
    if (packageSubscriptionRepository != null) {
      _platformConfigSub?.cancel();
      _platformConfigSub =
          packageSubscriptionRepository!.watchPlatformConfig().listen(
        (config) {
          _platformConfig = config;
          notifyListeners();
        },
        onError: (_) {},
      );
    }
  }

  void setActivityFilter(ActivityFilter filter) {
    if (_activityFilter == filter) return;
    _activityFilter = filter;
    notifyListeners();
  }

  void setNotificationFilter(NotificationFilter filter) {
    if (_notificationFilter == filter) return;
    _notificationFilter = filter;
    _justMarkedAllRead = false;
    notifyListeners();
  }

  void setNotificationSearchQuery(String query) {
    if (_notificationSearchQuery == query) return;
    _notificationSearchQuery = query;
    notifyListeners();
  }

  void clearNotificationFilters() {
    _notificationFilter = NotificationFilter.all;
    _notificationSearchQuery = '';
    _justMarkedAllRead = false;
    notifyListeners();
  }

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    notifyListeners();
  }

  Future<bool> markNotificationRead(String notificationId) {
    return _runAction(() async {
      await _notificationsRepository.markNotificationRead(notificationId);
    });
  }

  Future<bool> markAllNotificationsRead() {
    return _runAction(() async {
      await _notificationsRepository.markAllNotificationsRead();
      _justMarkedAllRead = true;
    });
  }

  Future<bool> updatePersonalInfo({
    required String firstName,
    required String lastName,
    required String country,
    String? address,
  }) {
    return _runAction(() async {
      await _userRepository.updatePersonalInfo(
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        country: country.trim(),
        address: address?.trim().isEmpty ?? true ? null : address!.trim(),
      );
    });
  }

  Future<bool> requestEmailChange(String newEmail) {
    return _runAction(() async {
      await _userRepository.requestEmailChange(newEmail.trim());
    });
  }

  Future<bool> resendEmailVerification() {
    return _runAction(() async {
      await _authRepository.sendEmailVerification();
    });
  }

  Future<bool?> checkEmailVerified() async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();
    try {
      return await _authRepository.checkEmailVerified();
    } catch (e) {
      _actionError = AppException.from(e);
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> requestPhoneChangeAndSendOtp(String newPhone) {
    return _runAction(() async {
      final trimmed = newPhone.trim();
      await _userRepository.requestPhoneChange(trimmed);
      await _authRepository.sendPhoneOtp(trimmed);
    });
  }

  Future<bool> resendPhoneOtp(String phoneNumber) {
    return _runAction(() async {
      await _authRepository.sendPhoneOtp(phoneNumber.trim());
    });
  }

  Future<bool> verifyPhoneOtp(String otpCode) {
    return _runAction(() async {
      await _authRepository.verifyPhoneOtp(otpCode.trim());
    });
  }

  Future<bool> updateNotificationPreferences(NotificationPreferences prefs) {
    return _runAction(() async {
      await _userRepository.updateNotificationPreferences(prefs);
    });
  }

  Future<bool> updatePreferredLanguage(String languageCode) {
    return _runAction(() async {
      await _userRepository.updatePreferredLanguage(languageCode);
    });
  }

  Future<bool> submitSupportRequest({
    required String subject,
    required String message,
  }) {
    return _runAction(() async {
      await _userRepository.submitSupportRequest(
        subject: subject.trim(),
        message: message.trim(),
      );
    });
  }

  Future<String?> createSupportConversation({
    required String subject,
    required String message,
    String? category,
    String? reference,
    SupportRepository? repositoryOverride,
  }) async {
    final repo = repositoryOverride ?? supportRepository;
    if (repo == null) {
      _actionError = const AppException(
        kind: AppErrorKind.unconfigured,
        message: 'Support messaging is currently unavailable.',
      );
      notifyListeners();
      return null;
    }
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();
    try {
      return await repo.createConversation(
        subject: subject.trim(),
        message: message.trim(),
        category: category,
        reference: reference,
      );
    } catch (e) {
      _actionError = AppException.from(e);
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> requestAccountClosure(String reason) {
    return _runAction(() async {
      await _userRepository.requestAccountClosure(reason.trim());
    });
  }

  Future<bool> signOut() {
    return _runAction(() async {
      await _authRepository.signOut();
    });
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _actionError = AppException.from(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _notificationsSub?.cancel();
    _activitySub?.cancel();
    _profileSub?.cancel();
    _investmentsSub?.cancel();
    _withdrawalsSub?.cancel();
    _supportSub?.cancel();
    _platformConfigSub?.cancel();
    super.dispose();
  }
}
