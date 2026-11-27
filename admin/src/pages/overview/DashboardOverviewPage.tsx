import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import { ROLE_LABELS } from '../../auth/permissions';
import {
  Button,
  CurrencyAmount,
  DataTable,
  StatCard,
  StateView,
  StatusBadge,
  formatDate,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { AuditLogRecord, OverviewMetrics } from '../../types/admin';

function mapErrorMessage(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'message' in err) {
    const msg = String((err as { message?: unknown }).message ?? '').trim();
    if (msg) return msg;
  }
  return 'Unable to load dashboard overview metrics. Please try again.';
}

const AUDIT_COLUMNS: ColumnDef<AuditLogRecord>[] = [
  {
    key: 'createdAt',
    header: 'Timestamp',
    sortValue: (row) => row.createdAt ?? '',
    render: (row) => <span className="tabular-nums">{formatDateTime(row.createdAt)}</span>,
  },
  {
    key: 'actor',
    header: 'Actor',
    sortValue: (row) => row.actorId,
    render: (row) => (
      <div className="form-stack">
        <span className="mono">{row.actorId}</span>
        <StatusBadge label={row.actorRole} tone="neutral" />
      </div>
    ),
  },
  {
    key: 'action',
    header: 'Action',
    sortValue: (row) => row.action,
    render: (row) => <span className="mono">{row.action}</span>,
  },
  {
    key: 'target',
    header: 'Target',
    render: (row) => (
      <span className="mono">
        {row.targetCollection}/{row.targetId}
      </span>
    ),
  },
  {
    key: 'reason',
    header: 'Reason',
    render: (row) => row.reason || '—',
  },
];

