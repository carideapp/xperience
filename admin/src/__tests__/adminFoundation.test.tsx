import { describe, expect, it } from 'vitest';
import { render, screen } from '@testing-library/react';
import { hasPermission } from '../auth/permissions';
import { CurrencyAmount, StateView, formatCurrency } from '../components';

describe('Admin RBAC Permissions', () => {
  it('denies privileged actions to restricted roles', () => {
    expect(hasPermission('developer', 'view_commissions')).toBe(true);
    expect(hasPermission('developer', 'manage_commissions')).toBe(false);
    expect(hasPermission('developer', 'manage_withdrawals')).toBe(false);
    expect(hasPermission('support_admin', 'manage_admins')).toBe(false);
    expect(hasPermission('investment_manager', 'submit_performance')).toBe(true);
    expect(hasPermission('investment_manager', 'manage_withdrawals')).toBe(false);
    expect(hasPermission('super_admin', 'manage_admins')).toBe(true);
    expect(hasPermission(null, 'view_overview')).toBe(false);
  });
});

describe('CurrencyAmount & Financial Separation', () => {
  it('formats NGN and USD separately and distinguishes zero from unconfigured', () => {
    expect(formatCurrency(0, 'NGN')).toBe('₦0.00');
    expect(formatCurrency(0, 'USD')).toBe('$0.00');
    expect(formatCurrency(null, 'NGN', 'Price not configured')).toBe('Price not configured');

    render(
      <div>
        <CurrencyAmount amount={25000} currency="NGN" />
        <CurrencyAmount amount={120.5} currency="USD" />
      </div>
    );

    expect(screen.getByText('₦25,000.00')).toBeInTheDocument();
    expect(screen.getByText('$120.50')).toBeInTheDocument();
  });
});

describe('StateView', () => {
  it('renders honest unavailable state', () => {
    render(
      <StateView
        kind="unavailable"
        title="Not configured yet"
        message="Platform settings have not been saved."
      />
    );
    expect(screen.getByText('Not configured yet')).toBeInTheDocument();
    expect(screen.getByText('Platform settings have not been saved.')).toBeInTheDocument();
  });
});
