import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  DataTable,
  FormField,
  StatCard,
  StateView,
  StatusBadge,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { KycAdminRecord } from '../../types/admin';

function mapErrorMessage(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'message' in err) {
    const msg = String((err as { message?: unknown }).message ?? '').trim();
    if (msg) return msg;
  }
  return 'Unable to process KYC request. Please try again.';
}

function DocumentPreviewCard({ label, url }: { label: string; url: string | null }) {
  return (
    <div className="card form-stack">
      <div className="stat-label">{label}</div>
      {url ? (
        <>
          <img
            src={url}
            alt={label}
            style={{
              width: '100%',
              maxHeight: '220px',
              objectFit: 'contain',
              borderRadius: 'var(--radius-sm)',
              border: 'var(--border-hairline) solid var(--color-border)',
              backgroundColor: 'var(--color-bg)',
            }}
          />
          <a href={url} target="_blank" rel="noopener noreferrer" className="btn btn-secondary btn-sm">
            Open Full Document
          </a>
        </>
      ) : (
        <div className="stat-hint">Not provided</div>
      )}
    </div>
  );
}

export function KycQueuePage() {
  const { can } = useAuth();
  const [records, setRecords] = useState<KycAdminRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [statusFilter, setStatusFilter] = useState('pending');

  const [selected, setSelected] = useState<KycAdminRecord | null>(null);
  const [decisionModal, setDecisionModal] = useState<'verified' | 'rejected' | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [feedback, setFeedback] = useState<{ tone: 'success' | 'error'; message: string } | null>(
    null
  );

  const loadQueue = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listKycQueue({
        status: statusFilter === 'all' ? undefined : statusFilter,
      });
      const items = res.items ?? [];
      setRecords(items);
      setSelected((prev) => {
        if (!prev) return items[0] ?? null;
        return items.find((item) => item.uid === prev.uid) ?? items[0] ?? null;
      });
    } catch (err) {
      setError(mapErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, [statusFilter]);

  useEffect(() => {
    void loadQueue();
  }, [loadQueue]);

  const handleConfirmDecision = async (reason: string) => {
    if (!selected || !decisionModal) return;
    setSubmitting(true);
    setFeedback(null);
    try {
      await adminApi.reviewKycSubmission({
        uid: selected.uid,
        decision: decisionModal,
        rejectionReason: decisionModal === 'rejected' ? reason : undefined,
      });
      setDecisionModal(null);
      setFeedback({
        tone: 'success',
        message:
          decisionModal === 'verified'
            ? `KYC verified for ${selected.investorName || selected.investorEmail}.`
            : `KYC rejected for ${selected.investorName || selected.investorEmail}.`,
      });
      await loadQueue();
    } catch (err) {
      setFeedback({
        tone: 'error',
        message: mapErrorMessage(err),
      });
      setDecisionModal(null);
    } finally {
      setSubmitting(false);
    }
  };

  const columns: ColumnDef<KycAdminRecord>[] = [
    {
      key: 'investor',
      header: 'Investor',
      sortValue: (row) => row.investorName.toLowerCase(),
      render: (row) => (
        <div className="form-stack">
          <strong>{row.investorName || 'Unnamed Investor'}</strong>
          <span className="stat-label">{row.investorEmail || '—'}</span>
        </div>
      ),
    },
    {
      key: 'documentType',
      header: 'Document',
      render: (row) => row.documentType || 'Not specified',
    },
    {
      key: 'status',
      header: 'Status',
      sortValue: (row) => row.status,
      render: (row) => <StatusBadge label={row.status} />,
    },
    {
      key: 'submittedAt',
      header: 'Submitted',
      sortValue: (row) => row.submittedAt ?? '',
      render: (row) => formatDateTime(row.submittedAt),
    },
    {
      key: 'actions',
      header: 'Actions',
      render: (row) => (
        <div className="toolbar-group">
          <Button
            size="sm"
            variant={selected?.uid === row.uid ? 'primary' : 'secondary'}
            onClick={() => setSelected(row)}
          >
            Inspect
          </Button>
          <Link to={`/investors/${row.uid}`} className="btn btn-ghost btn-sm">
            Profile
          </Link>
        </div>
      ),
    },
  ];

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">KYC Verification Queue</h1>
          <p className="page-subtitle">
            Inspect submitted identity documents and record compliance verification decisions.
          </p>
        </div>

        <div className="toolbar-group">
          <FormField label="Status filter" htmlFor="kyc-status-filter">
            <select
              id="kyc-status-filter"
              className="field-select"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="all">All submissions</option>
              <option value="pending">Pending</option>
              <option value="under_review">Under review</option>
              <option value="verified">Verified</option>
              <option value="rejected">Rejected</option>
            </select>
          </FormField>
          <Button variant="secondary" size="sm" onClick={loadQueue} loading={loading}>
            Refresh
          </Button>
        </div>
      </div>

      {feedback && <Banner tone={feedback.tone} message={feedback.message} />}

      {loading && records.length === 0 ? (
        <StateView
          kind="loading"
          title="Loading KYC queue"
          message="Retrieving KYC submissions from backend..."
        />
      ) : error && records.length === 0 ? (
        <StateView kind="error" title="Unable to load KYC queue" message={error} onRetry={loadQueue} />
      ) : records.length === 0 ? (
        <StateView
          kind="empty"
          title="No KYC submissions"
          message="There are no KYC submissions matching the selected status."
        />
      ) : (
        <>
          <DataTable
            caption="KYC submissions"
            rows={records}
            columns={columns}
            rowKey={(row) => row.uid}
            pageSize={10}
          />

          {selected && (
            <section className="card-elevated form-stack">
              <div className="toolbar">
                <div>
                  <h2 className="section-title">
                    Document Review — {selected.investorName || selected.investorEmail}
                  </h2>
                  <p className="page-subtitle">
                    <span className="mono">{selected.uid}</span>
                  </p>
                </div>

                <div className="toolbar-group">
                  <StatusBadge label={selected.status} />
                  {can('review_kyc') && (
                    <>
                      <Button
                        variant="primary"
                        size="sm"
                        onClick={() => setDecisionModal('verified')}
                        disabled={selected.status === 'verified'}
                      >
                        Approve KYC
                      </Button>
                      <Button
                        variant="danger"
                        size="sm"
                        onClick={() => setDecisionModal('rejected')}
                        disabled={selected.status === 'rejected'}
                      >
                        Reject KYC
                      </Button>
                    </>
                  )}
                </div>
              </div>

              <div className="stats-grid">
                <StatCard label="Email" value={selected.investorEmail || '—'} />
                <StatCard label="Document Type" value={selected.documentType || 'Not specified'} />
                <StatCard label="Submitted" value={formatDateTime(selected.submittedAt)} />
                <StatCard label="Reviewed" value={formatDateTime(selected.reviewedAt)} />
                {selected.rejectionReason && (
                  <StatCard label="Rejection Reason" value={selected.rejectionReason} />
                )}
              </div>

              <div className="stats-grid">
                <DocumentPreviewCard label="Front Document" url={selected.frontUrl} />
                <DocumentPreviewCard label="Back Document" url={selected.backUrl} />
                <DocumentPreviewCard label="Selfie / Liveness" url={selected.selfieUrl} />
              </div>
            </section>
          )}
        </>
      )}

      <ConfirmDialog
        open={decisionModal !== null}
        title={decisionModal === 'verified' ? 'Approve KYC Submission' : 'Reject KYC Submission'}
        description={
          decisionModal === 'verified'
            ? `Confirm identity verification for ${selected?.investorName || selected?.investorEmail || 'this investor'}.`
            : `Reject KYC for ${selected?.investorName || selected?.investorEmail || 'this investor'}. Provide a clear rejection reason for the investor and audit log.`
        }
        confirmLabel={decisionModal === 'verified' ? 'Approve KYC' : 'Reject KYC'}
        confirmVariant={decisionModal === 'verified' ? 'primary' : 'danger'}
        requireReason={true}
        reasonLabel={
          decisionModal === 'rejected'
            ? 'Mandatory rejection reason'
            : 'Verification note (audit log)'
        }
        loading={submitting}
        onConfirm={handleConfirmDecision}
        onClose={() => setDecisionModal(null)}
      />
    </div>
  );
}
