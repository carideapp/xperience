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
import type { InvestmentAdminRecord } from '../../types/admin';

export function InvestmentsPage() {
  const [items, setItems] = useState<InvestmentAdminRecord[]>([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [packageFilter, setPackageFilter] = useState('');
  const [currencyFilter, setCurrencyFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listInvestments({
        status: statusFilter || undefined,
        packageId: packageFilter || undefined,
        currency: currencyFilter || undefined,
      });
      setItems(res.items ?? []);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load investments.');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, packageFilter, currencyFilter]);

  useEffect(() => {
    void load();
  }, [load]);

  const summary = useMemo(() => {
    let ngnCapital = 0;
    let ngnEquity = 0;
    let usdCapital = 0;
    let usdEquity = 0;
    for (const row of items) {
      if (row.currency === 'NGN') {
        ngnCapital += row.initialCapital ?? 0;
        ngnEquity += row.currentEquity ?? 0;
      } else if (row.currency === 'USD') {
        usdCapital += row.initialCapital ?? 0;
        usdEquity += row.currentEquity ?? 0;
      }
    }
    return { ngnCapital, ngnEquity, usdCapital, usdEquity };
  }, [items]);

  const columns: ColumnDef<InvestmentAdminRecord>[] = [
    {
      key: 'reference',
      header: 'Reference',
      sortValue: (r) => r.reference,
      render: (r) => <span className="mono">{r.reference}</span>,
    },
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
      key: 'initialCapital',
      header: 'Initial Capital',
      sortValue: (r) => r.initialCapital,
      render: (r) => <CurrencyAmount amount={r.initialCapital} currency={r.currency} />,
    },
    {
      key: 'currentEquity',
      header: 'Current Equity',
      sortValue: (r) => r.currentEquity,
      render: (r) => <CurrencyAmount amount={r.currentEquity} currency={r.currency} />,
    },
    {
      key: 'pnl',
      header: 'Reported P&L',
      sortValue: (r) => r.reportedProfitLoss,
      render: (r) => <CurrencyAmount amount={r.reportedProfitLoss} currency={r.currency} />,
    },
    {
      key: 'eligibleCapital',
      header: 'Eligible Capital',
      sortValue: (r) => r.eligibleCapitalRemaining,
      render: (r) => <CurrencyAmount amount={r.eligibleCapitalRemaining} currency={r.currency} />,
    },
    {
      key: 'duration',
      header: 'Duration',
      sortValue: (r) => r.durationMonths,
      render: (r) => `${r.durationMonths} mo`,
    },
    {
      key: 'maturity',
      header: 'Maturity Date',
      sortValue: (r) => r.maturityDate ?? '',
      render: (r) => formatDate(r.maturityDate),
    },
    {
      key: 'status',
      header: 'Status',
      sortValue: (r) => r.status,
      render: (r) => <StatusBadge label={r.status} />,
    },
  ];

  return (
    <PermissionGuard permission="view_investments">
      <div className="form-stack">
        <div className="page-header">
          <div>
            <h1 className="page-title">Investments</h1>
            <p className="page-subtitle">
              Monitor active, matured, and historical capital allocations with NGN and USD separated.
            </p>
          </div>
          <Button variant="secondary" onClick={() => void load()} disabled={loading}>
            Refresh
          </Button>
        </div>

        <div className="stats-grid">
          <StatCard label="Total Investments" value={items.length} />
          <StatCard
            label="NGN Initial Capital"
            value={<CurrencyAmount amount={summary.ngnCapital} currency="NGN" />}
          />
          <StatCard
            label="NGN Current Equity"
            value={<CurrencyAmount amount={summary.ngnEquity} currency="NGN" />}
          />
          <StatCard
            label="USD Initial Capital"
            value={<CurrencyAmount amount={summary.usdCapital} currency="USD" />}
          />
          <StatCard
            label="USD Current Equity"
            value={<CurrencyAmount amount={summary.usdEquity} currency="USD" />}
          />
        </div>

        <div className="card toolbar">
          <div className="toolbar-group">
            <select
              aria-label="Filter by status"
              className="field-select"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="">All Statuses</option>
              <option value="active">Active</option>
              <option value="matured">Matured</option>
              <option value="settled">Settled</option>
              <option value="closed">Closed</option>
              <option value="pending">Pending</option>
            </select>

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
          <StateView kind="loading" title="Loading investments" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void load()} />
        ) : items.length === 0 ? (
          <StateView
            kind="empty"
            title="No investments found"
            message="No investment allocations match the selected filters."
          />
        ) : (
          <DataTable
            caption="Investment Allocations"
            rows={items}
            columns={columns}
            rowKey={(r) => r.id}
          />
        )}
      </div>
    </PermissionGuard>
  );
}
