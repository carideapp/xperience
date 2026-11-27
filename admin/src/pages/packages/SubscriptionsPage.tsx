import { useCallback, useEffect, useMemo, useState } from 'react';
import {
  Button,
  CurrencyAmount,
  DataTable,
  PermissionGuard,
  StatCard,
  StateView,
  StatusBadge,
  formatDate,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { SubscriptionAdminRecord } from '../../types/admin';

export function SubscriptionsPage() {
  const [items, setItems] = useState<SubscriptionAdminRecord[]>([]);
  const [packageFilter, setPackageFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [currencyFilter, setCurrencyFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listSubscriptions({
        packageId: packageFilter || undefined,
        status: statusFilter || undefined,
        currency: currencyFilter || undefined,
      });
      setItems(res.items ?? []);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load subscriptions.');
    } finally {
      setLoading(false);
    }
  }, [packageFilter, statusFilter, currencyFilter]);

  useEffect(() => {
    void load();
  }, [load]);

  const summary = useMemo(() => {
    let activeCount = 0;
    let ngnTotal = 0;
    let usdTotal = 0;
    for (const row of items) {
      if (row.status.toLowerCase() === 'active') activeCount += 1;
      if (row.currency === 'NGN') ngnTotal += row.pricePaid ?? 0;
      if (row.currency === 'USD') usdTotal += row.pricePaid ?? 0;
    }
    return { activeCount, ngnTotal, usdTotal };
  }, [items]);

  const columns: ColumnDef<SubscriptionAdminRecord>[] = [
    {
      key: 'investor',
      header: 'Investor',
      sortValue: (r) => r.investorName ?? r.userId,
      render: (r) => (
        <div>
          <div>{r.investorName ?? 'Investor'}</div>
          <div className="mono">{r.userId}</div>
        </div>
      ),
    },
    {
      key: 'package',
      header: 'Package',
      sortValue: (r) => r.packageName,
      render: (r) => r.packageName,
    },
    {
      key: 'price',
      header: 'Price Paid',
      sortValue: (r) => r.pricePaid,
      render: (r) => <CurrencyAmount amount={r.pricePaid} currency={r.currency} />,
    },
    {
      key: 'currency',
      header: 'Currency',
      sortValue: (r) => r.currency,
      render: (r) => r.currency,
    },
    {
      key: 'validity',
      header: 'Validity',
      sortValue: (r) => r.validityMonths,
      render: (r) => `${r.validityMonths} mo`,
    },
    {
      key: 'startDate',
      header: 'Start Date',
      sortValue: (r) => r.startDate ?? '',
      render: (r) => formatDate(r.startDate),
    },
    {
      key: 'expiryDate',
      header: 'Expiry Date',
      sortValue: (r) => r.expiryDate ?? '',
      render: (r) => formatDate(r.expiryDate),
    },
    {
      key: 'status',
      header: 'Status',
      sortValue: (r) => r.status,
      render: (r) => <StatusBadge label={r.status} />,
    },
    {
      key: 'reference',
      header: 'Payment Reference',
      render: (r) => <span className="mono">{r.paymentReference ?? '—'}</span>,
    },
  ];

  return (
    <PermissionGuard permission="view_subscriptions">
      <div className="form-stack">
        <div className="page-header">
          <div>
            <h1 className="page-title">Subscriptions</h1>
            <p className="page-subtitle">
              Track active, expiring, and historical investor subscriptions across XFX SMART and XFX SMARTPRO.
            </p>
          </div>
          <Button variant="secondary" onClick={() => void load()} disabled={loading}>
            Refresh
          </Button>
        </div>

        <div className="stats-grid">
          <StatCard label="Matching Subscriptions" value={items.length} />
          <StatCard label="Active in View" value={summary.activeCount} />
          <StatCard
            label="NGN Subscription Total"
            value={<CurrencyAmount amount={summary.ngnTotal} currency="NGN" />}
          />
          <StatCard
            label="USD Subscription Total"
            value={<CurrencyAmount amount={summary.usdTotal} currency="USD" />}
          />
        </div>

        <div className="card toolbar">
          <div className="toolbar-group">
            <select
              aria-label="Filter by package"
              className="field-select"
              value={packageFilter}
              onChange={(e) => setPackageFilter(e.target.value)}
            >
              <option value="">All Packages</option>
              <option value="xfx_smart">XFX SMART</option>
              <option value="xfx_smartpro">XFX SMARTPRO</option>
            </select>

            <select
              aria-label="Filter by status"
              className="field-select"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="">All Statuses</option>
              <option value="active">Active</option>
              <option value="expiring_soon">Expiring Soon</option>
              <option value="expired">Expired</option>
              <option value="pending">Pending</option>
              <option value="cancelled">Cancelled</option>
            </select>

            <select
              aria-label="Filter by currency"
              className="field-select"
              value={currencyFilter}
              onChange={(e) => setCurrencyFilter(e.target.value)}
            >
              <option value="">All Currencies</option>
              <option value="NGN">NGN</option>
              <option value="USD">USD</option>
            </select>
          </div>
        </div>

        {loading ? (
          <StateView kind="loading" title="Loading subscriptions" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void load()} />
        ) : items.length === 0 ? (
          <StateView
            kind="empty"
            title="No subscriptions found"
            message="No subscription records match the selected filters."
          />
        ) : (
          <DataTable
            caption="Investor Subscriptions"
            rows={items}
            columns={columns}
            rowKey={(r) => r.id}
          />
        )}
      </div>
    </PermissionGuard>
  );
}
