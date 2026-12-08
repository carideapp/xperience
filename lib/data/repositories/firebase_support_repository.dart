import '../../core/utils/app_error.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../services/firebase_service.dart';

class FirebaseSupportRepository implements SupportRepository {
  FirebaseSupportRepository(this._firebase);

  final FirebaseService _firebase;

  @override
  Stream<List<SupportConversation>> watchConversations() {
    final uid = _firebase.auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firebase.firestore
        .collection('support_conversations')
        .where('userId', isEqualTo: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => SupportConversation.fromMap(
                  doc.id,
                  doc.data(),
                  dateParser: FirebaseService.parseDateTime,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Stream<List<SupportMessage>> watchMessages(String conversationId) {
    final trimmedId = conversationId.trim();
    if (trimmedId.isEmpty) return Stream.value(const []);
    return _firebase.firestore
        .collection('support_conversations')
        .doc(trimmedId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => SupportMessage.fromMap(
                  doc.id,
                  doc.data(),
                  dateParser: FirebaseService.parseDateTime,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<String> createConversation({
    required String subject,
    required String message,
    String? category,
    String? reference,
  }) async {
    final payload = <String, dynamic>{
      'subject': subject.trim(),
      'message': message.trim(),
    };
    final trimmedCategory = category?.trim();
    if (trimmedCategory != null && trimmedCategory.isNotEmpty) {
      payload['category'] = trimmedCategory;
    }
    final trimmedReference = reference?.trim();
    if (trimmedReference != null && trimmedReference.isNotEmpty) {
      payload['reference'] = trimmedReference;
    }

    final res = await _firebase.callFunction(
      'createSupportConversation',
      payload,
    );
    final conversationId = (res['conversationId'] as String?)?.trim() ?? '';
    if (conversationId.isEmpty) {
      throw const AppException(
        kind: AppErrorKind.server,
        message:
            'Unable to open support conversation right now. Please try again.',
      );
    }
    return conversationId;
  }

  @override
  Future<String> sendMessage({
    required String conversationId,
    required String message,
  }) async {
    final res = await _firebase.callFunction('sendSupportMessage', {
      'conversationId': conversationId.trim(),
      'message': message.trim(),
    });
    return (res['messageId'] as String?)?.trim() ?? '';
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    final trimmedId = conversationId.trim();
    if (trimmedId.isEmpty) return;
    await _firebase.callFunction('markSupportConversationRead', {
      'conversationId': trimmedId,
    });
  }
}
