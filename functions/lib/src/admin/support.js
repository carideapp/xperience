"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminUpdateSupportStatus = exports.adminReplySupportConversation = exports.adminGetSupportConversation = exports.adminListSupportConversations = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
const support_1 = require("../functions/support");
const rbac_1 = require("./rbac");
function mapConversationDoc(doc) {
    const d = doc.data() ?? {};
    return {
        id: doc.id,
        userId: String(d.userId ?? ''),
        userDisplayName: String(d.userDisplayName ?? 'Investor'),
        userEmail: String(d.userEmail ?? ''),
        subject: String(d.subject ?? ''),
        category: d.category ?? null,
        reference: d.reference ?? null,
        status: (d.status === 'resolved' ? 'resolved' : 'open'),
        unreadByAdminCount: Number(d.unreadByAdminCount ?? 0),
        unreadByUserCount: Number(d.unreadByUserCount ?? 0),
        lastMessagePreview: String(d.lastMessagePreview ?? ''),
        lastMessageAt: (0, rbac_1.toIso)(d.lastMessageAt),
        lastMessageSenderRole: (d.lastMessageSenderRole === 'admin'
            ? 'admin'
            : 'user'),
        createdAt: (0, rbac_1.toIso)(d.createdAt),
        updatedAt: (0, rbac_1.toIso)(d.updatedAt),
        resolvedAt: (0, rbac_1.toIso)(d.resolvedAt),
        resolvedBy: d.resolvedBy ?? null,
    };
}
exports.adminListSupportConversations = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_support');
    const params = (request.data ?? {});
    const snap = await firebase_1.db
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
    const statusFilter = params.status === 'open' || params.status === 'resolved'
        ? params.status
        : null;
    const items = allItems.filter((item) => {
        if (statusFilter && item.status !== statusFilter)
            return false;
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
            if (!hay.includes(search))
                return false;
        }
        return true;
    });
    return { items, openCount, totalUnreadByAdmin };
});
exports.adminGetSupportConversation = (0, https_1.onCall)(async (request) => {
    const { role } = (0, rbac_1.requireAdminPermission)(request, 'view_support');
    const data = (request.data ?? {});
    const conversationId = typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
    if (!conversationId) {
        throw new https_1.HttpsError('invalid-argument', 'conversationId is required.');
    }
    const convRef = firebase_1.db.collection('support_conversations').doc(conversationId);
    const [convSnap, messagesSnap] = await Promise.all([
        convRef.get(),
        convRef.collection('messages').orderBy('createdAt', 'asc').get(),
    ]);
    if (!convSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Support conversation not found.');
    }
    const conversation = mapConversationDoc(convSnap);
    if ((0, rbac_1.hasAdminPermission)(role, 'manage_support') &&
        conversation.unreadByAdminCount > 0) {
        await convRef.update({
            unreadByAdminCount: 0,
            updatedAt: firebase_1.Timestamp.now(),
        });
        conversation.unreadByAdminCount = 0;
    }
    const messages = messagesSnap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            senderId: String(d.senderId ?? ''),
            senderRole: (d.senderRole === 'admin' ? 'admin' : 'user'),
            senderName: String(d.senderName ?? ''),
            body: String(d.body ?? ''),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    });
    return { conversation, messages };
});
exports.adminReplySupportConversation = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_support');
    const data = (request.data ?? {});
    const conversationId = typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
    if (!conversationId) {
        throw new https_1.HttpsError('invalid-argument', 'conversationId is required.');
    }
    const body = (0, support_1.validateSupportMessage)(data.message, 1, 2000);
    const convRef = firebase_1.db.collection('support_conversations').doc(conversationId);
    const convSnap = await convRef.get();
    if (!convSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Support conversation not found.');
    }
    const conv = convSnap.data();
    const targetUserId = String(conv.userId ?? '');
    let senderName = 'XperienceFx Support';
    try {
        const adminUser = await firebase_1.auth.getUser(actorUid);
        senderName = adminUser.displayName?.trim() || adminUser.email || senderName;
    }
    catch {
        // Fallback to default support display name
    }
    const nowTs = firebase_1.Timestamp.now();
    const msgRef = convRef.collection('messages').doc();
    const batch = firebase_1.db.batch();
    batch.set(msgRef, {
        senderId: actorUid,
        senderRole: 'admin',
        senderName,
        body,
        createdAt: nowTs,
    });
    batch.update(convRef, {
        unreadByUserCount: firebase_1.FieldValue.increment(1),
        unreadByAdminCount: 0,
        lastMessagePreview: (0, support_1.buildMessagePreview)(body),
        lastMessageAt: nowTs,
        lastMessageSenderRole: 'admin',
        updatedAt: nowTs,
    });
    await batch.commit();
    const sideEffects = [
        (0, rbac_1.writeAdminAuditLog)({
            actorId: actorUid,
            actorRole,
            action: 'support_reply_sent',
            targetCollection: 'support_conversations',
            targetId: conversationId,
            metadata: { messageId: msgRef.id, targetUserId },
        }),
    ];
    if (targetUserId) {
        sideEffects.push((0, helpers_1.writeNotification)({
            userId: targetUserId,
            title: `Support Reply: ${String(conv.subject ?? 'Your request')}`,
            body: (0, support_1.buildMessagePreview)(body, 120),
            category: 'support',
            relatedRoute: `/support/${conversationId}`,
            relatedId: conversationId,
        }));
    }
    await Promise.all(sideEffects);
    return { messageId: msgRef.id, ok: true };
});
exports.adminUpdateSupportStatus = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_support');
    const data = (request.data ?? {});
    const conversationId = typeof data.conversationId === 'string' ? data.conversationId.trim() : '';
    if (!conversationId) {
        throw new https_1.HttpsError('invalid-argument', 'conversationId is required.');
    }
    const status = (0, support_1.validateSupportStatus)(data.status);
    const reason = typeof data.reason === 'string' ? data.reason.trim() : null;
    const convRef = firebase_1.db.collection('support_conversations').doc(conversationId);
    const convSnap = await convRef.get();
    if (!convSnap.exists) {
        throw new https_1.HttpsError('not-found', 'Support conversation not found.');
    }
    const nowTs = firebase_1.Timestamp.now();
    await convRef.update({
        status,
        resolvedAt: status === 'resolved' ? nowTs : null,
        resolvedBy: status === 'resolved' ? actorUid : null,
        updatedAt: nowTs,
    });
    await (0, rbac_1.writeAdminAuditLog)({
        actorId: actorUid,
        actorRole,
        action: status === 'resolved' ? 'support_resolved' : 'support_reopened',
        targetCollection: 'support_conversations',
        targetId: conversationId,
        reason,
        metadata: { status },
    });
    return { ok: true, status };
});
//# sourceMappingURL=support.js.map