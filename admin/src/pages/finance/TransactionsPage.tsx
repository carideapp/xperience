import { useCallback, useEffect, useMemo, useState } from 'react';
import {
  Button,
  CurrencyAmount,
  DataTable,
  PermissionGuard,
  StatCard,
  StateView,
  StatusBadge,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { TransactionAdminRecord } from '../../types/admin';

export function TransactionsPage() {
  const [items, setItems] = useState<TransactionAdminRecord[]>([]);
  const [currencyFilter, setCurrencyFilter] = useState('');
  const [typeFilter, setTypeFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listTransactions({
        currency: currencyFilter || undefined,
        type: typeFilter || undefined,
        status: statusFilter || undefined,
      });
      setItems(res.items ?? []);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load wallet transactions.');
    } finally {
      setLoading(false);
    }
  }, [currencyFilter, typeFilter, statusFilter]);

  useEffect(() => {
    void load();
  }, [load]);

  const summary = useMemo(() => {
    let ngnTotal = 0;
    let usdTotal = 0;
    for (const row of items) {
      if (row.currency === 'NGN') ngnTotal += row.amount ?? 0;
      if (row.currency === 'USD') usdTotal += row.amount ?? 0;
    }
    return { ngnTotal, usdTotal };
  }, [items]);

  const columns: ColumnDef<TransactionAdminRecord>[] = [
    {
      key: 'createdAt',
      header: 'Timestamp',
      sortValue: (r) => r.createdAt ?? '',
      render: (r) => formatDateTime(r.createdAt),
    },
    {
      key: 'reference',
      header: 'Reference',
      sortValue: (r) => r.reference,
      render: (r) => <span className="mono">{r.reference || '—'}</span>,
    },
    {
      key: 'userId',
      header: 'Investor ID',
      sortValue: (r) => r.userId,
      render: (r) => <span className="mono">{r.userId}</span>,
    },
    {
      key: 'type',
      header: 'Type',
      sortValue: (r) => r.type,
      render: (r) => r.type.replace(/_/g, ' '),
    },
    {
      key: 'amount',
      header: 'Amount',
      sortValue: (r) => r.amount,
      render: (r) => <CurrencyAmount amount={r.amount} currency={r.currency} />,
    },
    {
      key: 'status',
      header: 'Status',
      sortValue: (r) => r.status,
      render: (r) => <StatusBadge label={r.status} />,
    },
    {
      key: 'provider',
      header: 'Provider / Method',
      render: (r) => [r.paymentProvider, r.paymentMethod].filter(Boolean).join(' · ') || '—',
    },
    {
      key: 'description',
      header: 'Description',
      render: (r) => r.description || '—',
    },
  ];

  return (
    <PermissionGuard permission="view_finance">
      <div className="form-stack">
        <div className="page-header">
          <div>
            <h1 className="page-title">Wallet Transactions &amp; Ledger</h1>
            <p className="page-subtitle">
              Read-only append-only financial ledger across deposits, subscriptions, allocations, withdrawals, and reversals.
            </p>
          </div>
          <Button variant="secondary" onClick={() => void load()} disabled={loading}>
            Refresh
          </Button>
        </div>

        <div className="stats-grid">
          <StatCard label="Ledger Entries" value={items.length} />
          <StatCard
            label="NGN Volume (Filtered)"
            value={<CurrencyAmount amount={summary.ngnTotal} currency="NGN" />}
          />
          <StatCard
            label="USD Volume (Filtered)"
            value={<CurrencyAmount amount={summary.usdTotal} currency="USD" />}
          />
        </div>

        <div className="card toolbar">
          <div className="toolbar-group">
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

            <select
              aria-label="Filter by transaction type"
              className="field-select"
              value={typeFilter}
              onChange={(e) => setTypeFilter(e.target.value)}
            >
              <option value="">All Types</option>
              <option value="deposit">Deposit</option>
              <option value="subscription">Subscription</option>
              <option value="investment_allocation">Investment Allocation</option>
              <option value="profit_withdrawal">Profit Withdrawal</option>
              <option value="capital_withdrawal">Capital Withdrawal</option>
              <option value="commission">Commission</option>
              <option value="reversal">Reversal</option>
            </select>

            <select
              aria-label="Filter by status"
              className="field-select"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="">All Statuses</option>
              <option value="pending">Pending</option>
              <option value="successful">Successful</option>
              <option value="completed">Completed</option>
              <option value="failed">Failed</option>
              <option value="reversed">Reversed</option>
            </select>
          </div>
        </div>

        {loading ? (
          <StateView kind="loading" title="Loading ledger" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void load()} />
        ) : items.length === 0 ? (
          <StateView
            kind="empty"
            title="No transactions found"
            message="No wallet ledger entries match the selected filters."
          />
        ) : (
          <DataTable
            caption="Financial Ledger"
            rows={items}
            columns={columns}
            rowKey={(r) => r.id}
          />
        )}
      </div>
    </PermissionGuard>
  );
}
