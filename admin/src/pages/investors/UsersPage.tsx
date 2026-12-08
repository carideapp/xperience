import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  DataTable,
  StateView,
  StatusBadge,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { AccountRequestRecord } from '../../types/admin';
import { InvestorsListPage } from './InvestorsListPage';
import { KycQueuePage } from './KycQueuePage';

type UsersTab = 'all' | 'kyc' | 'requests';

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

function AccountRequestsTab() {
  const { can } = useAuth();
  const canResolve = can('manage_investor_status');

  const [items, setItems] = useState<AccountRequestRecord[]>([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [typeFilter, setTypeFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [feedback, setFeedback] = useState<{ tone: 'success' | 'error'; message: string } | null>(
    null
  );
  const [pendingAction, setPendingAction] = useState<{
    record: AccountRequestRecord;
    decision: 'approved' | 'rejected';
  } | null>(null);
  const [submitting, setSubmitting] = useState(false);

  const loadRequests = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listAccountRequests({
        status: statusFilter || undefined,
        type: typeFilter || undefined,
      });
      setItems(res.items ?? []);
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load account requests.'));
    } finally {
      setLoading(false);
    }
  }, [statusFilter, typeFilter]);

  useEffect(() => {
    void loadRequests();
  }, [loadRequests]);

  const handleConfirmResolve = async (reason: string) => {
    if (!pendingAction || submitting) return;
    setSubmitting(true);
    setFeedback(null);
    try {
      await adminApi.resolveAccountRequest({
        requestId: pendingAction.record.id,
        decision: pendingAction.decision,
        reason,
      });
      setFeedback({
        tone: 'success',
        message: `Account request ${pendingAction.record.id} marked as ${pendingAction.decision}.`,
      });
      setPendingAction(null);
      await loadRequests();
    } catch (err) {
      setPendingAction(null);
      setFeedback({
        tone: 'error',
        message: getErrorMessage(err, 'Unable to resolve account request.'),
      });
    } finally {
      setSubmitting(false);
    }
  };

  const columns: ColumnDef<AccountRequestRecord>[] = useMemo(
    () => [
      {
        key: 'createdAt',
        header: 'Submitted',
        sortValue: (r) => r.createdAt ?? '',
        render: (r) => <span className="tabular-nums">{formatDateTime(r.createdAt)}</span>,
      },
      {
        key: 'investor',
        header: 'Investor',
        sortValue: (r) => r.investorName ?? r.userId,
        render: (r) => (
          <div>
            <div>
              <Link to={`/users/${r.userId}`} style={{ fontWeight: 600 }}>
                {r.investorName || r.userId}
              </Link>
            </div>
            <div className="stat-hint">{r.investorEmail || r.userId}</div>
          </div>
        ),
      },
      {
        key: 'type',
        header: 'Request Type',
        sortValue: (r) => r.type,
        render: (r) => <StatusBadge label={r.type.replace(/_/g, ' ')} tone="primary" />,
      },
      {
        key: 'details',
        header: 'Details / Reason',
        render: (r) => (
          <div>
            {r.newEmail && <div className="mono">New email: {r.newEmail}</div>}
            <div>{r.reason || '—'}</div>
          </div>
        ),
      },
      {
        key: 'status',
        header: 'Status',
        sortValue: (r) => r.status,
        render: (r) => (
          <div>
            <StatusBadge label={r.status} />
            {r.resolutionReason && <div className="stat-hint">{r.resolutionReason}</div>}
          </div>
        ),
      },
      {
        key: 'actions',
        header: 'Actions',
        render: (r) => {
          const isResolved = r.status === 'approved' || r.status === 'rejected';
          if (isResolved) {
            return (
              <span className="stat-label">
                {r.resolvedAt ? formatDateTime(r.resolvedAt) : 'Resolved'}
              </span>
            );
          }
          if (!canResolve) {
            return <span className="stat-label">Read-only</span>;
          }
          return (
            <div className="toolbar-group">
              <Button
                size="sm"
                variant="primary"
                disabled={submitting}
                onClick={() => setPendingAction({ record: r, decision: 'approved' })}
              >
                Approve
              </Button>
              <Button
                size="sm"
                variant="danger"
                disabled={submitting}
                onClick={() => setPendingAction({ record: r, decision: 'rejected' })}
              >
                Reject
              </Button>
            </div>
          );
        },
      },
    ],
    [canResolve, submitting]
  );

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h2 className="section-title">Account Requests</h2>
          <p className="page-subtitle">
            Review investor email change and account closure requests with mandatory audit logging.
          </p>
        </div>
        <Button variant="secondary" size="sm" onClick={() => void loadRequests()} loading={loading}>
          Refresh
        </Button>
      </div>

      {feedback && (
        <Banner
          tone={feedback.tone}
          message={feedback.message}
          action={
            <Button size="sm" variant="ghost" onClick={() => setFeedback(null)}>
              Dismiss
            </Button>
          }
        />
      )}

      <div className="card toolbar">
        <div className="toolbar-group">
          <select
            aria-label="Filter by request status"
            className="field-select"
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
          >
            <option value="">All Statuses</option>
            <option value="pending">Pending</option>
            <option value="approved">Approved</option>
            <option value="rejected">Rejected</option>
          </select>

          <select
            aria-label="Filter by request type"
            className="field-select"
            value={typeFilter}
            onChange={(e) => setTypeFilter(e.target.value)}
          >
            <option value="">All Types</option>
            <option value="account_closure">Account Closure</option>
            <option value="email_change">Email Change</option>
          </select>
        </div>
        <span className="stat-label">{items.length} request(s)</span>
      </div>

      {loading ? (
        <StateView kind="loading" title="Loading account requests" />
      ) : error ? (
        <StateView kind="error" message={error} onRetry={() => void loadRequests()} />
      ) : items.length === 0 ? (
        <StateView
          kind="empty"
          title="No account requests found"
          message="No investor account requests match the current filters."
        />
      ) : (
        <DataTable
          caption="Investor Account Requests"
          rows={items}
          columns={columns}
          rowKey={(r) => r.id}
        />
      )}

      <ConfirmDialog
        open={Boolean(pendingAction)}
        title={
          pendingAction?.decision === 'approved'
            ? 'Approve Account Request'
            : 'Reject Account Request'
        }
        description={
          pendingAction
            ? `${pendingAction.decision === 'approved' ? 'Approve' : 'Reject'} ${pendingAction.record.type.replace(/_/g, ' ')} request for ${pendingAction.record.investorName || pendingAction.record.userId}?`
            : ''
        }
        confirmLabel={pendingAction?.decision === 'approved' ? 'Approve Request' : 'Reject Request'}
        confirmVariant={pendingAction?.decision === 'approved' ? 'primary' : 'danger'}
        requireReason
        reasonLabel="Mandatory audit reason"
        loading={submitting}
        onConfirm={(reason) => void handleConfirmResolve(reason)}
        onClose={() => setPendingAction(null)}
      />
    </div>
  );
}

