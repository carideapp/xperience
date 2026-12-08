import { useCallback, useEffect, useMemo, useState } from 'react';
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
import type { WithdrawalAdminRecord } from '../../types/admin';
import { formatWithdrawalTypeLabel } from '../referrals/referralHelpers';

type WithdrawalAction = 'under_review' | 'approve' | 'processing' | 'paid' | 'reject';

interface PendingWithdrawalAction {
  record: WithdrawalAdminRecord;
  action: WithdrawalAction;
  title: string;
  description: string;
  confirmLabel: string;
  confirmVariant: 'primary' | 'danger';
  requireReason: boolean;
}

export function WithdrawalsPage() {
  const [items, setItems] = useState<WithdrawalAdminRecord[]>([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [typeFilter, setTypeFilter] = useState('');
  const [currencyFilter, setCurrencyFilter] = useState('');
  const [fromDate, setFromDate] = useState('');
  const [toDate, setToDate] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [feedback, setFeedback] = useState<{ tone: 'success' | 'error'; message: string } | null>(null);
  const [pendingAction, setPendingAction] = useState<PendingWithdrawalAction | null>(null);
  const [submitting, setSubmitting] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listWithdrawals({
        status: statusFilter || undefined,
        type: typeFilter || undefined,
        currency: currencyFilter || undefined,
        fromDate: fromDate ? `${fromDate}T00:00:00.000Z` : undefined,
        toDate: toDate ? `${toDate}T23:59:59.999Z` : undefined,
      });
      setItems(res.items ?? []);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load withdrawal requests.');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, typeFilter, currencyFilter, fromDate, toDate]);

  useEffect(() => {
    void load();
  }, [load]);

  const summary = useMemo(() => {
    let ngnTotal = 0;
    let usdTotal = 0;
    let actionRequiredCount = 0;
    for (const row of items) {
      const s = row.status.toLowerCase();
      if (s === 'requested' || s === 'pending' || s === 'under_review') {
        actionRequiredCount += 1;
      }
      if (row.currency === 'NGN') ngnTotal += row.amount ?? 0;
      if (row.currency === 'USD') usdTotal += row.amount ?? 0;
    }
    return { ngnTotal, usdTotal, actionRequiredCount };
  }, [items]);

  const openAction = (record: WithdrawalAdminRecord, action: WithdrawalAction) => {
    const refLabel = `${record.reference} (${formatWithdrawalTypeLabel(record.type)} · ${record.currency})`;
    const bankLine = record.bankDetails
      ? ` Payout Bank: ${record.bankDetails.bankName} — ${record.bankDetails.accountNumber} (${record.bankDetails.accountName}).`
      : record.destinationSummary
      ? ` Destination: ${record.destinationSummary}.`
      : '';
    const configs: Record<WithdrawalAction, Omit<PendingWithdrawalAction, 'record' | 'action'>> = {
      under_review: {
        title: 'Mark Withdrawal Under Review',
        description: `Move ${refLabel} to under review?${bankLine}`,
        confirmLabel: 'Mark Under Review',
        confirmVariant: 'primary',
        requireReason: false,
      },
      approve: {
        title: 'Approve Withdrawal',
        description: `Approve withdrawal ${refLabel}? Server validation will verify eligibility and window rules.${bankLine}`,
        confirmLabel: 'Approve Withdrawal',
        confirmVariant: 'primary',
        requireReason: false,
      },
      processing: {
        title: 'Mark Withdrawal Processing',
        description: `Mark withdrawal ${refLabel} as processing for payout?${bankLine}`,
        confirmLabel: 'Mark Processing',
        confirmVariant: 'primary',
        requireReason: false,
      },
      paid: {
        title: 'Mark Withdrawal Paid',
        description: `Confirm payout settlement for ${refLabel}? This records the final paid state in the audit log.${bankLine}`,
        confirmLabel: 'Mark Paid',
        confirmVariant: 'primary',
        requireReason: false,
      },
      reject: {
        title: 'Reject Withdrawal',
        description: `Reject withdrawal ${refLabel}? An audit reason is required and will be recorded.${bankLine}`,
        confirmLabel: 'Reject Withdrawal',
        confirmVariant: 'danger',
        requireReason: true,
      },
    };

    setPendingAction({
      record,
      action,
      ...configs[action],
    });
  };

  const handleConfirmAction = async (reason: string) => {
    if (!pendingAction) return;
    setSubmitting(true);
    setFeedback(null);
    try {
      const res = await adminApi.processWithdrawalAction({
        withdrawalId: pendingAction.record.id,
        action: pendingAction.action,
        reason: reason || undefined,
      });
      const ref = pendingAction.record.reference;
      setPendingAction(null);
      setFeedback({
        tone: 'success',
        message: `Withdrawal ${ref} updated to "${res.status}".`,
      });
      await load();
    } catch (err) {
      setPendingAction(null);
      setFeedback({
        tone: 'error',
        message: err instanceof Error ? err.message : 'Unable to process withdrawal action.',
      });
    } finally {
      setSubmitting(false);
    }
  };

  const columns: ColumnDef<WithdrawalAdminRecord>[] = [
    {
      key: 'requestedAt',
      header: 'Requested',
      sortValue: (r) => r.requestedAt ?? '',
      render: (r) => formatDateTime(r.requestedAt),
    },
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
      key: 'type',
      header: 'Type',
      sortValue: (r) => r.type,
      render: (r) => <StatusBadge label={formatWithdrawalTypeLabel(r.type)} tone="primary" />,
    },
    {
      key: 'amount',
      header: 'Amount',
      sortValue: (r) => r.amount,
      render: (r) => <CurrencyAmount amount={r.amount} currency={r.currency} />,
    },
    {
      key: 'destination',
      header: 'Destination / Bank Details',
      render: (r) =>
        r.bankDetails ? (
          <div>
            <div>
              <strong>{r.bankDetails.bankName}</strong>
            </div>
            <div className="mono">{r.bankDetails.accountNumber}</div>
            <div className="stat-hint">{r.bankDetails.accountName}</div>
          </div>
        ) : (
          r.destinationSummary || '—'
        ),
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
          return <span className="stat-label">{r.paidAt ? `Paid ${formatDateTime(r.paidAt)}` : 'Finalized'}</span>;
        }

        return (
          <div className="toolbar-group">
            {canReview && (
              <Button size="sm" variant="secondary" disabled={submitting} onClick={() => openAction(r, 'under_review')}>
                Review
              </Button>
            )}
            {canApprove && (
              <Button size="sm" variant="primary" disabled={submitting} onClick={() => openAction(r, 'approve')}>
                Approve
              </Button>
            )}
            {canProcessing && (
              <Button size="sm" variant="secondary" disabled={submitting} onClick={() => openAction(r, 'processing')}>
                Processing
              </Button>
            )}
            {canPaid && (
              <Button size="sm" variant="primary" disabled={submitting} onClick={() => openAction(r, 'paid')}>
                Mark Paid
              </Button>
            )}
            {canReject && (
              <Button size="sm" variant="danger" disabled={submitting} onClick={() => openAction(r, 'reject')}>
                Reject
              </Button>
            )}
          </div>
        );
      },
    },
  ];

  return (
    <PermissionGuard permission="manage_withdrawals">
      <div className="form-stack">
        <div className="page-header">
          <div>
            <h1 className="page-title">Withdrawals</h1>
            <p className="page-subtitle">
              Review and process profit and matured capital withdrawal requests with server-side validation and audit logging.
            </p>
          </div>
          <Button variant="secondary" onClick={() => void load()} disabled={loading}>
            Refresh
          </Button>
        </div>

        {feedback && <Banner tone={feedback.tone} message={feedback.message} />}

        <div className="stats-grid">
          <StatCard label="Matching Requests" value={items.length} />
          <StatCard label="Awaiting Review / Approval" value={summary.actionRequiredCount} />
          <StatCard
            label="NGN Total (Filtered)"
            value={<CurrencyAmount amount={summary.ngnTotal} currency="NGN" />}
          />
          <StatCard
            label="USD Total (Filtered)"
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
              <option value="requested">Requested</option>
              <option value="pending">Pending</option>
              <option value="under_review">Under Review</option>
              <option value="approved">Approved</option>
              <option value="processing">Processing</option>
              <option value="paid">Paid</option>
              <option value="rejected">Rejected</option>
            </select>

            <select
              aria-label="Filter by withdrawal type"
              className="field-select"
              value={typeFilter}
              onChange={(e) => setTypeFilter(e.target.value)}
            >
              <option value="">All Types</option>
              <option value="profit">Profit</option>
              <option value="capital">Capital</option>
              <option value="direct_referral">Direct Referral</option>
              <option value="profit_share">Profit Share</option>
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

            <input
              type="date"
              aria-label="From date"
              className="field-input"
              value={fromDate}
              onChange={(e) => setFromDate(e.target.value)}
            />

            <input
              type="date"
              aria-label="To date"
              className="field-input"
              value={toDate}
              onChange={(e) => setToDate(e.target.value)}
            />

            {(statusFilter || typeFilter || currencyFilter || fromDate || toDate) && (
              <Button
                size="sm"
                variant="ghost"
                onClick={() => {
                  setStatusFilter('');
                  setTypeFilter('');
                  setCurrencyFilter('');
                  setFromDate('');
                  setToDate('');
                }}
              >
                Clear
              </Button>
            )}
          </div>
        </div>

        {loading ? (
          <StateView kind="loading" title="Loading withdrawals" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void load()} />
        ) : items.length === 0 ? (
          <StateView
            kind="empty"
            title="No withdrawals found"
            message="No withdrawal requests match the selected filters."
          />
        ) : (
          <DataTable
            caption="Withdrawal Requests"
            rows={items}
            columns={columns}
            rowKey={(r) => r.id}
          />
        )}

        <ConfirmDialog
          open={Boolean(pendingAction)}
          title={pendingAction?.title ?? ''}
          description={pendingAction?.description ?? ''}
          confirmLabel={pendingAction?.confirmLabel ?? 'Confirm'}
          confirmVariant={pendingAction?.confirmVariant ?? 'primary'}
          requireReason={pendingAction?.requireReason ?? false}
          reasonLabel="Rejection reason (required)"
          loading={submitting}
          onConfirm={(reason) => void handleConfirmAction(reason)}
          onClose={() => setPendingAction(null)}
        />
      </div>
    </PermissionGuard>
  );
}
