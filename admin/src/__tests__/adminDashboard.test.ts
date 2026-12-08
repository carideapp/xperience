import { describe, expect, it } from 'vitest';
import {
  ROLE_PERMISSIONS,
  hasAnyPermission,
  hasPermission,
} from '../auth/permissions';
import { PRIMARY_NAV_ITEMS } from '../components/AdminLayout';
import { INACTIVITY_TIMEOUT_MS, INACTIVITY_WARNING_MS } from '../auth/AuthContext';
import type { AdminRole } from '../types/admin';

describe('Wave 2 RBAC Symmetry (Support & Referrals)', () => {
  it('grants view_support and manage_support strictly to authorized roles', () => {
    expect(hasPermission('super_admin', 'view_support')).toBe(true);
    expect(hasPermission('super_admin', 'manage_support')).toBe(true);

    expect(hasPermission('support_admin', 'view_support')).toBe(true);
    expect(hasPermission('support_admin', 'manage_support')).toBe(true);

    expect(hasPermission('compliance_officer', 'view_support')).toBe(true);
    expect(hasPermission('compliance_officer', 'manage_support')).toBe(false);

    expect(hasPermission('finance_admin', 'view_support')).toBe(false);
    expect(hasPermission('finance_admin', 'manage_support')).toBe(false);

    expect(hasPermission('investment_manager', 'view_support')).toBe(false);
    expect(hasPermission('investment_manager', 'manage_support')).toBe(false);

    expect(hasPermission('developer', 'view_support')).toBe(false);
    expect(hasPermission('developer', 'manage_support')).toBe(false);
  });

  it('grants view_referrals and manage_referrals symmetrically with backend rbac.ts', () => {
    expect(hasPermission('super_admin', 'view_referrals')).toBe(true);
    expect(hasPermission('super_admin', 'manage_referrals')).toBe(true);

    expect(hasPermission('finance_admin', 'view_referrals')).toBe(true);
    expect(hasPermission('finance_admin', 'manage_referrals')).toBe(true);

    expect(hasPermission('support_admin', 'view_referrals')).toBe(true);
    expect(hasPermission('support_admin', 'manage_referrals')).toBe(false);

    expect(hasPermission('compliance_officer', 'view_referrals')).toBe(true);
    expect(hasPermission('compliance_officer', 'manage_referrals')).toBe(false);

    expect(hasPermission('investment_manager', 'view_referrals')).toBe(false);
    expect(hasPermission('developer', 'view_referrals')).toBe(false);
  });

  it('contains all 21 permissions on super_admin', () => {
    expect(ROLE_PERMISSIONS.super_admin).toHaveLength(21);
  });
});

describe('Streamlined 7-Section Navigation Permissions', () => {
  it('exposes exactly 7 top-level navigation items', () => {
    expect(PRIMARY_NAV_ITEMS).toHaveLength(7);
    expect(PRIMARY_NAV_ITEMS.map((i) => i.to)).toEqual([
      '/',
      '/users',
      '/investments',
      '/withdrawals',
      '/support',
      '/referrals',
      '/settings',
    ]);
  });

  it('filters visible sections per role accurately', () => {
    const visibleFor = (role: AdminRole) =>
      PRIMARY_NAV_ITEMS.filter((item) => hasAnyPermission(role, item.anyOf)).map((i) => i.to);

    expect(visibleFor('super_admin')).toEqual([
      '/',
      '/users',
      '/investments',
      '/withdrawals',
      '/support',
      '/referrals',
      '/settings',
    ]);

    expect(visibleFor('developer')).toEqual(['/', '/settings']);
    expect(visibleFor('investment_manager')).toEqual(['/', '/investments']);
    expect(visibleFor('support_admin')).toEqual([
      '/',
      '/users',
      '/investments',
      '/support',
      '/referrals',
      '/settings',
    ]);
    expect(visibleFor('finance_admin')).toEqual([
      '/',
      '/users',
      '/investments',
      '/withdrawals',
      '/referrals',
      '/settings',
    ]);
    expect(visibleFor('compliance_officer')).toEqual([
      '/',
      '/users',
      '/withdrawals',
      '/support',
      '/referrals',
      '/settings',
    ]);
  });
});

describe('Inactivity Timeout & Maintenance Helpers', () => {
  it('enforces 30-minute idle timeout with 2-minute warning window', () => {
    expect(INACTIVITY_TIMEOUT_MS).toBe(30 * 60 * 1000);
    expect(INACTIVITY_WARNING_MS).toBe(2 * 60 * 1000);
    expect(INACTIVITY_WARNING_MS).toBeLessThan(INACTIVITY_TIMEOUT_MS);
  });

  it('handles hasAnyPermission cleanly for null/undefined roles', () => {
    expect(hasAnyPermission(null, ['view_support'])).toBe(false);
    expect(hasAnyPermission(undefined, ['view_overview'])).toBe(false);
  });
});