export function DashboardOverviewPage() {
  const { adminRole, can } = useAuth();
  const [metrics, setMetrics] = useState<OverviewMetrics | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadMetrics = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await adminApi.getOverviewMetrics();
      setMetrics(data);
    } catch (err) {
      setError(mapErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadMetrics();
  }, [loadMetrics]);

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Operations Overview</h1>
          <p className="page-subtitle">
            {adminRole ? `Signed in as ${ROLE_LABELS[adminRole]}` : 'Platform operational summary'}
          </p>
        </div>

        <div className="toolbar-group">
          {can('view_investors') && (
            <Link to="/investors" className="btn btn-secondary btn-sm">
              Investors
            </Link>
          )}
          {can('review_kyc') && (
            <Link to="/kyc" className="btn btn-secondary btn-sm">
              KYC Queue
            </Link>
          )}
          {can('manage_withdrawals') && (
            <Link to="/withdrawals" className="btn btn-secondary btn-sm">
              Withdrawals
            </Link>
          )}
          <Button variant="secondary" size="sm" onClick={loadMetrics} loading={loading}>
            Refresh
          </Button>
        </div>
      </div>

      {loading && !metrics ? (
        <StateView
          kind="loading"
          title="Loading overview metrics"
          message="Retrieving live platform figures from backend..."
        />
      ) : error && !metrics ? (
        <StateView kind="error" title="Overview unavailable" message={error} onRetry={loadMetrics} />
      ) : !metrics ? (
        <StateView
          kind="unavailable"
          title="Overview not available"
          message="No overview metrics were returned by the backend."
          onRetry={loadMetrics}
        />
      ) : (
        <>
          <section className="form-stack">
            <h2 className="section-title">Accounts & Operations Queue</h2>
            <div className="stats-grid">
              <StatCard label="Total Investors" value={metrics.totalInvestors.toLocaleString()} />
              <StatCard
                label="Active Subscribers"
                value={metrics.activeSubscribers.toLocaleString()}
                hint={`SMART: ${metrics.smartSubscribers.toLocaleString()} · SMARTPRO: ${metrics.smartproSubscribers.toLocaleString()}`}
              />
              <StatCard
                label="Expired Subscriptions"
                value={metrics.expiredSubscriptions.toLocaleString()}
              />
              <StatCard label="Pending KYC Reviews" value={metrics.pendingKycCount.toLocaleString()} />
              <StatCard
                label="Pending Withdrawals"
                value={metrics.pendingWithdrawalsCount.toLocaleString()}
              />
              <StatCard
                label="Pending Daily Performance"
                value={metrics.pendingPerformanceCount.toLocaleString()}
              />
            </div>
          </section>

          <section className="two-col-grid">
            <div className="card-elevated form-stack">
              <h2 className="section-title">NGN Financial Totals</h2>
              <div className="stats-grid">
                <StatCard
                  label="Verified Deposits (NGN)"
                  value={<CurrencyAmount amount={metrics.verifiedDepositsNgn} currency="NGN" />}
                />
                <StatCard
                  label="Active Capital (NGN)"
                  value={<CurrencyAmount amount={metrics.activeCapitalNgn} currency="NGN" />}
                />
                <StatCard
                  label="Subscription Revenue (NGN)"
                  value={<CurrencyAmount amount={metrics.subscriptionRevenueNgn} currency="NGN" />}
                />
                <StatCard
                  label="Pending Withdrawals (NGN)"
                  value={<CurrencyAmount amount={metrics.pendingWithdrawalsNgn} currency="NGN" />}
                />
                <StatCard
                  label="Completed Withdrawals (NGN)"
                  value={<CurrencyAmount amount={metrics.completedWithdrawalsNgn} currency="NGN" />}
                />
                <StatCard
                  label="Pending Commissions (NGN)"
                  value={<CurrencyAmount amount={metrics.pendingCommissionNgn} currency="NGN" />}
                />
              </div>
            </div>

            <div className="card-elevated form-stack">
              <h2 className="section-title">USD Financial Totals</h2>
              <div className="stats-grid">
                <StatCard
                  label="Verified Deposits (USD)"
                  value={<CurrencyAmount amount={metrics.verifiedDepositsUsd} currency="USD" />}
                />
                <StatCard
                  label="Active Capital (USD)"
                  value={<CurrencyAmount amount={metrics.activeCapitalUsd} currency="USD" />}
                />
                <StatCard
                  label="Subscription Revenue (USD)"
                  value={<CurrencyAmount amount={metrics.subscriptionRevenueUsd} currency="USD" />}
                />
                <StatCard
                  label="Pending Withdrawals (USD)"
                  value={<CurrencyAmount amount={metrics.pendingWithdrawalsUsd} currency="USD" />}
                />
                <StatCard
                  label="Completed Withdrawals (USD)"
                  value={<CurrencyAmount amount={metrics.completedWithdrawalsUsd} currency="USD" />}
                />
                <StatCard
                  label="Pending Commissions (USD)"
                  value={<CurrencyAmount amount={metrics.pendingCommissionUsd} currency="USD" />}
                />
              </div>
            </div>
          </section>

          <section className="card-elevated form-stack">
            <div className="toolbar">
              <h2 className="section-title">Latest Reported Performance</h2>
              {can('submit_performance') && (
                <Link to="/performance" className="btn btn-secondary btn-sm">
                  Manage Performance
                </Link>
              )}
            </div>

            {metrics.latestPerformance ? (
              <div className="stats-grid">
                <StatCard label="Package" value={metrics.latestPerformance.packageName} />
                <StatCard
                  label="Daily Percentage"
                  value={`${metrics.latestPerformance.dailyPercentage}%`}
                />
                <StatCard
                  label="Trading Date"
                  value={formatDate(metrics.latestPerformance.tradingDate)}
                />
              </div>
            ) : (
              <StateView
                kind="unavailable"
                title="No performance reported yet"
                message="No approved daily trading performance record has been published yet."
              />
            )}
          </section>

          <section className="form-stack">
            <div className="toolbar">
              <h2 className="section-title">Recent Audit Activity</h2>
              {can('view_audit_logs') && (
                <Link to="/audit-logs" className="btn btn-secondary btn-sm">
                  View Full Audit Log
                </Link>
              )}
            </div>

            {metrics.recentAuditLogs.length === 0 ? (
              <StateView
                kind="empty"
                title="No audit activity yet"
                message="Administrative actions will appear here once recorded."
              />
            ) : (
              <DataTable
                caption="Recent administrative audit events"
                rows={metrics.recentAuditLogs}
                columns={AUDIT_COLUMNS}
                rowKey={(row) => row.id}
                pageSize={10}
              />
            )}
          </section>
        </>
      )}
    </div>
  );
}
