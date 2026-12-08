import { CallableRequest, HttpsError } from 'firebase-functions/v2/https';
import { db, FieldValue } from '../config/firebase';
import { requireAuth } from '../utils/helpers';

export type AdminRole =
  | 'super_admin'
  | 'finance_admin'
  | 'investment_manager'
  | 'support_admin'
  | 'compliance_officer'
  | 'developer';

export type AdminPermission =
  | 'view_overview'
  | 'view_investors'
  | 'manage_investor_status'
  | 'review_kyc'
  | 'manage_packages'
  | 'view_subscriptions'
  | 'view_investments'
  | 'view_finance'
  | 'manage_withdrawals'
  | 'submit_performance'
  | 'approve_performance'
  | 'view_commissions'
  | 'manage_commissions'
  | 'view_referrals'
  | 'manage_referrals'
  | 'manage_admins'
  | 'view_audit_logs'
  | 'manage_platform_settings'
  | 'view_provider_status'
  | 'view_support'
  | 'manage_support';

export const ADMIN_ROLES: readonly AdminRole[] = [
  'super_admin',
  'finance_admin',
  'investment_manager',
  'support_admin',
  'compliance_officer',
  'developer',
];

export const ROLE_PERMISSIONS: Record<AdminRole, readonly AdminPermission[]> = {
  super_admin: [
    'view_overview',
    'view_investors',
    'manage_investor_status',
    'review_kyc',
    'manage_packages',
    'view_subscriptions',
    'view_investments',
    'view_finance',
    'manage_withdrawals',
    'submit_performance',
    'approve_performance',
    'view_commissions',
    'manage_commissions',
    'view_referrals',
    'manage_referrals',
    'manage_admins',
    'view_audit_logs',
    'manage_platform_settings',
    'view_provider_status',
    'view_support',
    'manage_support',
  ],
  finance_admin: [
    'view_overview',
    'view_investors',
    'view_subscriptions',
    'view_investments',
    'view_finance',
    'manage_withdrawals',
    'view_commissions',
    'manage_commissions',
    'view_referrals',
    'manage_referrals',
  ],
  investment_manager: [
    'view_overview',
    'view_investments',
    'submit_performance',
    'approve_performance',
  ],
  support_admin: [
    'view_overview',
    'view_investors',
    'manage_investor_status',
    'view_subscriptions',
    'view_referrals',
    'view_support',
    'manage_support',
  ],
  compliance_officer: [
    'view_overview',
    'view_investors',
    'review_kyc',
    'view_finance',
    'view_referrals',
    'view_support',
  ],
  developer: [
    'view_overview',
    'view_commissions',
    'view_provider_status',
  ],
};

export function isValidAdminRole(value: unknown): value is AdminRole {
  return typeof value === 'string' && (ADMIN_ROLES as readonly string[]).includes(value);
}

export function hasAdminPermission(role: AdminRole, permission: AdminPermission): boolean {
  return ROLE_PERMISSIONS[role].includes(permission);
}

export function assertAdminPermission(
  roleClaim: unknown,
  permission: AdminPermission
): AdminRole {
  if (!isValidAdminRole(roleClaim)) {
    throw new HttpsError('permission-denied', 'Administrator role is required.');
  }
  const allowed = ROLE_PERMISSIONS[roleClaim];
  if (!allowed.includes(permission)) {
    throw new HttpsError(
      'permission-denied',
      `Role ${roleClaim} does not have permission: ${permission}.`
    );
  }
  return roleClaim;
}

export function requireAdminPermission(
  request: CallableRequest<unknown>,
  permission: AdminPermission
): { uid: string; role: AdminRole } {
  const uid = requireAuth(request);
  const role = assertAdminPermission(request.auth?.token?.adminRole, permission);
  return { uid, role };
}

export function toIso(value: unknown): string | null {
  if (!value) return null;
  if (typeof value === 'string') return value;
  if (value instanceof Date) return value.toISOString();
  if (typeof (value as { toDate?: () => Date }).toDate === 'function') {
    return (value as { toDate: () => Date }).toDate().toISOString();
  }
  return null;
}

export async function writeAdminAuditLog(params: {
  actorId: string;
  actorRole: AdminRole;
  action: string;
  targetCollection: string;
  targetId: string;
  reason?: string | null;
  metadata?: Record<string, unknown>;
}): Promise<void> {
  await db.collection('audit_logs').add({
    actorId: params.actorId,
    actorRole: params.actorRole,
    action: params.action,
    targetCollection: params.targetCollection,
    targetId: params.targetId,
    reason: params.reason ?? null,
    metadata: params.metadata ?? {},
    createdAt: FieldValue.serverTimestamp(),
  });
}