export function UsersPage() {
  const { can } = useAuth();
  const [searchParams, setSearchParams] = useSearchParams();

  const availableTabs = useMemo(() => {
    const tabs: Array<{ id: UsersTab; label: string }> = [];
    if (can('view_investors')) tabs.push({ id: 'all', label: 'All Users' });
    if (can('review_kyc')) tabs.push({ id: 'kyc', label: 'KYC Queue' });
    if (can('view_investors')) tabs.push({ id: 'requests', label: 'Account Requests' });
    return tabs;
  }, [can]);

  const requestedTab = searchParams.get('tab') as UsersTab | null;
  const activeTab: UsersTab =
    requestedTab && availableTabs.some((t) => t.id === requestedTab)
      ? requestedTab
      : availableTabs[0]?.id ?? 'all';

  const handleTabChange = (tab: UsersTab) => {
    setSearchParams({ tab }, { replace: true });
  };

  if (availableTabs.length === 0) {
    return (
      <StateView
        kind="unavailable"
        title="Access Restricted"
        message="You do not have permission to view investor or KYC sections."
      />
    );
  }

  return (
    <div className="form-stack">
      <div className="card toolbar" role="tablist" aria-label="Users Management Sections">
        <div className="toolbar-group">
          {availableTabs.map((tab) => (
            <Button
              key={tab.id}
              role="tab"
              aria-selected={activeTab === tab.id}
              variant={activeTab === tab.id ? 'primary' : 'secondary'}
              size="sm"
              onClick={() => handleTabChange(tab.id)}
            >
              {tab.label}
            </Button>
          ))}
        </div>
      </div>

      {activeTab === 'all' && <InvestorsListPage />}
      {activeTab === 'kyc' && <KycQueuePage />}
      {activeTab === 'requests' && <AccountRequestsTab />}
    </div>
  );
}
