import { describe, expect, it } from 'vitest';
import { hasPermission } from '../auth/permissions';
import { formatCurrency } from '../components';
import {
  formatCommissionTypeLabel,
  formatRateOrUnconfigured,
  formatWithdrawalTypeLabel,
  isReferralWithdrawalType,
  isReversibleCommission,
  validateReferralConfigInput,
} from '../pages/referrals/referralHelpers';
import type { AdminRole } from '../types/admin';

describe('Referral RBAC Permissions', () => {
  const expectedMatrix: Record<
    AdminRole,
    { view_referrals: boolean; manage_referrals: boolean }
  > = {
    super_admin: { view_referrals: true, manage_referrals: true },
    finance_admin: { view_referrals: true, manage_referrals: true },
    investment_manager: { view_referrals: false, manage_referrals: false },
    support_admin: { view_referrals: true, manage_referrals: false },
    compliance_officer: { view_referrals: true, manage_referrals: false },
    developer: { view_referrals: false, manage_referrals: false },
  };

  it('matches backend RBAC matrix for view_referrals and manage_referrals across all 6 roles', () => {
    (Object.keys(expectedMatrix) as AdminRole[]).forEach((role) => {
      expect(hasPermission(role, 'view_referrals')).toBe(
        expectedMatrix[role].view_referrals
      );
      expect(hasPermission(role, 'manage_referrals')).toBe(
        expectedMatrix[role].manage_referrals
      );
    });
  });

  it('denies referral permissions when role is null or undefined', () => {
    expect(hasPermission(null, 'view_referrals')).toBe(false);
    expect(hasPermission(null, 'manage_referrals')).toBe(false);
    expect(hasPermission(undefined, 'view_referrals')).toBe(false);
    expect(hasPermission(undefined, 'manage_referrals')).toBe(false);
  });
});

describe('Referral Currency & Rate Formatting Invariants', () => {
  it('formats NGN and USD separately, handles negative reversals, and distinguishes zero from unconfigured', () => {
    expect(formatCurrency(0, 'NGN')).toBe('₦0.00');
    expect(formatCurrency(0, 'USD')).toBe('$0.00');
    expect(formatCurrency(15000.5, 'NGN')).toBe('₦15,000.50');
    expect(formatCurrency(245.75, 'USD')).toBe('$245.75');
    expect(formatCurrency(-5000, 'NGN')).toBe('-₦5,000.00');
    expect(formatCurrency(-42.1, 'USD')).toBe('-$42.10');
    expect(formatCurrency(null, 'NGN', 'Not configured yet')).toBe('Not configured yet');
    expect(formatCurrency(undefined, 'USD', 'Not configured yet')).toBe('Not configured yet');
  });

  it('distinguishes 0% configured rate from null/undefined unconfigured rate', () => {
    expect(formatRateOrUnconfigured(null)).toBe('Not configured yet');
    expect(formatRateOrUnconfigured(undefined)).toBe('Not configured yet');
    expect(formatRateOrUnconfigured(Number.NaN)).toBe('Not configured yet');
    expect(formatRateOrUnconfigured(0)).toBe('0.00%');
    expect(formatRateOrUnconfigured(5)).toBe('5.00%');
    expect(formatRateOrUnconfigured(12.75)).toBe('12.75%');
  });
});

describe('Referral Helper Invariants', () => {
  it('formats withdrawal and commission type labels cleanly', () => {
    expect(formatWithdrawalTypeLabel('direct_referral')).toBe('Direct Referral');
    expect(formatWithdrawalTypeLabel('profit_share')).toBe('Profit Share');
    expect(formatWithdrawalTypeLabel('profit')).toBe('Profit');
    expect(formatWithdrawalTypeLabel('capital')).toBe('Capital');

    expect(formatCommissionTypeLabel('direct_referral')).toBe('Direct Referral');
    expect(formatCommissionTypeLabel('profit_share')).toBe('Profit Share');
  });

  it('identifies referral withdrawal types accurately', () => {
    expect(isReferralWithdrawalType('direct_referral')).toBe(true);
    expect(isReferralWithdrawalType('profit_share')).toBe(true);
    expect(isReferralWithdrawalType('profit')).toBe(false);
    expect(isReferralWithdrawalType('capital')).toBe(false);
  });

  it('allows reversal only on credited credit entries', () => {
    expect(isReversibleCommission({ entryKind: 'credit', status: 'credited' })).toBe(true);
    expect(isReversibleCommission({ entryKind: 'credit', status: 'reversed' })).toBe(false);
    expect(isReversibleCommission({ entryKind: 'credit', status: 'adjusted' })).toBe(false);
    expect(isReversibleCommission({ entryKind: 'reversal', status: 'reversed' })).toBe(false);
    expect(isReversibleCommission({ entryKind: 'adjustment', status: 'adjusted' })).toBe(false);
  });

  it('validates referral configuration inputs strictly', () => {
    expect(
      validateReferralConfigInput({
        directCommissionPercent: '10',
        profitSharePercent: '5.5',
        referralBaseUrl: 'https://xperiencefx.com/',
      })
    ).toEqual({
      valid: true,
      directCommissionPercent: 10,
      profitSharePercent: 5.5,
      referralBaseUrl: 'https://xperiencefx.com',
    });

    expect(
      validateReferralConfigInput({
        directCommissionPercent: '0',
        profitSharePercent: '0',
        referralBaseUrl: '',
      })
    ).toEqual({
      valid: true,
      directCommissionPercent: 0,
      profitSharePercent: 0,
      referralBaseUrl: null,
    });

    expect(
      validateReferralConfigInput({
        directCommissionPercent: '',
        profitSharePercent: '5',
        referralBaseUrl: '',
      }).valid
    ).toBe(false);

    expect(
      validateReferralConfigInput({
        directCommissionPercent: '-1',
        profitSharePercent: '5',
        referralBaseUrl: '',
      }).valid
    ).toBe(false);

    expect(
      validateReferralConfigInput({
        directCommissionPercent: '10',
        profitSharePercent: '101',
        referralBaseUrl: '',
      }).valid
    ).toBe(false);

    expect(
      validateReferralConfigInput({
        directCommissionPercent: '10',
        profitSharePercent: '5',
        referralBaseUrl: 'http://insecure.example.com',
      }).valid
    ).toBe(false);

    expect(
      validateReferralConfigInput({
        directCommissionPercent: '10',
        profitSharePercent: '5',
        referralBaseUrl: 'not-a-url',
      }).valid
    ).toBe(false);
  });
});
