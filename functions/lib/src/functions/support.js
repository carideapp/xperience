"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.markSupportConversationRead = exports.sendSupportMessage = exports.createSupportConversation = void 0;
exports.validateSupportSubject = validateSupportSubject;
exports.validateSupportMessage = validateSupportMessage;
exports.validateSupportStatus = validateSupportStatus;
exports.buildMessagePreview = buildMessagePreview;
exports.createSupportConversationRecord = createSupportConversationRecord;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
function validateSupportSubject(raw) {
    const subject = typeof raw === 'string' ? raw.trim() : '';
    if (subject.length < 3 || subject.length > 150) {
        throw new https_1.HttpsError('invalid-argument', 'Subject must be between 3 and 150 characters.');
    }
    return subject;
}
function validateSupportMessage(raw, minLen = 1, maxLen = 2000) {
    const body = typeof raw === 'string' ? raw.trim() : '';
    if (body.length < minLen || body.length > maxLen) {
        throw new https_1.HttpsError('invalid-argument', `Message must be between ${minLen} and ${maxLen} characters.`);
    }
    return body;
}
function validateSupportStatus(raw) {
    if (raw === 'open' || raw === 'resolved') {
        return raw;
    }
    throw new https_1.HttpsError('invalid-argument', 'Status must be open or resolved.');
}
function buildMessagePreview(body, maxLen = 140) {
    const compact = body.replace(/\s+/g, ' ').trim();
    if (compact.length <= maxLen)
        return compact;
    return `${compact.slice(0, maxLen - 1)}…`;
}
async function createSupportConversationRecord(params) {
    const userSnap = await firebase_1.db.collection('users').doc(params.uid).get();
    const userData = userSnap.exists ? userSnap.data() : {};
    const userDisplayName = `${userData.firstName ?? ''} ${userData.lastName ?? ''}`.trim() ||
        String(userData.email ?? 'Investor');
    const userEmail = String(userData.email ?? '');
    const nowTs = firebase_1.Timestamp.now();
    const convRef = firebase_1.db.collection('support_conversations').doc();
    const msgRef = convRef.collection('messages').doc();
    const category = typeof params.category === 'string' && params.category.trim().length > 0
        ? params.category.trim().slice(0, 60)
        : null;
    const reference = typeof params.reference === 'string' && params.reference.trim().length > 0
        ? params.reference.trim().slice(0, 100)
        : null;
    const batch = firebase_1.db.batch();
    batch.set(convRef, {
        userId: params.uid,
        userDisplayName,
        userEmail,
        subject: params.subject,
        category,
        reference,
        status: 'open',
        unreadByAdminCount: 1,
        unreadByUserCount: 0,
        lastMessagePreview: buildMessagePreview(params.message),
        lastMessageAt: nowTs,
        lastMessageSenderRole: 'user',
        createdAt: nowTs,
        updatedAt: nowTs,
        resolvedAt: null,
        resolvedBy: null,
    });
    batch.set(msgRef, {
        senderId: params.uid,
        senderRole: 'user',
        senderName: userDisplayName,
        body: params.message,
        createdAt: nowTs,
    });
    await batch.commit();
    return { conversationId: convRef.id, status: 'open' };
}
exports.createSupportConversation = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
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
exports.sendSupportMessage = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const conversationId = typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
    if (!conversationId) {
        throw new https_1.HttpsError('invalid-argument', 'conversationId is required.');
    }
    const body = validateSupportMessage(data.message, 1, 2000);
    const convRef = firebase_1.db.collection('support_conversations').doc(conversationId);
    const [convSnap, userSnap] = await Promise.all([
        convRef.get(),
        firebase_1.db.collection('users').doc(uid).get(),
    ]);
    if (!convSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Support conversation not found.');
    }
    const conv = convSnap.data();
    if (conv.userId !== uid) {
        throw new https_1.HttpsError('permission-denied', 'You do not have access to this support conversation.');
    }
    const userData = userSnap.exists ? userSnap.data() : {};
    const senderName = `${userData.firstName ?? ''} ${userData.lastName ?? ''}`.trim() ||
        String(conv.userDisplayName ?? userData.email ?? 'Investor');
    const nowTs = firebase_1.Timestamp.now();
    const msgRef = convRef.collection('messages').doc();
    const batch = firebase_1.db.batch();
    batch.set(msgRef, {
        senderId: uid,
        senderRole: 'user',
        senderName,
        body,
        createdAt: nowTs,
    });
    batch.update(convRef, {
        status: 'open',
        unreadByAdminCount: firebase_1.FieldValue.increment(1),
        lastMessagePreview: buildMessagePreview(body),
        lastMessageAt: nowTs,
        lastMessageSenderRole: 'user',
        updatedAt: nowTs,
        resolvedAt: null,
        resolvedBy: null,
    });
    await batch.commit();
    return { messageId: msgRef.id, status: 'open' };
});
exports.markSupportConversationRead = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const conversationId = typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
    if (!conversationId) {
        throw new https_1.HttpsError('invalid-argument', 'conversationId is required.');
    }
    const convRef = firebase_1.db.collection('support_conversations').doc(conversationId);
    const convSnap = await convRef.get();
    if (!convSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Support conversation not found.');
    }
    if (convSnap.data().userId !== uid) {
        throw new https_1.HttpsError('permission-denied', 'You do not have access to this support conversation.');
    }
    await convRef.update({
        unreadByUserCount: 0,
        updatedAt: firebase_1.Timestamp.now(),
    });
    return { ok: true };
});
//# sourceMappingURL=support.js.map