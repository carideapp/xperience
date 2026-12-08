import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { auth, db, FieldValue, Timestamp } from '../config/firebase';
import { writeNotification } from '../utils/helpers';
import {
  buildMessagePreview,
  SupportSenderRole,
  SupportStatus,
  validateSupportMessage,
  validateSupportStatus,
} from '../functions/support';
import {
  hasAdminPermission,
  requireAdminPermission,
  toIso,
  writeAdminAuditLog,
} from './rbac';

function mapConversationDoc(
  doc: FirebaseFirestore.DocumentSnapshot
) {
  const d = doc.data() ?? {};
  return {
    id: doc.id,
    userId: String(d.userId ?? ''),
    userDisplayName: String(d.userDisplayName ?? 'Investor'),
    userEmail: String(d.userEmail ?? ''),
    subject: String(d.subject ?? ''),
    category: (d.category as string | null) ?? null,
    reference: (d.reference as string | null) ?? null,
    status: (d.status === 'resolved' ? 'resolved' : 'open') as SupportStatus,
    unreadByAdminCount: Number(d.unreadByAdminCount ?? 0),
    unreadByUserCount: Number(d.unreadByUserCount ?? 0),
    lastMessagePreview: String(d.lastMessagePreview ?? ''),
    lastMessageAt: toIso(d.lastMessageAt),
    lastMessageSenderRole: (d.lastMessageSenderRole === 'admin'
      ? 'admin'
      : 'user') as SupportSenderRole,
    createdAt: toIso(d.createdAt),
    updatedAt: toIso(d.updatedAt),
    resolvedAt: toIso(d.resolvedAt),
    resolvedBy: (d.resolvedBy as string | null) ?? null,
  };
}

export const adminListSupportConversations = onCall(async (request) => {
  requireAdminPermission(request, 'view_support');
  const params = (request.data ?? {}) as {
    status?: string;
    search?: string;
  };

  const snap = await db
    .collection('support_conversations')
    .orderBy('lastMessageAt', 'desc')
    .limit(500)
    .get();

  let openCount = 0;
  let totalUnreadByAdmin = 0;

  const allItems = snap.docs.map((doc) => {
    const item = mapConversationDoc(doc);
    if (item.status === 'open') {
      openCount += 1;
    }
    totalUnreadByAdmin += item.unreadByAdminCount;
    return item;
  });

  const search = params.search?.trim().toLowerCase() ?? '';
  const statusFilter =
    params.status === 'open' || params.status === 'resolved'
      ? params.status
      : null;

  const items = allItems.filter((item) => {
    if (statusFilter && item.status !== statusFilter) return false;
    if (search) {
      const hay = [
        item.id,
        item.userId,
        item.userDisplayName,
        item.userEmail,
        item.subject,
        item.category ?? '',
        item.reference ?? '',
        item.lastMessagePreview,
      ]
        .join(' ')
        .toLowerCase();
      if (!hay.includes(search)) return false;
    }
    return true;
  });

  return { items, openCount, totalUnreadByAdmin };
});

export const adminGetSupportConversation = onCall(async (request) => {
  const { role } = requireAdminPermission(request, 'view_support');
  const data = (request.data ?? {}) as { conversationId?: unknown };
  const conversationId =
    typeof data.conversationId === 'string' ? data.conversationId.trim() : '';

  if (!conversationId) {
    throw new HttpsError('invalid-argument', 'conversationId is required.');
  }

  const convRef = db.collection('support_conversations').doc(conversationId);
  const [convSnap, messagesSnap] = await Promise.all([
    convRef.get(),
    convRef.collection('messages').orderBy('createdAt', 'asc').get(),
  ]);

  if (!convSnap.exists) {
    throw new HttpsError('not-found', 'Support conversation not found.');
  }

  const conversation = mapConversationDoc(convSnap);

  if (
    hasAdminPermission(role, 'manage_support') &&
    conversation.unreadByAdminCount > 0
  ) {
    await convRef.update({
      unreadByAdminCount: 0,
      updatedAt: Timestamp.now(),
    });
    conversation.unreadByAdminCount = 0;
  }

  const messages = messagesSnap.docs.map((doc) => {
    const d = doc.data();
    return {
      id: doc.id,
      senderId: String(d.senderId ?? ''),
      senderRole: (d.senderRole === 'admin' ? 'admin' : 'user') as SupportSenderRole,
      senderName: String(d.senderName ?? ''),
      body: String(d.body ?? ''),
      createdAt: toIso(d.createdAt),
    };
  });

  return { conversation, messages };
});

