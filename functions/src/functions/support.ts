import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue, Timestamp } from '../config/firebase';
import { requireAuth } from '../utils/helpers';

export type SupportStatus = 'open' | 'resolved';
export type SupportSenderRole = 'user' | 'admin';

export function validateSupportSubject(raw: unknown): string {
  const subject = typeof raw === 'string' ? raw.trim() : '';
  if (subject.length < 3 || subject.length > 150) {
    throw new HttpsError(
      'invalid-argument',
      'Subject must be between 3 and 150 characters.'
    );
  }
  return subject;
}

export function validateSupportMessage(
  raw: unknown,
  minLen = 1,
  maxLen = 2000
): string {
  const body = typeof raw === 'string' ? raw.trim() : '';
  if (body.length < minLen || body.length > maxLen) {
    throw new HttpsError(
      'invalid-argument',
      `Message must be between ${minLen} and ${maxLen} characters.`
    );
  }
  return body;
}

export function validateSupportStatus(raw: unknown): SupportStatus {
  if (raw === 'open' || raw === 'resolved') {
    return raw;
  }
  throw new HttpsError('invalid-argument', 'Status must be open or resolved.');
}

export function buildMessagePreview(body: string, maxLen = 140): string {
  const compact = body.replace(/\s+/g, ' ').trim();
  if (compact.length <= maxLen) return compact;
  return `${compact.slice(0, maxLen - 1)}…`;
}

export async function createSupportConversationRecord(params: {
  uid: string;
  subject: string;
  message: string;
  category?: string | null;
  reference?: string | null;
}): Promise<{ conversationId: string; status: SupportStatus }> {
  const userSnap = await db.collection('users').doc(params.uid).get();
  const userData = userSnap.exists ? userSnap.data()! : {};
  const userDisplayName =
    `${userData.firstName ?? ''} ${userData.lastName ?? ''}`.trim() ||
    String(userData.email ?? 'Investor');
  const userEmail = String(userData.email ?? '');

  const nowTs = Timestamp.now();
  const convRef = db.collection('support_conversations').doc();
  const msgRef = convRef.collection('messages').doc();

  const category =
    typeof params.category === 'string' && params.category.trim().length > 0
      ? params.category.trim().slice(0, 60)
      : null;
  const reference =
    typeof params.reference === 'string' && params.reference.trim().length > 0
      ? params.reference.trim().slice(0, 100)
      : null;

  const batch = db.batch();
  batch.set(convRef, {
    userId: params.uid,
    userDisplayName,
    userEmail,
    subject: params.subject,
    category,
    reference,
    status: 'open' as SupportStatus,
    unreadByAdminCount: 1,
    unreadByUserCount: 0,
    lastMessagePreview: buildMessagePreview(params.message),
    lastMessageAt: nowTs,
    lastMessageSenderRole: 'user' as SupportSenderRole,
    createdAt: nowTs,
    updatedAt: nowTs,
    resolvedAt: null,
    resolvedBy: null,
  });

  batch.set(msgRef, {
    senderId: params.uid,
    senderRole: 'user' as SupportSenderRole,
    senderName: userDisplayName,
    body: params.message,
    createdAt: nowTs,
  });

  await batch.commit();
  return { conversationId: convRef.id, status: 'open' };
}

export const createSupportConversation = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as {
    subject?: unknown;
    message?: unknown;
    category?: unknown;
    reference?: unknown;
  };

  const subject = validateSupportSubject(data.subject);
  const message = validateSupportMessage(data.message, 3, 2000);
  const category = typeof data.category === 'string' ? data.category : null;
  const reference = typeof data.reference === 'string' ? data.reference : null;

  return createSupportConversationRecord({
    uid,
    subject,
    message,
    category,
    reference,
  });
});

export const sendSupportMessage = onCall(async (request) => {
  const uid = requireAuth(request);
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
  const [convSnap, userSnap] = await Promise.all([
    convRef.get(),
    db.collection('users').doc(uid).get(),
  ]);

  if (!convSnap.exists) {
    throw new HttpsError('not-found', 'Support conversation not found.');
  }
  const conv = convSnap.data()!;
  if (conv.userId !== uid) {
    throw new HttpsError(
      'permission-denied',
      'You do not have access to this support conversation.'
    );
  }

  const userData = userSnap.exists ? userSnap.data()! : {};
  const senderName =
    `${userData.firstName ?? ''} ${userData.lastName ?? ''}`.trim() ||
    String(conv.userDisplayName ?? userData.email ?? 'Investor');

  const nowTs = Timestamp.now();
  const msgRef = convRef.collection('messages').doc();

  const batch = db.batch();
  batch.set(msgRef, {
    senderId: uid,
    senderRole: 'user' as SupportSenderRole,
    senderName,
    body,
    createdAt: nowTs,
  });

  batch.update(convRef, {
    status: 'open' as SupportStatus,
    unreadByAdminCount: FieldValue.increment(1),
    lastMessagePreview: buildMessagePreview(body),
    lastMessageAt: nowTs,
    lastMessageSenderRole: 'user' as SupportSenderRole,
    updatedAt: nowTs,
    resolvedAt: null,
    resolvedBy: null,
  });

  await batch.commit();
  return { messageId: msgRef.id, status: 'open' as const };
});

export const markSupportConversationRead = onCall(async (request) => {
  const uid = requireAuth(request);
  const data = (request.data ?? {}) as { conversationId?: unknown };

  const conversationId =
    typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
  if (!conversationId) {
    throw new HttpsError('invalid-argument', 'conversationId is required.');
  }

  const convRef = db.collection('support_conversations').doc(conversationId);
  const convSnap = await convRef.get();
  if (!convSnap.exists) {
    throw new HttpsError('not-found', 'Support conversation not found.');
  }
  if (convSnap.data()!.userId !== uid) {
    throw new HttpsError(
      'permission-denied',
      'You do not have access to this support conversation.'
    );
  }

  await convRef.update({
    unreadByUserCount: 0,
    updatedAt: Timestamp.now(),
  });

  return { ok: true as const };
});
