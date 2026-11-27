import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseNotificationsActivityRepository
    implements NotificationsActivityRepository {
  FirebaseNotificationsActivityRepository(this._firebase);

  final FirebaseService _firebase;

  NotificationCategory _parseCategory(String? raw) {
    return NotificationCategory.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => NotificationCategory.financial,
    );
  }

  NotificationItem _notificationFromMap(
      String id, Map<String, dynamic> data) {
    return NotificationItem(
      id: id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      category: _parseCategory(data['category'] as String?),
      isRead: data['isRead'] as bool? ?? false,
      createdAt: FirebaseService.parseDateTime(data['createdAt']),
      relatedRoute: data['relatedRoute'] as String?,
      relatedId: data['relatedId'] as String?,
    );
  }

  ActivityItem _activityFromMap(String id, Map<String, dynamic> data) {
    return ActivityItem(
      id: id,
      title: data['title'] as String? ?? '',
      subtitle: data['subtitle'] as String? ?? '',
      category: data['category'] as String? ?? 'financial',
      createdAt: FirebaseService.parseDateTime(data['createdAt']),
      amountLabel: data['amountLabel'] as String?,
      relatedId: data['relatedId'] as String?,
    );
  }

  @override
  Stream<List<NotificationItem>> watchNotifications() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => _notificationFromMap(d.id, d.data()))
              .toList(),
        );
  }

  @override
  Stream<List<ActivityItem>> watchActivityFeed() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('activity_feed')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => _activityFromMap(d.id, d.data()))
              .toList(),
        );
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _firebase.firestore
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      throw AppException.from(e);
    }
  }

  @override
  Future<void> markAllNotificationsRead() async {
    try {
      final uid = _firebase.requireUid();
      final unread = await _firebase.firestore
          .collection('notifications')
          .where('userId', isEqualTo: uid)
          .where('isRead', isEqualTo: false)
          .get();
      if (unread.docs.isEmpty) return;
      final batch = _firebase.firestore.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      throw AppException.from(e);
    }
  }
}