export const adminReplySupportConversation = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(
    request,
    'manage_support'
  );
  const data = (request.data ?? {}) as {
    conversationId?: unknown;
    message?: unknown;
  };

  const conversationId =
    typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
  if (!conversationId) {
    throw new HttpsError('invalid-argument', 'conversationId is required.');
  }
  const body = validateSupportMessage(data.message, 1, 2000);

  const convRef = db.collection('support_conversations').doc(conversationId);
  const convSnap = await convRef.get();
  if (!convSnap.exists) {
    throw new HttpsError('not-found', 'Support conversation not found.');
  }
  const conv = convSnap.data()!;
  const targetUserId = String(conv.userId ?? '');

  let senderName = 'XperienceFx Support';
  try {
    const adminUser = await auth.getUser(actorUid);
    senderName = adminUser.displayName?.trim() || adminUser.email || senderName;
  } catch {
    // Fallback to default support display name
  }

  const nowTs = Timestamp.now();
  const msgRef = convRef.collection('messages').doc();

  const batch = db.batch();
  batch.set(msgRef, {
    senderId: actorUid,
    senderRole: 'admin' as SupportSenderRole,
    senderName,
    body,
    createdAt: nowTs,
  });

  batch.update(convRef, {
    unreadByUserCount: FieldValue.increment(1),
    unreadByAdminCount: 0,
    lastMessagePreview: buildMessagePreview(body),
    lastMessageAt: nowTs,
    lastMessageSenderRole: 'admin' as SupportSenderRole,
    updatedAt: nowTs,
  });

  await batch.commit();

  const sideEffects: Promise<unknown>[] = [
    writeAdminAuditLog({
      actorId: actorUid,
      actorRole,
      action: 'support_reply_sent',
      targetCollection: 'support_conversations',
      targetId: conversationId,
      metadata: { messageId: msgRef.id, targetUserId },
    }),
  ];

  if (targetUserId) {
    sideEffects.push(
      writeNotification({
        userId: targetUserId,
        title: `Support Reply: ${String(conv.subject ?? 'Your request')}`,
        body: buildMessagePreview(body, 120),
        category: 'support',
        relatedRoute: `/support/${conversationId}`,
        relatedId: conversationId,
      })
    );
  }

  await Promise.all(sideEffects);

  return { messageId: msgRef.id, ok: true as const };
});

export const adminUpdateSupportStatus = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(
    request,
    'manage_support'
  );
  const data = (request.data ?? {}) as {
    conversationId?: unknown;
    status?: unknown;
    reason?: unknown;
  };

  const conversationId =
    typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
  if (!conversationId) {
    throw new HttpsError('invalid-argument', 'conversationId is required.');
  }
  const status = validateSupportStatus(data.status);
  const reason = typeof data.reason === 'string' ? data.reason.trim() : null;

  const convRef = db.collection('support_conversations').doc(conversationId);
  const convSnap = await convRef.get();
  if (!convSnap.exists) {
    throw new HttpsError('not-found', 'Support conversation not found.');
  }

  const nowTs = Timestamp.now();
  await convRef.update({
    status,
    resolvedAt: status === 'resolved' ? nowTs : null,
    resolvedBy: status === 'resolved' ? actorUid : null,
    updatedAt: nowTs,
  });

  await writeAdminAuditLog({
    actorId: actorUid,
    actorRole,
    action: status === 'resolved' ? 'support_resolved' : 'support_reopened',
    targetCollection: 'support_conversations',
    targetId: conversationId,
    reason,
    metadata: { status },
  });

  return { ok: true as const, status };
});
