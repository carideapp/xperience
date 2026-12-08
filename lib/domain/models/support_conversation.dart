import 'package:equatable/equatable.dart';

DateTime _defaultParseDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    final parsed = DateTime.tryParse(value.trim());
    if (parsed != null) return parsed;
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String? _parseOptionalString(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Real-time support conversation thread synced with Firestore
/// `support_conversations/{id}` and Cloud Functions.
class SupportConversation extends Equatable {
  const SupportConversation({
    required this.id,
    required this.userId,
    required this.subject,
    this.category,
    this.reference,
    required this.status,
    required this.unreadByUserCount,
    required this.lastMessagePreview,
    required this.lastMessageAt,
    required this.lastMessageSenderRole,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SupportConversation.fromMap(
    String id,
    Map<String, dynamic> data, {
    DateTime Function(dynamic value)? dateParser,
  }) {
    final parseDate = dateParser ?? _defaultParseDateTime;
    final rawStatus = (data['status'] as String?)?.trim().toLowerCase();
    final rawSenderRole =
        (data['lastMessageSenderRole'] as String?)?.trim().toLowerCase();

    return SupportConversation(
      id: id,
      userId: data['userId'] as String? ?? '',
      subject: (data['subject'] as String? ?? '').trim(),
      category: _parseOptionalString(data['category']),
      reference: _parseOptionalString(data['reference']),
      status: rawStatus == 'resolved' ? 'resolved' : 'open',
      unreadByUserCount: _parseInt(data['unreadByUserCount']),
      lastMessagePreview: (data['lastMessagePreview'] as String? ?? '').trim(),
      lastMessageAt: parseDate(data['lastMessageAt']),
      lastMessageSenderRole: rawSenderRole == 'admin' ? 'admin' : 'user',
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
    );
  }

  final String id;
  final String userId;
  final String subject;
  final String? category;
  final String? reference;
  final String status; // 'open' | 'resolved'
  final int unreadByUserCount;
  final String lastMessagePreview;
  final DateTime lastMessageAt;
  final String lastMessageSenderRole; // 'user' | 'admin'
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isResolved => status.toLowerCase() == 'resolved';
  bool get isOpen => !isResolved;
  bool get hasUnread => unreadByUserCount > 0;

  @override
  List<Object?> get props => [
        id,
        userId,
        subject,
        category,
        reference,
        status,
        unreadByUserCount,
        lastMessagePreview,
        lastMessageAt,
        lastMessageSenderRole,
        createdAt,
        updatedAt,
      ];
}

/// Individual message within `support_conversations/{id}/messages/{msgId}`.
class SupportMessage extends Equatable {
  const SupportMessage({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.senderName,
    required this.body,
    required this.createdAt,
  });

  factory SupportMessage.fromMap(
    String id,
    Map<String, dynamic> data, {
    DateTime Function(dynamic value)? dateParser,
  }) {
    final parseDate = dateParser ?? _defaultParseDateTime;
    final rawRole = (data['senderRole'] as String?)?.trim().toLowerCase();

    return SupportMessage(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      senderRole: rawRole == 'admin' ? 'admin' : 'user',
      senderName: (data['senderName'] as String? ?? '').trim(),
      body: (data['body'] as String? ?? '').trim(),
      createdAt: parseDate(data['createdAt']),
    );
  }

  final String id;
  final String senderId;
  final String senderRole; // 'user' | 'admin'
  final String senderName;
  final String body;
  final DateTime createdAt;

  bool get isAdmin => senderRole.toLowerCase() == 'admin';
  bool get isUser => !isAdmin;

  @override
  List<Object?> get props => [
        id,
        senderId,
        senderRole,
        senderName,
        body,
        createdAt,
      ];
}
