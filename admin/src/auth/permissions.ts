import type { AdminRole } from '../types/admin';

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

export const ROLE_LABELS: Record<AdminRole, string> = {
  super_admin: 'Super Admin',
  finance_admin: 'Finance Admin',
  investment_manager: 'Investment Manager',
  support_admin: 'Support Admin',
  compliance_officer: 'Compliance Officer',
  developer: 'Developer',
};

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

export function hasPermission(
  role: AdminRole | null | undefined,
  permission: AdminPermission
): boolean {
  if (!role) return false;
  return ROLE_PERMISSIONS[role]?.includes(permission) ?? false;
}

export function hasAnyPermission(
  role: AdminRole | null | undefined,
  permissions: readonly AdminPermission[]
): boolean {
  if (!role) return false;
  return permissions.some((p) => hasPermission(role, p));
}
