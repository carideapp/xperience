"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminListAuditLogs = exports.adminRevokeAdminRole = exports.adminAssignAdminRole = exports.adminListAdminUsers = void 0;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const rbac_1 = require("./rbac");
exports.adminListAdminUsers = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'manage_admins');
    const result = await firebase_1.auth.listUsers(1000);
    const items = result.users
        .filter((u) => (0, rbac_1.isValidAdminRole)(u.customClaims?.adminRole))
        .map((u) => ({
        uid: u.uid,
        email: u.email ?? '',
        displayName: u.displayName ?? u.email ?? u.uid,
        adminRole: u.customClaims.adminRole,
        disabled: u.disabled,
        lastSignInTime: u.metadata.lastSignInTime ?? null,
    }));
    return { items };
});
exports.adminAssignAdminRole = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_admins');
    const data = (request.data ?? {});
    const email = data.email?.trim().toLowerCase() ?? '';
    const password = typeof data.password === 'string' ? data.password : '';
    const displayName = typeof data.displayName === 'string' ? data.displayName.trim() : '';
    const reason = data.reason?.trim() ?? '';
    if (!email || !email.includes('@')) {
        throw new https_1.HttpsError('invalid-argument', 'Valid email is required.');
    }
    if (!(0, rbac_1.isValidAdminRole)(data.adminRole)) {
        throw new https_1.HttpsError('invalid-argument', 'Valid adminRole is required.');
    }
    if (!reason) {
        throw new https_1.HttpsError('invalid-argument', 'Audit reason is required.');
    }
    if (password && (password.length < 8 || password.length > 128)) {
        throw new https_1.HttpsError('invalid-argument', 'Password must be between 8 and 128 characters.');
    }
    if (displayName.length > 100) {
        throw new https_1.HttpsError('invalid-argument', 'Display name must be 100 characters or fewer.');
    }
    let targetUser;
    let created = false;
    try {
        targetUser = await firebase_1.auth.getUserByEmail(email);
        if (password || displayName) {
            targetUser = await firebase_1.auth.updateUser(targetUser.uid, {
                ...(password ? { password } : {}),
                ...(displayName ? { displayName } : {}),
            });
        }
    }
    catch (err) {
        const code = err?.code ?? '';
        if (code !== 'auth/user-not-found') {
            throw err;
        }
        if (!password) {
            throw new https_1.HttpsError('invalid-argument', `No existing account found for ${email}. Provide a password (at least 8 characters) to create this admin account.`);
        }
        targetUser = await firebase_1.auth.createUser({
            email,
            password,
            ...(displayName ? { displayName } : {}),
            emailVerified: true,
        });
        created = true;
    }
    const nextClaims = {
        ...(targetUser.customClaims ?? {}),
        adminRole: data.adminRole,
    };
    await firebase_1.auth.setCustomUserClaims(targetUser.uid, nextClaims);
    await (0, rbac_1.writeAdminAuditLog)({
        actorId: actorUid,
        actorRole,
        action: created ? 'admin_user_created' : 'admin_role_assigned',
        targetCollection: 'users',
        targetId: targetUser.uid,
        reason,
        metadata: {
            email,
            assignedRole: data.adminRole,
            createdNewAccount: created,
            passwordSet: Boolean(password),
        },
    });
    return { uid: targetUser.uid, created };
});
exports.adminRevokeAdminRole = (0, https_1.onCall)(async (request) => {
    const { uid: actorUid, role: actorRole } = (0, rbac_1.requireAdminPermission)(request, 'manage_admins');
    const data = (request.data ?? {});
    const targetUid = data.uid?.trim() ?? '';
    const reason = data.reason?.trim() ?? '';
    if (!targetUid) {
        throw new https_1.HttpsError('invalid-argument', 'Target uid is required.');
    }
    if (!reason) {
        throw new https_1.HttpsError('invalid-argument', 'Audit reason is required.');
    }
    if (targetUid === actorUid) {
        throw new https_1.HttpsError('failed-precondition', 'You cannot revoke your own super_admin role.');
    }
    let targetUser;
    try {
        targetUser = await firebase_1.auth.getUser(targetUid);
    }
    catch {
        throw new https_1.HttpsError('not-found', 'Target admin user not found.');
    }
    const previousRole = targetUser.customClaims?.adminRole ?? null;
    const nextClaims = { ...(targetUser.customClaims ?? {}) };
    delete nextClaims.adminRole;
    await firebase_1.auth.setCustomUserClaims(targetUid, nextClaims);
    await firebase_1.auth.revokeRefreshTokens(targetUid);
    await (0, rbac_1.writeAdminAuditLog)({
        actorId: actorUid,
        actorRole,
        action: 'admin_role_revoked',
        targetCollection: 'users',
        targetId: targetUid,
        reason,
        metadata: { previousRole },
    });
    return { ok: true };
});
exports.adminListAuditLogs = (0, https_1.onCall)(async (request) => {
    (0, rbac_1.requireAdminPermission)(request, 'view_audit_logs');
    const data = (request.data ?? {});
    const limit = typeof data.limit === 'number' && Number.isInteger(data.limit)
        ? Math.min(Math.max(data.limit, 1), 500)
        : 100;
    let query = firebase_1.db.collection('audit_logs').orderBy('createdAt', 'desc');
    if (data.action?.trim()) {
        query = firebase_1.db
            .collection('audit_logs')
            .where('action', '==', data.action.trim())
            .orderBy('createdAt', 'desc');
    }
    const snap = await query.limit(limit).get();
    const items = snap.docs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            actorId: String(d.actorId ?? ''),
            actorRole: String(d.actorRole ?? ''),
            action: String(d.action ?? ''),
            targetCollection: String(d.targetCollection ?? ''),
            targetId: String(d.targetId ?? ''),
            reason: d.reason ?? null,
            metadata: d.metadata ?? {},
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    });
    return { items };
});
//# sourceMappingURL=adminUsers.js.map