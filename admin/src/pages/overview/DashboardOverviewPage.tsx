import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  Bar,
  BarChart,
  CartesianGrid,
  Legend,
  Line,
  LineChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { useAuth } from '../../auth/AuthContext';
import { ROLE_LABELS } from '../../auth/permissions';
import {
  Button,
  CurrencyAmount,
  DataTable,
  StatCard,
  StateView,
  StatusBadge,
  formatCurrency,
  formatDate,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type {
  AuditLogRecord,
  CurrencyCode,
  OverviewMetrics,
  OverviewRecentTransaction,
} from '../../types/admin';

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

const RECENT_TX_COLUMNS: ColumnDef<OverviewRecentTransaction>[] = [
  {
    key: 'createdAt',
    header: 'Timestamp',
    sortValue: (row) => row.createdAt ?? '',
    render: (row) => <span className="tabular-nums">{formatDateTime(row.createdAt)}</span>,
  },
  {
    key: 'reference',
    header: 'Reference',
    sortValue: (row) => row.reference,
    render: (row) => <span className="mono">{row.reference}</span>,
  },
  {
    key: 'type',
    header: 'Type',
    sortValue: (row) => row.type,
    render: (row) => <StatusBadge label={row.type} tone="neutral" />,
  },
  {
    key: 'amount',
    header: 'Amount',
    sortValue: (row) => row.amount,
    render: (row) => <CurrencyAmount amount={row.amount} currency={row.currency} />,
  },
  {
    key: 'status',
    header: 'Status',
    sortValue: (row) => row.status,
    render: (row) => <StatusBadge label={row.status} />,
  },
  {
    key: 'description',
    header: 'Description',
    render: (row) => row.description || '—',
  },
];

export function DashboardOverviewPage() {
  const { adminRole, can } = useAuth();
  const [metrics, setMetrics] = useState<OverviewMetrics | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [chartCurrency, setChartCurrency] = useState<CurrencyCode>('NGN');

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

  const cashflowSeries = (metrics?.charts?.dailyCashflow ?? []).map((pt) => ({
    date: pt.date.slice(5),
    deposits: chartCurrency === 'NGN' ? pt.depositsNgn : pt.depositsUsd,
    withdrawals: chartCurrency === 'NGN' ? pt.withdrawalsNgn : pt.withdrawalsUsd,
  }));

  const hasCashflowData = cashflowSeries.some((pt) => pt.deposits > 0 || pt.withdrawals > 0);
  const performanceSeries = metrics?.charts?.dailyPerformance ?? [];
  const recentTransactions = metrics?.recentTransactions ?? [];
  const recentActivities = metrics?.recentActivities ?? [];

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
            <Link to="/users" className="btn btn-secondary btn-sm">
              Users
            </Link>
          )}
          {can('review_kyc') && (
            <Link to="/users?tab=kyc" className="btn btn-secondary btn-sm">
              KYC Queue
            </Link>
          )}
          {can('manage_withdrawals') && (
            <Link to="/withdrawals" className="btn btn-secondary btn-sm">
              Withdrawals
            </Link>
          )}
          {can('view_support') && (
            <Link to="/support" className="btn btn-secondary btn-sm">
              Support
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
            <h2 className="section-title">Accounts &amp; Operations Queue</h2>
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
              <StatCard
                label="Open Support Tickets"
                value={(metrics.openSupportCount ?? 0).toLocaleString()}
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
                  label="Pending Dev Commissions (NGN)"
                  value={<CurrencyAmount amount={metrics.pendingCommissionNgn} currency="NGN" />}
                />
                <StatCard
                  label="Direct Referral Commissions (NGN)"
                  value={
                    <CurrencyAmount
                      amount={metrics.totalDirectReferralCommissionsNgn ?? 0}
                      currency="NGN"
                    />
                  }
                />
                <StatCard
                  label="Profit Share Commissions (NGN)"
                  value={
                    <CurrencyAmount
                      amount={metrics.totalProfitShareCommissionsNgn ?? 0}
                      currency="NGN"
                    />
                  }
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
                  label="Pending Dev Commissions (USD)"
                  value={<CurrencyAmount amount={metrics.pendingCommissionUsd} currency="USD" />}
                />
                <StatCard
                  label="Direct Referral Commissions (USD)"
                  value={
                    <CurrencyAmount
                      amount={metrics.totalDirectReferralCommissionsUsd ?? 0}
                      currency="USD"
                    />
                  }
                />
                <StatCard
                  label="Profit Share Commissions (USD)"
                  value={
                    <CurrencyAmount
                      amount={metrics.totalProfitShareCommissionsUsd ?? 0}
                      currency="USD"
                    />
                  }
                />
              </div>
            </div>
          </section>

          <section className="two-col-grid">
            <div className="card-elevated form-stack">
              <div className="toolbar">
                <div>
                  <h2 className="section-title">14-Day Deposits vs Withdrawals</h2>
                  <p className="page-subtitle">
                    Verified deposits and paid withdrawals ({chartCurrency} only — currencies never mixed).
                  </p>
                </div>
                <div className="toolbar-group" role="group" aria-label="Cashflow chart currency">
                  <Button
                    size="sm"
                    variant={chartCurrency === 'NGN' ? 'primary' : 'secondary'}
                    onClick={() => setChartCurrency('NGN')}
                  >
                    NGN
                  </Button>
                  <Button
                    size="sm"
                    variant={chartCurrency === 'USD' ? 'primary' : 'secondary'}
                    onClick={() => setChartCurrency('USD')}
                  >
                    USD
                  </Button>
                </div>
              </div>

              {!hasCashflowData ? (
                <StateView
                  kind="empty"
                  title={`No ${chartCurrency} cashflow in the last 14 days`}
                  message="Verified deposits and paid withdrawals will appear here once recorded."
                />
              ) : (
                <div className="chart-container">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart data={cashflowSeries}>
                      <CartesianGrid strokeDasharray="3 3" stroke="var(--color-border)" />
                      <XAxis dataKey="date" stroke="var(--color-text-secondary)" fontSize={12} />
                      <YAxis stroke="var(--color-text-secondary)" fontSize={12} />
                      <Tooltip
                        formatter={(value) =>
                          formatCurrency(Number(value ?? 0), chartCurrency)
                        }
                      />
                      <Legend />
                      <Bar dataKey="deposits" name="Deposits" fill="var(--color-success)" radius={[4, 4, 0, 0]} />
                      <Bar dataKey="withdrawals" name="Withdrawals" fill="var(--color-primary)" radius={[4, 4, 0, 0]} />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              )}
            </div>

            <div className="card-elevated form-stack">
              <div className="toolbar">
                <div>
                  <h2 className="section-title">Approved Daily Performance</h2>
                  <p className="page-subtitle">
                    Recent approved trading daily percentage returns.
                  </p>
                </div>
                {can('submit_performance') && (
                  <Link to="/investments?tab=performance" className="btn btn-secondary btn-sm">
                    Manage Performance
                  </Link>
                )}
              </div>

              {performanceSeries.length === 0 ? (
                <StateView
                  kind="empty"
                  title="No performance data yet"
                  message="Approved daily trading performance records will be charted here."
                />
              ) : (
                <div className="chart-container">
                  <ResponsiveContainer width="100%" height="100%">
                    <LineChart data={performanceSeries}>
                      <CartesianGrid strokeDasharray="3 3" stroke="var(--color-border)" />
                      <XAxis dataKey="date" stroke="var(--color-text-secondary)" fontSize={12} />
                      <YAxis stroke="var(--color-text-secondary)" fontSize={12} unit="%" />
                      <Tooltip formatter={(value) => `${Number(value ?? 0).toFixed(2)}%`} />
                      <Legend />
                      <Line
                        type="monotone"
                        dataKey="dailyPercentage"
                        name="Daily %"
                        stroke="var(--color-primary)"
                        strokeWidth={2}
                        dot={{ r: 3 }}
                      />
                    </LineChart>
                  </ResponsiveContainer>
                </div>
              )}
            </div>
          </section>

          <section className="card-elevated form-stack">
            <div className="toolbar">
              <h2 className="section-title">Latest Reported Performance</h2>
              {can('submit_performance') && (
                <Link to="/investments?tab=performance" className="btn btn-secondary btn-sm">
                  Open Performance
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

          <section className="two-col-grid">
            <div className="form-stack">
              <div className="toolbar">
                <h2 className="section-title">Recent Transactions</h2>
                {can('view_finance') && (
                  <Link to="/withdrawals?tab=transactions" className="btn btn-secondary btn-sm">
                    View All
                  </Link>
                )}
              </div>

              {recentTransactions.length === 0 ? (
                <StateView
                  kind="empty"
                  title="No transactions yet"
                  message="Wallet transactions will appear here once recorded."
                />
              ) : (
                <DataTable
                  caption="Recent wallet transactions"
                  rows={recentTransactions}
                  columns={RECENT_TX_COLUMNS}
                  rowKey={(row) => row.id}
                  pageSize={10}
                />
              )}
            </div>

            <div className="card-elevated form-stack">
              <h2 className="section-title">Recent Platform Activities</h2>
              {recentActivities.length === 0 ? (
                <StateView
                  kind="empty"
                  title="No platform activities yet"
                  message="Investor and settlement activity events will appear here."
                />
              ) : (
                <div className="activity-list">
                  {recentActivities.map((act) => (
                    <div key={act.id} className="activity-row">
                      <div>
                        <div style={{ fontWeight: 600, fontSize: 'var(--text-sm)' }}>
                          {act.title || 'Activity'}
                        </div>
                        <div className="stat-label">{act.subtitle || act.category}</div>
                        <div className="stat-hint tabular-nums">
                          {formatDateTime(act.createdAt)}
                        </div>
                      </div>
                      <div className="toolbar-group">
                        {act.amountLabel && (
                          <span className="tabular-nums" style={{ fontWeight: 600, fontSize: 'var(--text-sm)' }}>
                            {act.amountLabel}
                          </span>
                        )}
                        <StatusBadge label={act.category || 'event'} tone="neutral" />
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </section>

          <section className="form-stack">
            <div className="toolbar">
              <h2 className="section-title">Recent Audit Activity</h2>
              {can('view_audit_logs') && (
                <Link to="/settings?tab=audit" className="btn btn-secondary btn-sm">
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
