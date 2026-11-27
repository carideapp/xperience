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
    adminRole?: string;
    reason?: string;
  };

  const email = data.email?.trim().toLowerCase() ?? '';
  const reason = data.reason?.trim() ?? '';
  if (!email) {
    throw new HttpsError('invalid-argument', 'Valid email is required.');
  }
  if (!isValidAdminRole(data.adminRole)) {
    throw new HttpsError('invalid-argument', 'Valid adminRole is required.');
  }
  if (!reason) {
    throw new HttpsError('invalid-argument', 'Audit reason is required.');
  }

  let targetUser;
  try {
    targetUser = await auth.getUserByEmail(email);
  } catch {
    throw new HttpsError('not-found', `No Firebase Auth user found for ${email}.`);
  }

  const nextClaims = {
    ...(targetUser.customClaims ?? {}),
    adminRole: data.adminRole,
  };
  await auth.setCustomUserClaims(targetUser.uid, nextClaims);

  await writeAdminAuditLog({
    actorId: actorUid,
    actorRole,
    action: 'admin_role_assigned',
    targetCollection: 'users',
    targetId: targetUser.uid,
    reason,
    metadata: { email, assignedRole: data.adminRole },
  });

  return { uid: targetUser.uid };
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
