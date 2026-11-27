import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import {
  Banner,
  Button,
  ConfirmDialog,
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

export function DepositsPage() {
  const [items, setItems] = useState<TransactionAdminRecord[]>([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [currencyFilter, setCurrencyFilter] = useState('');
  const [lookupRef, setLookupRef] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [feedback, setFeedback] = useState<{ tone: 'info' | 'success' | 'error'; message: string } | null>(null);
  const [reconcileTarget, setReconcileTarget] = useState<string | null>(null);
  const [reconciling, setReconciling] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listDeposits({
        status: statusFilter || undefined,
        currency: currencyFilter || undefined,
      });
      setItems(res.items ?? []);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load deposit records.');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, currencyFilter]);

  useEffect(() => {
    void load();
  }, [load]);

  const summary = useMemo(() => {
    let ngnTotal = 0;
    let usdTotal = 0;
    let pendingCount = 0;
    for (const row of items) {
      if (row.status.toLowerCase() === 'pending') pendingCount += 1;
      if (row.currency === 'NGN') ngnTotal += row.amount ?? 0;
      if (row.currency === 'USD') usdTotal += row.amount ?? 0;
    }
    return { ngnTotal, usdTotal, pendingCount };
  }, [items]);

  const handleConfirmReconcile = async () => {
    if (!reconcileTarget) return;
    setReconciling(true);
    setFeedback(null);
    try {
      const res = await adminApi.reconcilePayment(reconcileTarget);
      setReconcileTarget(null);
      setFeedback({
        tone: res.status === 'successful' || res.status === 'completed' ? 'success' : 'info',
        message: `Reference ${reconcileTarget}: ${res.status} — ${res.message}`,
      });
      await load();
    } catch (err) {
      setReconcileTarget(null);
      setFeedback({
        tone: 'error',
        message: err instanceof Error ? err.message : 'Payment reconciliation failed.',
      });
    } finally {
      setReconciling(false);
    }
  };

  const handleLookupSubmit = (e: FormEvent) => {
    e.preventDefault();
    const trimmed = lookupRef.trim();
    if (!trimmed) return;
    setReconcileTarget(trimmed);
  };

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
      key: 'actions',
      header: 'Reconciliation',
      render: (r) => (
        <Button
          size="sm"
          variant="secondary"
          disabled={!r.reference || reconciling}
          onClick={() => setReconcileTarget(r.reference)}
        >
          Reconcile
        </Button>
      ),
    },
  ];

  return (
    <PermissionGuard permission="view_finance">
      <div className="form-stack">
        <div className="page-header">
          <div>
            <h1 className="page-title">Deposits &amp; Payment Reconciliation</h1>
            <p className="page-subtitle">
              Inspect genuine deposit records and run server-side payment provider verification. Manual confirmation is disabled.
            </p>
          </div>
          <Button variant="secondary" onClick={() => void load()} disabled={loading}>
            Refresh
          </Button>
        </div>

        {feedback && <Banner tone={feedback.tone} message={feedback.message} />}

        <div className="stats-grid">
          <StatCard label="Deposit Records" value={items.length} />
          <StatCard label="Pending Verification" value={summary.pendingCount} />
          <StatCard
            label="NGN Deposits (Filtered)"
            value={<CurrencyAmount amount={summary.ngnTotal} currency="NGN" />}
          />
          <StatCard
            label="USD Deposits (Filtered)"
            value={<CurrencyAmount amount={summary.usdTotal} currency="USD" />}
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
              <option value="pending">Pending</option>
              <option value="successful">Successful</option>
              <option value="completed">Completed</option>
              <option value="failed">Failed</option>
              <option value="abandoned">Abandoned</option>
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

          <form className="toolbar-group" onSubmit={handleLookupSubmit}>
            <input
              aria-label="Payment reference to reconcile"
              className="field-input"
              placeholder="Verify payment reference..."
              value={lookupRef}
              onChange={(e) => setLookupRef(e.target.value)}
            />
            <Button type="submit" variant="primary" size="sm" disabled={!lookupRef.trim() || reconciling}>
              Verify Reference
            </Button>
          </form>
        </div>

        {loading ? (
          <StateView kind="loading" title="Loading deposits" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void load()} />
        ) : items.length === 0 ? (
          <StateView
            kind="empty"
            title="No deposits found"
            message="No deposit records match the selected filters."
          />
        ) : (
          <DataTable
            caption="Deposit Records"
            rows={items}
            columns={columns}
            rowKey={(r) => r.id}
          />
        )}

        <ConfirmDialog
          open={Boolean(reconcileTarget)}
          title="Verify Payment Server-Side"
          description={
            reconcileTarget
              ? `Query the live payment provider for reference "${reconcileTarget}"? Wallet or subscription credits occur only if the provider confirms a valid, uncredited transaction.`
              : ''
          }
          confirmLabel="Run Server Verification"
          loading={reconciling}
          onConfirm={() => void handleConfirmReconcile()}
          onClose={() => setReconcileTarget(null)}
        />
      </div>
    </PermissionGuard>
  );
}
