import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  CurrencyAmount,
  DataTable,
  StatCard,
  StateView,
  StatusBadge,
  formatCurrency,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type {
  AdminReferralCommission,
  AdminReferralRecord,
  ReferralOverview,
  WithdrawalAdminRecord,
} from '../../types/admin';
import {
  formatCommissionTypeLabel,
  formatRateOrUnconfigured,
  formatWithdrawalTypeLabel,
  isReferralWithdrawalType,
  isReversibleCommission,
} from './referralHelpers';

type ReferralTab = 'overview' | 'records' | 'commissions' | 'withdrawals';
type WithdrawalAction = 'under_review' | 'approve' | 'processing' | 'paid' | 'reject';

interface PendingWithdrawalAction {
  record: WithdrawalAdminRecord;
  action: WithdrawalAction;
  title: string;
  description: string;
  confirmLabel: string;
  confirmVariant: 'primary' | 'danger';
}

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

const TABS: ReadonlyArray<{ id: ReferralTab; label: string }> = [
  { id: 'overview', label: 'Overview' },
  { id: 'records', label: 'Referral Records' },
  { id: 'commissions', label: 'Commission Ledger' },
  { id: 'withdrawals', label: 'Referral Withdrawals' },
];

export function ReferralsPage() {
  const { can } = useAuth();
  const canManageReferrals = can('manage_referrals');
  const canManageWithdrawals = can('manage_withdrawals');

  const [activeTab, setActiveTab] = useState<ReferralTab>('overview');
  const [banner, setBanner] = useState<{
    tone: 'success' | 'error' | 'info' | 'warning';
    message: string;
  } | null>(null);

  // Overview state
  const [overview, setOverview] = useState<ReferralOverview | null>(null);
  const [overviewLoading, setOverviewLoading] = useState(true);
  const [overviewError, setOverviewError] = useState<string | null>(null);

  // Referral Records state
  const [referrals, setReferrals] = useState<AdminReferralRecord[]>([]);
  const [referralsLoading, setReferralsLoading] = useState(false);
  const [referralsError, setReferralsError] = useState<string | null>(null);
  const [recordSearch, setRecordSearch] = useState('');
  const [recordStatusFilter, setRecordStatusFilter] = useState('');

  // Commission Ledger state
  const [commissions, setCommissions] = useState<AdminReferralCommission[]>([]);
  const [commissionsLoading, setCommissionsLoading] = useState(false);
  const [commissionsError, setCommissionsError] = useState<string | null>(null);
  const [commTypeFilter, setCommTypeFilter] = useState('');
  const [commCurrencyFilter, setCommCurrencyFilter] = useState('');
  const [commStatusFilter, setCommStatusFilter] = useState('');
  const [commSearchInput, setCommSearchInput] = useState('');
  const [commFromDate, setCommFromDate] = useState('');
  const [commToDate, setCommToDate] = useState('');
  const [pendingReversal, setPendingReversal] = useState<AdminReferralCommission | null>(null);

  // Referral Withdrawals state
  const [withdrawals, setWithdrawals] = useState<WithdrawalAdminRecord[]>([]);
  const [withdrawalsLoading, setWithdrawalsLoading] = useState(false);
  const [withdrawalsError, setWithdrawalsError] = useState<string | null>(null);
  const [wdTypeFilter, setWdTypeFilter] = useState('');
  const [wdStatusFilter, setWdStatusFilter] = useState('');
  const [wdCurrencyFilter, setWdCurrencyFilter] = useState('');
  const [pendingWdAction, setPendingWdAction] = useState<PendingWithdrawalAction | null>(null);

  const [mutating, setMutating] = useState(false);

  const loadOverview = useCallback(async () => {
    setOverviewLoading(true);
    setOverviewError(null);
    try {
      const data = await adminApi.getReferralOverview();
      setOverview(data);
    } catch (err) {
      setOverviewError(getErrorMessage(err, 'Unable to load referral program overview.'));
    } finally {
      setOverviewLoading(false);
    }
  }, []);

  const loadReferrals = useCallback(async () => {
    setReferralsLoading(true);
    setReferralsError(null);
    try {
      const res = await adminApi.listReferrals({
        search: recordSearch.trim() || undefined,
        status: recordStatusFilter || undefined,
      });
      setReferrals(res.items ?? []);
    } catch (err) {
      setReferralsError(getErrorMessage(err, 'Unable to load referral records.'));
    } finally {
      setReferralsLoading(false);
    }
  }, [recordSearch, recordStatusFilter]);

  const loadCommissions = useCallback(async () => {
    setCommissionsLoading(true);
    setCommissionsError(null);
    try {
      const res = await adminApi.listReferralCommissions({
        type: commTypeFilter || undefined,
        currency: commCurrencyFilter || undefined,
        status: commStatusFilter || undefined,
        fromDate: commFromDate ? `${commFromDate}T00:00:00.000Z` : undefined,
        toDate: commToDate ? `${commToDate}T23:59:59.999Z` : undefined,
      });
      setCommissions(res.items ?? []);
    } catch (err) {
      setCommissionsError(getErrorMessage(err, 'Unable to load referral commission ledger.'));
    } finally {
      setCommissionsLoading(false);
    }
  }, [commTypeFilter, commCurrencyFilter, commStatusFilter, commFromDate, commToDate]);

  const loadWithdrawals = useCallback(async () => {
    if (!canManageWithdrawals) return;
    setWithdrawalsLoading(true);
    setWithdrawalsError(null);
    try {
      const res = await adminApi.listWithdrawals({
        type: wdTypeFilter || undefined,
        status: wdStatusFilter || undefined,
        currency: wdCurrencyFilter || undefined,
      });
      const referralOnly = (res.items ?? []).filter((w) => isReferralWithdrawalType(w.type));
      setWithdrawals(referralOnly);
    } catch (err) {
      setWithdrawalsError(getErrorMessage(err, 'Unable to load referral withdrawal requests.'));
    } finally {
      setWithdrawalsLoading(false);
    }
  }, [canManageWithdrawals, wdTypeFilter, wdStatusFilter, wdCurrencyFilter]);

  useEffect(() => {
    void loadOverview();
  }, [loadOverview]);

  useEffect(() => {
    if (activeTab === 'records') {
      void loadReferrals();
    }
  }, [activeTab, loadReferrals]);

  useEffect(() => {
    if (activeTab === 'commissions') {
      void loadCommissions();
    }
  }, [activeTab, loadCommissions]);

  useEffect(() => {
    if (activeTab === 'withdrawals') {
      void loadWithdrawals();
    }
  }, [activeTab, loadWithdrawals]);

  const handleRefreshActive = () => {
    void loadOverview();
    if (activeTab === 'records') void loadReferrals();
    if (activeTab === 'commissions') void loadCommissions();
    if (activeTab === 'withdrawals') void loadWithdrawals();
  };

  // Client-side search across user IDs, names, emails, and source reference on the ledger
  const filteredCommissions = useMemo(() => {
    const query = commSearchInput.trim().toLowerCase();
    if (!query) return commissions;
    return commissions.filter((c) => {
      const haystack = [
        c.referrerId,
        c.referrerName,
        c.referrerEmail,
        c.referredUserId,
        c.referredName,
        c.referredEmail,
        c.sourceId,
        c.packageName ?? '',
      ]
        .join(' ')
        .toLowerCase();
      return haystack.includes(query);
    });
  }, [commissions, commSearchInput]);

  // Referral withdrawals summary (NGN and USD strictly separated)
  const withdrawalSummary = useMemo(() => {
    let ngnTotal = 0;
    let usdTotal = 0;
    let awaitingCount = 0;
    for (const row of withdrawals) {
      const s = row.status.toLowerCase();
      if (s === 'requested' || s === 'pending' || s === 'under_review') {
        awaitingCount += 1;
      }
      if (row.currency === 'NGN') ngnTotal += row.amount ?? 0;
      if (row.currency === 'USD') usdTotal += row.amount ?? 0;
    }
    return { ngnTotal, usdTotal, awaitingCount };
  }, [withdrawals]);

  // Commission reversal handler
  const handleConfirmReversal = async (reason: string) => {
    if (!canManageReferrals || !pendingReversal || mutating) return;
    setMutating(true);
    setBanner(null);
    try {
      const res = await adminApi.reverseReferralCommission({
        commissionId: pendingReversal.id,
        reason,
      });
      const shortfallNote =
        res.shortfall > 0
          ? ` Wallet shortfall recorded: ${formatCurrency(res.shortfall, pendingReversal.currency)}.`
          : '';
      setPendingReversal(null);
      setBanner({
        tone: 'success',
        message: `Commission reversed (reversal ID: ${res.reversalId}).${shortfallNote}`,
      });
      await Promise.all([loadOverview(), loadCommissions()]);
    } catch (err) {
      setPendingReversal(null);
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to reverse referral commission.'),
      });
    } finally {
      setMutating(false);
    }
  };

  // Withdrawal action handler
  const openWithdrawalAction = (record: WithdrawalAdminRecord, action: WithdrawalAction) => {
    const typeLabel = formatWithdrawalTypeLabel(record.type);
    const refLabel = `${record.reference} (${typeLabel} · ${formatCurrency(record.amount, record.currency)})`;
    const configs: Record<
      WithdrawalAction,
      Omit<PendingWithdrawalAction, 'record' | 'action'>
    > = {
      under_review: {
        title: 'Mark Referral Withdrawal Under Review',
        description: `Move ${refLabel} to under review? An audit reason is required.`,
        confirmLabel: 'Mark Under Review',
        confirmVariant: 'primary',
      },
      approve: {
        title: 'Approve Referral Withdrawal',
        description: `Approve ${refLabel}? Server validation will verify wallet rules and log this decision.`,
        confirmLabel: 'Approve Withdrawal',
        confirmVariant: 'primary',
      },
      processing: {
        title: 'Mark Referral Withdrawal Processing',
        description: `Mark ${refLabel} as processing for payout? An audit reason is required.`,
        confirmLabel: 'Mark Processing',
        confirmVariant: 'primary',
      },
      paid: {
        title: 'Mark Referral Withdrawal Paid',
        description: `Confirm payout settlement for ${refLabel}? This finalizes the withdrawal and updates the referral wallet.`,
        confirmLabel: 'Mark Paid',
        confirmVariant: 'primary',
      },
      reject: {
        title: 'Reject Referral Withdrawal',
        description: `Reject ${refLabel} and refund the reserved amount back to the referrer's available balance?`,
        confirmLabel: 'Reject Withdrawal',
        confirmVariant: 'danger',
      },
    };

    setPendingWdAction({
      record,
      action,
      ...configs[action],
    });
  };

  const handleConfirmWithdrawalAction = async (reason: string) => {
    if (!canManageWithdrawals || !pendingWdAction || mutating) return;
    setMutating(true);
    setBanner(null);
    try {
      const res = await adminApi.processWithdrawalAction({
        withdrawalId: pendingWdAction.record.id,
        action: pendingWdAction.action,
        reason,
      });
      const ref = pendingWdAction.record.reference;
      setPendingWdAction(null);
      setBanner({
        tone: 'success',
        message: `Referral withdrawal ${ref} updated to "${res.status}".`,
      });
      await Promise.all([loadOverview(), loadWithdrawals()]);
    } catch (err) {
      setPendingWdAction(null);
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Unable to process referral withdrawal action.'),
      });
    } finally {
      setMutating(false);
    }
  };

  // Columns: Referral Records
  const referralRecordColumns: ColumnDef<AdminReferralRecord>[] = useMemo(
    () => [
      {
        key: 'referrer',
        header: 'Referrer',
        sortValue: (r) => r.referrerName,
        render: (r) => (
          <div>
            <div>
              <strong>{r.referrerName}</strong>
            </div>
            <div className="stat-hint">{r.referrerEmail || r.referrerId}</div>
          </div>
        ),
      },
      {
        key: 'referred',
        header: 'Referred Investor',
        sortValue: (r) => r.referredName,
        render: (r) => (
          <div>
            <div>
              <strong>{r.referredName}</strong>
            </div>
            <div className="stat-hint">{r.referredEmail || r.referredUserId}</div>
          </div>
        ),
      },
      {
        key: 'referralCodeUsed',
        header: 'Referral Code',
        sortValue: (r) => r.referralCodeUsed,
        render: (r) => <span className="mono">{r.referralCodeUsed || '—'}</span>,
      },
      {
        key: 'registeredAt',
        header: 'Registered',
        sortValue: (r) => r.registeredAt ?? '',
        render: (r) => <span className="tabular-nums">{formatDateTime(r.registeredAt)}</span>,
      },
      {
        key: 'subscriptionStatus',
        header: 'Subscription & Package',
        sortValue: (r) => r.subscriptionStatus,
        render: (r) => (
          <div>
            <StatusBadge label={r.subscriptionStatus} />
            {r.selectedPackageName && <div className="stat-hint">{r.selectedPackageName}</div>}
          </div>
        ),
      },
      {
        key: 'investmentStatus',
        header: 'Investment',
        sortValue: (r) => r.investmentStatus,
        render: (r) => <StatusBadge label={r.investmentStatus} />,
      },
      {
        key: 'directCommissions',
        header: 'Direct Commissions',
        sortValue: (r) => r.totalDirectCommissionNgn,
        render: (r) => (
          <div>
            <div>
              <CurrencyAmount amount={r.totalDirectCommissionNgn} currency="NGN" />
            </div>
            <div className="stat-hint">
              <CurrencyAmount amount={r.totalDirectCommissionUsd} currency="USD" />
            </div>
          </div>
        ),
      },
      {
        key: 'profitShareCommissions',
        header: 'Profit Share Commissions',
        sortValue: (r) => r.totalProfitShareCommissionNgn,
        render: (r) => (
          <div>
            <div>
              <CurrencyAmount amount={r.totalProfitShareCommissionNgn} currency="NGN" />
            </div>
            <div className="stat-hint">
              <CurrencyAmount amount={r.totalProfitShareCommissionUsd} currency="USD" />
            </div>
          </div>
        ),
      },
      {
        key: 'eligibleProfits',
        header: 'Total Eligible Profits',
        sortValue: (r) => r.totalEligibleProfitNgn,
        render: (r) => (
          <div>
            <div>
              <CurrencyAmount amount={r.totalEligibleProfitNgn} currency="NGN" />
            </div>
            <div className="stat-hint">
              <CurrencyAmount amount={r.totalEligibleProfitUsd} currency="USD" />
            </div>
          </div>
        ),
      },
    ],
    []
  );

  // Columns: Commission Ledger
  const commissionColumns: ColumnDef<AdminReferralCommission>[] = useMemo(
    () => [
      {
        key: 'createdAt',
        header: 'Date',
        sortValue: (c) => c.createdAt ?? '',
        render: (c) => <span className="tabular-nums">{formatDateTime(c.createdAt)}</span>,
      },
      {
        key: 'type',
        header: 'Type',
        sortValue: (c) => c.type,
        render: (c) => (
          <StatusBadge label={formatCommissionTypeLabel(c.type)} tone="primary" />
        ),
      },
      {
        key: 'entryKind',
        header: 'Entry Kind',
        sortValue: (c) => c.entryKind,
        render: (c) => (
          <StatusBadge
            label={c.entryKind}
            tone={c.entryKind === 'reversal' ? 'error' : c.entryKind === 'adjustment' ? 'warning' : 'neutral'}
          />
        ),
      },
      {
        key: 'referrer',
        header: 'Referrer',
        sortValue: (c) => c.referrerName,
        render: (c) => (
          <div>
            <div>{c.referrerName}</div>
            <div className="stat-hint">{c.referrerEmail || c.referrerId}</div>
          </div>
        ),
      },
      {
        key: 'referred',
        header: 'Referred User',
        sortValue: (c) => c.referredName,
        render: (c) => (
          <div>
            <div>{c.referredName}</div>
            <div className="stat-hint">{c.referredEmail || c.referredUserId}</div>
          </div>
        ),
      },
      {
        key: 'currency',
        header: 'Currency',
        sortValue: (c) => c.currency,
        render: (c) => <span>{c.currency}</span>,
      },
      {
        key: 'commissionAmount',
        header: 'Amount',
        sortValue: (c) => c.commissionAmount,
        render: (c) => (
          <strong>
            <CurrencyAmount amount={c.commissionAmount} currency={c.currency} />
          </strong>
        ),
      },
      {
        key: 'baseAndRate',
        header: 'Base Amount & Rate',
        sortValue: (c) => c.baseAmount,
        render: (c) => (
          <div>
            <div>
              <CurrencyAmount amount={c.baseAmount} currency={c.currency} />
            </div>
            <div className="stat-hint tabular-nums">@ {c.ratePercent.toFixed(2)}%</div>
          </div>
        ),
      },
      {
        key: 'source',
        header: 'Source Reference',
        render: (c) => (
          <div>
            <div className="mono">{c.sourceId || '—'}</div>
            <div className="stat-hint">
              {[c.sourceCollection, c.packageName].filter(Boolean).join(' · ') || '—'}
            </div>
          </div>
        ),
      },
      {
        key: 'status',
        header: 'Status',
        sortValue: (c) => c.status,
        render: (c) => (
          <div>
            <StatusBadge
              label={c.status}
              tone={
                c.status === 'credited'
                  ? 'success'
                  : c.status === 'reversed'
                  ? 'error'
                  : c.status === 'adjusted'
                  ? 'warning'
                  : undefined
              }
            />
            {c.reversalReason && <div className="stat-hint">{c.reversalReason}</div>}
            {c.shortfall > 0 && (
              <div className="stat-hint">
                Shortfall: <CurrencyAmount amount={c.shortfall} currency={c.currency} />
              </div>
            )}
          </div>
        ),
      },
      {
        key: 'actions',
        header: 'Action',
        render: (c) => {
          if (!canManageReferrals || !isReversibleCommission(c)) {
            return <span className="stat-label">—</span>;
          }
          return (
            <Button
              size="sm"
              variant="danger"
              disabled={mutating}
              onClick={() => setPendingReversal(c)}
            >
              Reverse
            </Button>
          );
        },
      },
    ],
    [canManageReferrals, mutating]
  );

  // Columns: Referral Withdrawals
  const withdrawalColumns: ColumnDef<WithdrawalAdminRecord>[] = useMemo(
    () => [
      {
        key: 'requestedAt',
        header: 'Requested',
        sortValue: (r) => r.requestedAt ?? '',
        render: (r) => <span className="tabular-nums">{formatDateTime(r.requestedAt)}</span>,
      },
      {
        key: 'reference',
        header: 'Reference',
        sortValue: (r) => r.reference,
        render: (r) => <span className="mono">{r.reference}</span>,
      },
      {
        key: 'investor',
        header: 'Referrer',
        sortValue: (r) => r.investorName ?? r.userId,
        render: (r) => (
          <div>
            <div>{r.investorName ?? 'Investor'}</div>
            <div className="mono">{r.userId}</div>
          </div>
        ),
      },
      {
        key: 'type',
        header: 'Wallet Type',
        sortValue: (r) => r.type,
        render: (r) => <StatusBadge label={formatWithdrawalTypeLabel(r.type)} tone="primary" />,
      },
      {
        key: 'amount',
        header: 'Amount',
        sortValue: (r) => r.amount,
        render: (r) => (
          <strong>
            <CurrencyAmount amount={r.amount} currency={r.currency} />
          </strong>
        ),
      },
      {
        key: 'destination',
        header: 'Destination',
        render: (r) => r.destinationSummary || '—',
      },
      {
        key: 'status',
        header: 'Status',
        sortValue: (r) => r.status,
        render: (r) => (
          <div>
            <StatusBadge label={r.status} />
            {r.rejectionReason && <div className="stat-hint">{r.rejectionReason}</div>}
          </div>
        ),
      },
      {
        key: 'actions',
        header: 'Actions',
        render: (r) => {
          const s = r.status.toLowerCase();
          const canReview = s === 'requested' || s === 'pending';
          const canApprove = s === 'requested' || s === 'pending' || s === 'under_review';
          const canProcessing = s === 'approved';
          const canPaid = s === 'approved' || s === 'processing';
          const canReject = s !== 'paid' && s !== 'rejected' && s !== 'cancelled';

          if (!canReview && !canApprove && !canProcessing && !canPaid && !canReject) {
            return (
              <span className="stat-label">
                {r.paidAt ? `Paid ${formatDateTime(r.paidAt)}` : 'Finalized'}
              </span>
            );
          }

          return (
            <div className="toolbar-group">
              {canReview && (
                <Button
                  size="sm"
                  variant="secondary"
                  disabled={mutating}
                  onClick={() => openWithdrawalAction(r, 'under_review')}
                >
                  Review
                </Button>
              )}
              {canApprove && (
                <Button
                  size="sm"
                  variant="primary"
                  disabled={mutating}
                  onClick={() => openWithdrawalAction(r, 'approve')}
                >
                  Approve
                </Button>
              )}
              {canProcessing && (
                <Button
                  size="sm"
                  variant="secondary"
                  disabled={mutating}
                  onClick={() => openWithdrawalAction(r, 'processing')}
                >
                  Processing
                </Button>
              )}
              {canPaid && (
                <Button
                  size="sm"
                  variant="primary"
                  disabled={mutating}
                  onClick={() => openWithdrawalAction(r, 'paid')}
                >
                  Mark Paid
                </Button>
              )}
              {canReject && (
                <Button
                  size="sm"
                  variant="danger"
                  disabled={mutating}
                  onClick={() => openWithdrawalAction(r, 'reject')}
                >
                  Reject
                </Button>
              )}
            </div>
          );
        },
      },
    ],
    [mutating]
  );

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Referral Program</h1>
          <p className="page-subtitle">
            Monitor referral registrations, direct &amp; profit-share commissions, referral withdrawals, and program configuration (NGN and USD separated).
          </p>
        </div>
        <div className="toolbar-group">
          <Link to="/settings?tab=referrals" className="btn btn-secondary btn-sm">
            Referral Settings
          </Link>
          <Button variant="secondary" size="sm" onClick={handleRefreshActive} disabled={overviewLoading}>
            Refresh
          </Button>
        </div>
      </div>

      {banner && (
        <Banner
          tone={banner.tone}
          message={banner.message}
          action={
            <Button size="sm" variant="ghost" onClick={() => setBanner(null)}>
              Dismiss
            </Button>
          }
        />
      )}

      {/* Tab Navigation */}
      <div className="card toolbar" role="tablist" aria-label="Referral Management Sections">
        <div className="toolbar-group">
          {TABS.map((tab) => (
            <Button
              key={tab.id}
              role="tab"
              aria-selected={activeTab === tab.id}
              variant={activeTab === tab.id ? 'primary' : 'secondary'}
              size="sm"
              onClick={() => setActiveTab(tab.id)}
            >
              {tab.label}
            </Button>
          ))}
        </div>
      </div>

      {/* OVERVIEW TAB */}
      {activeTab === 'overview' && (
        <div className="form-stack">
          {overviewLoading ? (
            <StateView kind="loading" title="Loading referral overview" />
          ) : overviewError ? (
            <StateView
              kind="error"
              message={overviewError}
              onRetry={() => void loadOverview()}
            />
          ) : !overview ? (
            <StateView
              kind="unavailable"
              title="Referral overview unavailable"
              message="Unable to retrieve referral program metrics."
            />
          ) : (
            <>
              {!overview.config.configured ? (
                <Banner
                  tone="warning"
                  message="Referral program is not configured yet. Set direct referral and profit share rates in Settings before enabling commissions."
                  action={
                    canManageReferrals ? (
                      <Link to="/settings?tab=referrals" className="btn btn-secondary btn-sm">
                        Configure Now
                      </Link>
                    ) : undefined
                  }
                />
              ) : !overview.config.enabled ? (
                <Banner
                  tone="info"
                  message="Referral program is configured but currently disabled. Commissions will not be credited until enabled in Settings."
                  action={
                    canManageReferrals ? (
                      <Link to="/settings?tab=referrals" className="btn btn-secondary btn-sm">
                        Open Settings
                      </Link>
                    ) : undefined
                  }
                />
              ) : null}

              <div className="stats-grid">
                <StatCard
                  label="Program Status"
                  value={
                    !overview.config.configured ? (
                      'Not configured yet'
                    ) : (
                      <StatusBadge
                        label={overview.config.enabled ? 'active' : 'disabled'}
                        tone={overview.config.enabled ? 'success' : 'warning'}
                      />
                    )
                  }
                  hint={overview.config.referralBaseUrl ?? 'Referral base URL not set'}
                />
                <StatCard
                  label="Direct Commission Rate"
                  value={formatRateOrUnconfigured(overview.config.directCommissionPercent)}
                  hint="Applied on verified subscription payments"
                />
                <StatCard
                  label="Profit Share Rate"
                  value={formatRateOrUnconfigured(overview.config.profitSharePercent)}
                  hint="Applied on positive approved daily profits"
                />
                <StatCard
                  label="Total Registered Referrals"
                  value={overview.totalReferrals}
                  hint={`Active referrals: ${overview.activeReferrals}`}
                />
              </div>

              <div className="stats-grid">
                <StatCard
                  label="Active Referrals"
                  value={overview.activeReferrals}
                  hint="With active subscription or investment"
                />
                <StatCard
                  label="Total Direct Commissions (NGN)"
                  value={
                    <CurrencyAmount
                      amount={overview.totalDirectCommissionsNgn}
                      currency="NGN"
                    />
                  }
                />
                <StatCard
                  label="Total Direct Commissions (USD)"
                  value={
                    <CurrencyAmount
                      amount={overview.totalDirectCommissionsUsd}
                      currency="USD"
                    />
                  }
                />
                <StatCard
                  label="Total Profit Share Commissions (NGN)"
                  value={
                    <CurrencyAmount
                      amount={overview.totalProfitShareCommissionsNgn}
                      currency="NGN"
                    />
                  }
                />
                <StatCard
                  label="Total Profit Share Commissions (USD)"
                  value={
                    <CurrencyAmount
                      amount={overview.totalProfitShareCommissionsUsd}
                      currency="USD"
                    />
                  }
                />
                <StatCard
                  label="Outstanding Direct Liability (NGN)"
                  value={
                    <CurrencyAmount
                      amount={overview.outstandingDirectLiabilityNgn}
                      currency="NGN"
                    />
                  }
                  hint="Available across referrer direct wallets"
                />
                <StatCard
                  label="Outstanding Direct Liability (USD)"
                  value={
                    <CurrencyAmount
                      amount={overview.outstandingDirectLiabilityUsd}
                      currency="USD"
                    />
                  }
                  hint="Available across referrer direct wallets"
                />
                <StatCard
                  label="Outstanding Profit Share Liability (NGN)"
                  value={
                    <CurrencyAmount
                      amount={overview.outstandingProfitShareLiabilityNgn}
                      currency="NGN"
                    />
                  }
                  hint="Available across referrer profit share wallets"
                />
                <StatCard
                  label="Outstanding Profit Share Liability (USD)"
                  value={
                    <CurrencyAmount
                      amount={overview.outstandingProfitShareLiabilityUsd}
                      currency="USD"
                    />
                  }
                  hint="Available across referrer profit share wallets"
                />
                <StatCard
                  label="Pending Referral Withdrawals (NGN)"
                  value={
                    <CurrencyAmount
                      amount={overview.totalPendingWithdrawalsNgn}
                      currency="NGN"
                    />
                  }
                />
                <StatCard
                  label="Pending Referral Withdrawals (USD)"
                  value={
                    <CurrencyAmount
                      amount={overview.totalPendingWithdrawalsUsd}
                      currency="USD"
                    />
                  }
                />
                <StatCard
                  label="Total Referral Withdrawals Paid (NGN)"
                  value={
                    <CurrencyAmount amount={overview.totalWithdrawnNgn} currency="NGN" />
                  }
                />
                <StatCard
                  label="Total Referral Withdrawals Paid (USD)"
                  value={
                    <CurrencyAmount amount={overview.totalWithdrawnUsd} currency="USD" />
                  }
                />
              </div>
            </>
          )}
        </div>
      )}

      {/* REFERRAL RECORDS TAB */}
      {activeTab === 'records' && (
        <div className="form-stack">
          <div className="card toolbar">
            <div className="toolbar-group">
              <input
                type="search"
                aria-label="Search referrals by name, email, or code"
                className="field-input"
                placeholder="Search name, email, or code..."
                value={recordSearch}
                onChange={(e) => setRecordSearch(e.target.value)}
              />
              <select
                aria-label="Filter referrals by status"
                className="field-select"
                value={recordStatusFilter}
                onChange={(e) => setRecordStatusFilter(e.target.value)}
              >
                <option value="">All Statuses</option>
                <option value="active">Active (Subscribed or Invested)</option>
                <option value="subscribed">Subscribed</option>
                <option value="invested">Invested</option>
                <option value="registered">Registered Only</option>
              </select>
            </div>
            <span className="stat-label">{referrals.length} record(s)</span>
          </div>

          {referralsLoading ? (
            <StateView kind="loading" title="Loading referral records" />
          ) : referralsError ? (
            <StateView
              kind="error"
              message={referralsError}
              onRetry={() => void loadReferrals()}
            />
          ) : referrals.length === 0 ? (
            <StateView
              kind="empty"
              title="No referral records found"
              message="No referral relationships match the current filters."
            />
          ) : (
            <DataTable
              caption="Referral Records"
              rows={referrals}
              columns={referralRecordColumns}
              rowKey={(r) => r.id}
            />
          )}
        </div>
      )}

      {/* COMMISSION LEDGER TAB */}
      {activeTab === 'commissions' && (
        <div className="form-stack">
          <div className="card form-stack">
            <div className="toolbar">
              <div className="toolbar-group">
                <select
                  aria-label="Filter by commission type"
                  className="field-select"
                  value={commTypeFilter}
                  onChange={(e) => setCommTypeFilter(e.target.value)}
                >
                  <option value="">All Commission Types</option>
                  <option value="direct_referral">Direct Referral</option>
                  <option value="profit_share">Profit Share</option>
                </select>

                <select
                  aria-label="Filter by currency"
                  className="field-select"
                  value={commCurrencyFilter}
                  onChange={(e) => setCommCurrencyFilter(e.target.value)}
                >
                  <option value="">All Currencies</option>
                  <option value="NGN">NGN</option>
                  <option value="USD">USD</option>
                </select>

                <select
                  aria-label="Filter by status"
                  className="field-select"
                  value={commStatusFilter}
                  onChange={(e) => setCommStatusFilter(e.target.value)}
                >
                  <option value="">All Statuses</option>
                  <option value="credited">Credited</option>
                  <option value="reversed">Reversed</option>
                  <option value="adjusted">Adjusted</option>
                </select>

                <input
                  type="search"
                  aria-label="Search by user ID, name, email, or reference"
                  className="field-input"
                  placeholder="User ID, name, email, or ref..."
                  value={commSearchInput}
                  onChange={(e) => setCommSearchInput(e.target.value)}
                />

                <input
                  type="date"
                  aria-label="From date"
                  className="field-input"
                  value={commFromDate}
                  onChange={(e) => setCommFromDate(e.target.value)}
                />

                <input
                  type="date"
                  aria-label="To date"
                  className="field-input"
                  value={commToDate}
                  onChange={(e) => setCommToDate(e.target.value)}
                />

                {(commTypeFilter ||
                  commCurrencyFilter ||
                  commStatusFilter ||
                  commSearchInput ||
                  commFromDate ||
                  commToDate) && (
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => {
                      setCommTypeFilter('');
                      setCommCurrencyFilter('');
                      setCommStatusFilter('');
                      setCommSearchInput('');
                      setCommFromDate('');
                      setCommToDate('');
                    }}
                  >
                    Clear
                  </Button>
                )}
              </div>
              <span className="stat-label">{filteredCommissions.length} entry(s)</span>
            </div>
          </div>

          {commissionsLoading ? (
            <StateView kind="loading" title="Loading commission ledger" />
          ) : commissionsError ? (
            <StateView
              kind="error"
              message={commissionsError}
              onRetry={() => void loadCommissions()}
            />
          ) : filteredCommissions.length === 0 ? (
            <StateView
              kind="empty"
              title="No referral commission entries found"
              message="No direct referral or profit-share commission entries match the selected filters."
            />
          ) : (
            <DataTable
              caption="Referral Commission Ledger"
              rows={filteredCommissions}
              columns={commissionColumns}
              rowKey={(c) => c.id}
            />
          )}
        </div>
      )}

      {/* REFERRAL WITHDRAWALS TAB */}
      {activeTab === 'withdrawals' && (
        <div className="form-stack">
          {!canManageWithdrawals ? (
            <StateView
              kind="unavailable"
              title="Withdrawal Management Permission Required"
              message="Viewing and processing referral commission withdrawals requires the manage_withdrawals permission."
            />
          ) : (
            <>
              <div className="stats-grid">
                <StatCard label="Matching Referral Withdrawals" value={withdrawals.length} />
                <StatCard
                  label="Awaiting Review / Approval"
                  value={withdrawalSummary.awaitingCount}
                />
                <StatCard
                  label="NGN Total (Filtered)"
                  value={<CurrencyAmount amount={withdrawalSummary.ngnTotal} currency="NGN" />}
                />
                <StatCard
                  label="USD Total (Filtered)"
                  value={<CurrencyAmount amount={withdrawalSummary.usdTotal} currency="USD" />}
                />
              </div>

              <div className="card toolbar">
                <div className="toolbar-group">
                  <select
                    aria-label="Filter by referral wallet type"
                    className="field-select"
                    value={wdTypeFilter}
                    onChange={(e) => setWdTypeFilter(e.target.value)}
                  >
                    <option value="">All Referral Types</option>
                    <option value="direct_referral">Direct Referral</option>
                    <option value="profit_share">Profit Share</option>
                  </select>

                  <select
                    aria-label="Filter by withdrawal status"
                    className="field-select"
                    value={wdStatusFilter}
                    onChange={(e) => setWdStatusFilter(e.target.value)}
                  >
                    <option value="">All Statuses</option>
                    <option value="requested">Requested</option>
                    <option value="pending">Pending</option>
                    <option value="under_review">Under Review</option>
                    <option value="approved">Approved</option>
                    <option value="processing">Processing</option>
                    <option value="paid">Paid</option>
                    <option value="rejected">Rejected</option>
                  </select>

                  <select
                    aria-label="Filter by currency"
                    className="field-select"
                    value={wdCurrencyFilter}
                    onChange={(e) => setWdCurrencyFilter(e.target.value)}
                  >
                    <option value="">All Currencies</option>
                    <option value="NGN">NGN</option>
                    <option value="USD">USD</option>
                  </select>
                </div>
              </div>

              {withdrawalsLoading ? (
                <StateView kind="loading" title="Loading referral withdrawals" />
              ) : withdrawalsError ? (
                <StateView
                  kind="error"
                  message={withdrawalsError}
                  onRetry={() => void loadWithdrawals()}
                />
              ) : withdrawals.length === 0 ? (
                <StateView
                  kind="empty"
                  title="No referral withdrawals found"
                  message="No direct referral or profit-share withdrawal requests match the selected filters."
                />
              ) : (
                <DataTable
                  caption="Referral Withdrawal Requests"
                  rows={withdrawals}
                  columns={withdrawalColumns}
                  rowKey={(r) => r.id}
                />
              )}
            </>
          )}
        </div>
      )}

      {/* Confirmation Dialogs */}
      <ConfirmDialog
        open={Boolean(pendingReversal)}
        title="Reverse Referral Commission"
        description={
          pendingReversal
            ? `Reverse ${formatCommissionTypeLabel(pendingReversal.type)} commission of ${formatCurrency(pendingReversal.commissionAmount, pendingReversal.currency)} credited to ${pendingReversal.referrerName}? A reversal ledger entry will be created and deducted from the referrer's wallet.`
            : ''
        }
        confirmLabel="Reverse Commission"
        confirmVariant="danger"
        requireReason
        reasonLabel="Reversal reason (required)"
        loading={mutating}
        onConfirm={(reason) => void handleConfirmReversal(reason)}
        onClose={() => setPendingReversal(null)}
      />

      <ConfirmDialog
        open={Boolean(pendingWdAction)}
        title={pendingWdAction?.title ?? ''}
        description={pendingWdAction?.description ?? ''}
        confirmLabel={pendingWdAction?.confirmLabel ?? 'Confirm'}
        confirmVariant={pendingWdAction?.confirmVariant ?? 'primary'}
        requireReason
        reasonLabel="Audit reason (required)"
        loading={mutating}
        onConfirm={(reason) => void handleConfirmWithdrawalAction(reason)}
        onClose={() => setPendingWdAction(null)}
      />
    </div>
  );
}
