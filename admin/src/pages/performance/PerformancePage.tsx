import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  DataTable,
  FormField,
  StateView,
  StatusBadge,
  formatDate,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { PerformanceAdminRecord } from '../../types/admin';

const PACKAGE_OPTIONS = [
  { id: 'xfx_smart', label: 'XFX SMART' },
  { id: 'xfx_smartpro', label: 'XFX SMARTPRO' },
] as const;

function formatPercentage(value: number): string {
  const sign = value > 0 ? '+' : '';
  return `${sign}${value.toFixed(2)}%`;
}

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

export function PerformancePage() {
  const { can } = useAuth();
  const canSubmit = can('submit_performance');
  const canApprove = can('approve_performance');

  const [records, setRecords] = useState<PerformanceAdminRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [packageFilter, setPackageFilter] = useState<string>('all');
  const [statusFilter, setStatusFilter] = useState<string>('all');

  const [banner, setBanner] = useState<{ tone: 'success' | 'error' | 'info'; message: string } | null>(null);

  // Submit new daily performance form
  const [packageId, setPackageId] = useState<string>('xfx_smart');
  const [tradingDate, setTradingDate] = useState<string>(() => new Date().toISOString().slice(0, 10));
  const [dailyPercentageInput, setDailyPercentageInput] = useState<string>('');
  const [notesInput, setNotesInput] = useState<string>('');
  const [formError, setFormError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  // Approve confirmation dialog
  const [approveTarget, setApproveTarget] = useState<PerformanceAdminRecord | null>(null);
  const [actionLoading, setActionLoading] = useState(false);

  // Revision workflow (immutable revision, never silent overwrite)
  const [reviseTarget, setReviseTarget] = useState<PerformanceAdminRecord | null>(null);
  const [revisePercentageInput, setRevisePercentageInput] = useState<string>('');
  const [reviseNotesInput, setReviseNotesInput] = useState<string>('');
  const [reviseFormError, setReviseFormError] = useState<string | null>(null);
  const [reviseConfirmOpen, setReviseConfirmOpen] = useState(false);

  const loadRecords = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listPerformanceRecords({
        packageId: packageFilter === 'all' ? undefined : packageFilter,
        status: statusFilter === 'all' ? undefined : statusFilter,
      });
      setRecords(res.items ?? []);
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load daily performance records.'));
    } finally {
      setLoading(false);
    }
  }, [packageFilter, statusFilter]);

  useEffect(() => {
    void loadRecords();
  }, [loadRecords]);

  const handleSubmitPerformance = async (e: FormEvent) => {
    e.preventDefault();
    if (!canSubmit || submitting) return;

    setFormError(null);
    setBanner(null);

    if (!tradingDate.trim()) {
      setFormError('Trading date is required.');
      return;
    }

    const parsedPct = Number(dailyPercentageInput);
    if (dailyPercentageInput.trim() === '' || Number.isNaN(parsedPct) || !Number.isFinite(parsedPct)) {
      setFormError('Enter a valid daily percentage (positive, zero, or negative).');
      return;
    }

    if (parsedPct < -100 || parsedPct > 100) {
      setFormError('Daily percentage must be between -100% and +100%.');
      return;
    }

    setSubmitting(true);
    try {
      const res = await adminApi.submitDailyPerformance({
        packageId,
        tradingDate: tradingDate.trim(),
        dailyPercentage: parsedPct,
        notes: notesInput.trim() || undefined,
      });
      setBanner({
        tone: 'success',
        message: `Performance record ${res.id} submitted (${formatPercentage(parsedPct)}) with status "${res.status.replace(/_/g, ' ')}".`,
      });
      setDailyPercentageInput('');
      setNotesInput('');
      await loadRecords();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to submit daily performance.'),
      });
    } finally {
      setSubmitting(false);
    }
  };

  const handleConfirmApprove = async () => {
    if (!approveTarget || !canApprove || actionLoading) return;
    setActionLoading(true);
    setBanner(null);
    try {
      const res = await adminApi.approveDailyPerformance(approveTarget.id);
      setBanner({
        tone: 'success',
        message: `Approved ${approveTarget.packageName} performance for ${formatDate(approveTarget.tradingDate)}. Investments updated: ${res.investmentsUpdated}.`,
      });
      setApproveTarget(null);
      await loadRecords();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to approve performance record.'),
      });
      setApproveTarget(null);
    } finally {
      setActionLoading(false);
    }
  };

  const startRevision = (record: PerformanceAdminRecord) => {
    setReviseTarget(record);
    setRevisePercentageInput(String(record.dailyPercentage));
    setReviseNotesInput('');
    setReviseFormError(null);
  };

  const handleRequestRevisionConfirm = (e: FormEvent) => {
    e.preventDefault();
    if (!reviseTarget || !canApprove) return;
    setReviseFormError(null);

    const parsedPct = Number(revisePercentageInput);
    if (revisePercentageInput.trim() === '' || Number.isNaN(parsedPct) || !Number.isFinite(parsedPct)) {
      setReviseFormError('Enter a valid revised daily percentage.');
      return;
    }
    if (parsedPct < -100 || parsedPct > 100) {
      setReviseFormError('Revised daily percentage must be between -100% and +100%.');
      return;
    }
    if (reviseNotesInput.trim().length < 3) {
      setReviseFormError('An immutable revision requires an explanatory note (at least 3 characters).');
      return;
    }
    setReviseConfirmOpen(true);
  };

  const handleConfirmRevision = async () => {
    if (!reviseTarget || !canApprove || actionLoading) return;
    const parsedPct = Number(revisePercentageInput);
    setActionLoading(true);
    setBanner(null);
    try {
      const res = await adminApi.reviseDailyPerformance({
        recordId: reviseTarget.id,
        newDailyPercentage: parsedPct,
        notes: reviseNotesInput.trim(),
      });
      setBanner({
        tone: 'success',
        message: `Created immutable revision ${res.revisionId} referencing ${reviseTarget.id} (${formatPercentage(parsedPct)}).`,
      });
      setReviseConfirmOpen(false);
      setReviseTarget(null);
      setRevisePercentageInput('');
      setReviseNotesInput('');
      await loadRecords();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to create performance revision.'),
      });
      setReviseConfirmOpen(false);
    } finally {
      setActionLoading(false);
    }
  };

  const columns: ColumnDef<PerformanceAdminRecord>[] = useMemo(
    () => [
      {
        key: 'tradingDate',
        header: 'Trading Date',
        sortValue: (r) => r.tradingDate ?? '',
        render: (r) => <span className="tabular-nums">{formatDate(r.tradingDate)}</span>,
      },
      {
        key: 'packageName',
        header: 'Package',
        sortValue: (r) => r.packageName,
        render: (r) => <strong>{r.packageName}</strong>,
      },
      {
        key: 'dailyPercentage',
        header: 'Daily %',
        sortValue: (r) => r.dailyPercentage,
        render: (r) => {
          const color =
            r.dailyPercentage > 0
              ? 'var(--color-success)'
              : r.dailyPercentage < 0
                ? 'var(--color-error)'
                : 'var(--color-text-primary)';
          return (
            <span className="tabular-nums" style={{ fontWeight: 600, color }}>
              {formatPercentage(r.dailyPercentage)}
            </span>
          );
        },
      },
      {
        key: 'status',
        header: 'Status',
        sortValue: (r) => r.status,
        render: (r) => (
          <div className="toolbar-group">
            <StatusBadge label={r.status} />
            {r.revisionOf && (
              <span className="mono" title={`Revision of ${r.revisionOf}`}>
                rev:{r.revisionOf.slice(0, 8)}
              </span>
            )}
          </div>
        ),
      },
      {
        key: 'notes',
        header: 'Notes',
        render: (r) => <span>{r.notes ?? '—'}</span>,
      },
      {
        key: 'submittedBy',
        header: 'Submitted By',
        render: (r) => <span className="mono">{r.submittedBy ?? '—'}</span>,
      },
      {
        key: 'approvedBy',
        header: 'Approved By',
        render: (r) => <span className="mono">{r.approvedBy ?? '—'}</span>,
      },
      {
        key: 'createdAt',
        header: 'Created',
        sortValue: (r) => r.createdAt ?? '',
        render: (r) => <span className="tabular-nums">{formatDateTime(r.createdAt)}</span>,
      },
      {
        key: 'actions',
        header: 'Actions',
        render: (r) => {
          const norm = r.status.toLowerCase();
          const isPending = norm === 'pending' || norm === 'pending_approval';
          const isApproved = norm === 'approved';

          if (!canApprove) {
            return <span className="stat-label">Read-only</span>;
          }

          return (
            <div className="toolbar-group">
              {isPending && (
                <Button size="sm" variant="primary" onClick={() => setApproveTarget(r)}>
                  Approve
                </Button>
              )}
              {isApproved && (
                <Button size="sm" variant="secondary" onClick={() => startRevision(r)}>
                  Create Revision
                </Button>
              )}
              {!isPending && !isApproved && <span className="stat-label">—</span>}
            </div>
          );
        },
      },
    ],
    [canApprove]
  );

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Daily Performance Management</h1>
          <p className="page-subtitle">
            Submit daily trading performance percentages, review pending records, approve allocations, and create immutable revisions.
          </p>
        </div>
        <Button variant="secondary" onClick={() => void loadRecords()} disabled={loading}>
          Refresh
        </Button>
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

      {canSubmit && (
        <section className="card" aria-label="Submit Daily Performance">
          <h2 className="section-title">Submit Daily Performance</h2>
          <p className="page-subtitle">
            Supports positive, zero, and negative daily percentages. Submitted records require approval before applying to active investments.
          </p>
          <form className="form-stack" style={{ marginTop: 'var(--space-4)' }} onSubmit={handleSubmitPerformance}>
            <div className="form-grid">
              <FormField label="Package" htmlFor="perf-package">
                <select
                  id="perf-package"
                  className="field-select"
                  value={packageId}
                  onChange={(e) => setPackageId(e.target.value)}
                >
                  {PACKAGE_OPTIONS.map((pkg) => (
                    <option key={pkg.id} value={pkg.id}>
                      {pkg.label}
                    </option>
                  ))}
                </select>
              </FormField>

              <FormField label="Trading Date" htmlFor="perf-date">
                <input
                  id="perf-date"
                  type="date"
                  className="field-input"
                  value={tradingDate}
                  onChange={(e) => setTradingDate(e.target.value)}
                  required
                />
              </FormField>

              <FormField label="Daily Percentage (%)" htmlFor="perf-pct" error={formError}>
                <input
                  id="perf-pct"
                  type="number"
                  step="0.01"
                  className="field-input tabular-nums"
                  placeholder="e.g. 1.25 or -0.80"
                  value={dailyPercentageInput}
                  onChange={(e) => setDailyPercentageInput(e.target.value)}
                  required
                />
              </FormField>
            </div>

            <FormField label="Notes (optional)" htmlFor="perf-notes">
              <textarea
                id="perf-notes"
                rows={2}
                className="field-textarea"
                placeholder="Optional trading desk context or session note..."
                value={notesInput}
                onChange={(e) => setNotesInput(e.target.value)}
              />
            </FormField>

            <div className="toolbar">
              <span className="stat-label">Records are immutable once approved; corrections create a new revision record.</span>
              <Button type="submit" variant="primary" loading={submitting}>
                Submit Performance
              </Button>
            </div>
          </form>
        </section>
      )}

      {reviseTarget && canApprove && (
        <section className="card-elevated" aria-label="Create Immutable Revision">
          <div className="toolbar">
            <div>
              <h2 className="section-title">Create Immutable Revision</h2>
              <p className="page-subtitle">
                Original record <span className="mono">{reviseTarget.id}</span> ({reviseTarget.packageName} ·{' '}
                {formatDate(reviseTarget.tradingDate)} · {formatPercentage(reviseTarget.dailyPercentage)}). Approved records are never overwritten.
              </p>
            </div>
            <Button variant="ghost" size="sm" onClick={() => setReviseTarget(null)}>
              Cancel Revision
            </Button>
          </div>

          <form className="form-stack" style={{ marginTop: 'var(--space-4)' }} onSubmit={handleRequestRevisionConfirm}>
            <div className="form-grid">
              <FormField label="New Daily Percentage (%)" htmlFor="revise-pct">
                <input
                  id="revise-pct"
                  type="number"
                  step="0.01"
                  className="field-input tabular-nums"
                  value={revisePercentageInput}
                  onChange={(e) => setRevisePercentageInput(e.target.value)}
                  required
                />
              </FormField>

              <FormField label="Revision Note (required)" htmlFor="revise-notes" error={reviseFormError}>
                <input
                  id="revise-notes"
                  type="text"
                  className="field-input"
                  placeholder="Reason for immutable revision..."
                  value={reviseNotesInput}
                  onChange={(e) => setReviseNotesInput(e.target.value)}
                  required
                />
              </FormField>
            </div>

            <div className="toolbar">
              <span className="stat-label">A new revision record will be linked to {reviseTarget.id}.</span>
              <Button type="submit" variant="primary">
                Review &amp; Confirm Revision
              </Button>
            </div>
          </form>
        </section>
      )}

      <section className="card">
        <div className="toolbar" style={{ marginBottom: 'var(--space-4)' }}>
          <h2 className="section-title">Performance Records</h2>
          <div className="toolbar-group">
            <select
              aria-label="Filter by package"
              className="field-select"
              value={packageFilter}
              onChange={(e) => setPackageFilter(e.target.value)}
            >
              <option value="all">All Packages</option>
              {PACKAGE_OPTIONS.map((pkg) => (
                <option key={pkg.id} value={pkg.id}>
                  {pkg.label}
                </option>
              ))}
            </select>

            <select
              aria-label="Filter by status"
              className="field-select"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="all">All Statuses</option>
              <option value="pending_approval">Pending Approval</option>
              <option value="approved">Approved</option>
              <option value="revised">Revised</option>
            </select>
          </div>
        </div>

        {loading ? (
          <StateView kind="loading" title="Loading performance records" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void loadRecords()} />
        ) : records.length === 0 ? (
          <StateView
            kind="empty"
            title="No performance records found"
            message="No daily performance submissions match the selected filters."
          />
        ) : (
          <DataTable
            caption="Daily performance history"
            rows={records}
            columns={columns}
            rowKey={(r) => r.id}
          />
        )}
      </section>

      <ConfirmDialog
        open={Boolean(approveTarget)}
        title="Approve Daily Performance"
        description={
          approveTarget
            ? `Approve ${formatPercentage(approveTarget.dailyPercentage)} for ${approveTarget.packageName} on ${formatDate(
                approveTarget.tradingDate
              )}? Once approved, this record cannot be overwritten—only revised via an immutable revision.`
            : ''
        }
        confirmLabel="Approve & Apply"
        loading={actionLoading}
        onConfirm={() => void handleConfirmApprove()}
        onClose={() => setApproveTarget(null)}
      />

      <ConfirmDialog
        open={reviseConfirmOpen}
        title="Confirm Immutable Revision"
        description={
          reviseTarget
            ? `Create an immutable revision of record ${reviseTarget.id} (${formatPercentage(
                reviseTarget.dailyPercentage
              )} → ${formatPercentage(Number(revisePercentageInput))})? Note: "${reviseNotesInput.trim()}"`
            : ''
        }
        confirmLabel="Create Revision"
        loading={actionLoading}
        onConfirm={() => void handleConfirmRevision()}
        onClose={() => setReviseConfirmOpen(false)}
      />
    </div>
  );
}
