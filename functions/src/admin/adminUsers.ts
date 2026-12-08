import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { auth, db } from '../config/firebase';
import {
  isValidAdminRole,
  requireAdminPermission,
  toIso,
  writeAdminAuditLog,
} from './rbac';

export const adminListAdminUsers = onCall(async (request) => {
  requireAdminPermission(request, 'manage_admins');

  const result = await auth.listUsers(1000);
  const items = result.users
    .filter((u) => isValidAdminRole(u.customClaims?.adminRole))
    .map((u) => ({
      uid: u.uid,
      email: u.email ?? '',
      displayName: u.displayName ?? u.email ?? u.uid,
      adminRole: u.customClaims!.adminRole,
      disabled: u.disabled,
      lastSignInTime: u.metadata.lastSignInTime ?? null,
    }));

  return { items };
});

export const adminAssignAdminRole = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(request, 'manage_admins');
  const data = (request.data ?? {}) as {
    email?: string;
    password?: string;
    displayName?: string;
    adminRole?: string;
    reason?: string;
  };

  const email = data.email?.trim().toLowerCase() ?? '';
  const password = typeof data.password === 'string' ? data.password : '';
  const displayName = typeof data.displayName === 'string' ? data.displayName.trim() : '';
  const reason = data.reason?.trim() ?? '';
  if (!email || !email.includes('@')) {
    throw new HttpsError('invalid-argument', 'Valid email is required.');
  }
  if (!isValidAdminRole(data.adminRole)) {
    throw new HttpsError('invalid-argument', 'Valid adminRole is required.');
  }
  if (!reason) {
    throw new HttpsError('invalid-argument', 'Audit reason is required.');
  }
  if (password && (password.length < 8 || password.length > 128)) {
    throw new HttpsError('invalid-argument', 'Password must be between 8 and 128 characters.');
  }
  if (displayName.length > 100) {
    throw new HttpsError('invalid-argument', 'Display name must be 100 characters or fewer.');
  }

  let targetUser;
  let created = false;
  try {
    targetUser = await auth.getUserByEmail(email);
    if (password || displayName) {
      targetUser = await auth.updateUser(targetUser.uid, {
        ...(password ? { password } : {}),
        ...(displayName ? { displayName } : {}),
      });
    }
  } catch (err) {
    const code = (err as { code?: string })?.code ?? '';
    if (code !== 'auth/user-not-found') {
      throw err;
    }
    if (!password) {
      throw new HttpsError(
        'invalid-argument',
        `No existing account found for ${email}. Provide a password (at least 8 characters) to create this admin account.`
      );
    }
    targetUser = await auth.createUser({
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
  await auth.setCustomUserClaims(targetUser.uid, nextClaims);

  await writeAdminAuditLog({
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

export const adminRevokeAdminRole = onCall(async (request) => {
  const { uid: actorUid, role: actorRole } = requireAdminPermission(request, 'manage_admins');
  const data = (request.data ?? {}) as { uid?: string; reason?: string };

  const targetUid = data.uid?.trim() ?? '';
  const reason = data.reason?.trim() ?? '';
  if (!targetUid) {
    throw new HttpsError('invalid-argument', 'Target uid is required.');
  }
  if (!reason) {
    throw new HttpsError('invalid-argument', 'Audit reason is required.');
  }
  if (targetUid === actorUid) {
    throw new HttpsError('failed-precondition', 'You cannot revoke your own super_admin role.');
  }

  let targetUser;
  try {
    targetUser = await auth.getUser(targetUid);
  } catch {
    throw new HttpsError('not-found', 'Target admin user not found.');
  }

  const previousRole = targetUser.customClaims?.adminRole ?? null;
  const nextClaims = { ...(targetUser.customClaims ?? {}) };
  delete nextClaims.adminRole;
  await auth.setCustomUserClaims(targetUid, nextClaims);
  await auth.revokeRefreshTokens(targetUid);

  await writeAdminAuditLog({
    actorId: actorUid,
    actorRole,
    action: 'admin_role_revoked',
    targetCollection: 'users',
    targetId: targetUid,
    reason,
    metadata: { previousRole },
  });

  return { ok: true as const };
});

export const adminListAuditLogs = onCall(async (request) => {
  requireAdminPermission(request, 'view_audit_logs');
  const data = (request.data ?? {}) as { action?: string; limit?: number };
  const limit =
    typeof data.limit === 'number' && Number.isInteger(data.limit)
      ? Math.min(Math.max(data.limit, 1), 500)
      : 100;

  let query: FirebaseFirestore.Query = db.collection('audit_logs').orderBy('createdAt', 'desc');
  if (data.action?.trim()) {
    query = db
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
      reason: (d.reason as string | null) ?? null,
      metadata: (d.metadata as Record<string, unknown>) ?? {},
      createdAt: toIso(d.createdAt),
    };
  });

  return { items };
});
