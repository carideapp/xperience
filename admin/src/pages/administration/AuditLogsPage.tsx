import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import {
  Banner,
  Button,
  DataTable,
  FormField,
  StateView,
  StatusBadge,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { AuditLogRecord } from '../../types/admin';

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

export function AuditLogsPage() {
  const [logs, setLogs] = useState<AuditLogRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [actionFilter, setActionFilter] = useState('');
  const [appliedAction, setAppliedAction] = useState('');
  const [limit, setLimit] = useState<number>(100);

  const loadLogs = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listAuditLogs({
        action: appliedAction.trim() || undefined,
        limit,
      });
      setLogs(res.items ?? []);
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load audit logs.'));
    } finally {
      setLoading(false);
    }
  }, [appliedAction, limit]);

  useEffect(() => {
    void loadLogs();
  }, [loadLogs]);

  const handleApplyFilter = (e: FormEvent) => {
    e.preventDefault();
    setAppliedAction(actionFilter);
  };

  const columns: ColumnDef<AuditLogRecord>[] = useMemo(
    () => [
      {
        key: 'createdAt',
        header: 'Timestamp',
        sortValue: (l) => l.createdAt ?? '',
        render: (l) => <span className="tabular-nums">{formatDateTime(l.createdAt)}</span>,
      },
      {
        key: 'action',
        header: 'Action',
        sortValue: (l) => l.action,
        render: (l) => <span className="mono">{l.action}</span>,
      },
      {
        key: 'actorId',
        header: 'Actor',
        sortValue: (l) => l.actorId,
        render: (l) => (
          <div>
            <div className="mono">{l.actorId}</div>
            <StatusBadge label={l.actorRole} tone="primary" />
          </div>
        ),
      },
      {
        key: 'target',
        header: 'Target',
        render: (l) => (
          <span className="mono">
            {l.targetCollection}/{l.targetId}
          </span>
        ),
      },
      {
        key: 'reason',
        header: 'Reason',
        render: (l) => <span>{l.reason ?? '—'}</span>,
      },
      {
        key: 'metadata',
        header: 'Metadata',
        render: (l) => {
          const entries = Object.entries(l.metadata ?? {});
          if (entries.length === 0) return <span className="stat-label">—</span>;
          return (
            <details>
              <summary className="stat-label" style={{ cursor: 'pointer' }}>
                {entries.length} {entries.length === 1 ? 'field' : 'fields'}
              </summary>
              <pre className="mono" style={{ margin: 'var(--space-1) 0 0', whiteSpace: 'pre-wrap' }}>
                {JSON.stringify(l.metadata, null, 2)}
              </pre>
            </details>
          );
        },
      },
    ],
    []
  );

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Audit Logs</h1>
          <p className="page-subtitle">
            Immutable chronological trail of administrative and sensitive system operations.
          </p>
        </div>
        <Button variant="secondary" onClick={() => void loadLogs()} disabled={loading}>
          Refresh
        </Button>
      </div>

      <Banner
        tone="info"
        title="Immutable Ledger"
        message="Audit log entries are append-only and written server-side on every privileged administrative action."
      />

      <section className="card">
        <form className="toolbar" style={{ marginBottom: 'var(--space-4)' }} onSubmit={handleApplyFilter}>
          <div className="toolbar-group">
            <FormField label="Filter by Action" htmlFor="audit-action-filter">
              <input
                id="audit-action-filter"
                type="text"
                className="field-input"
                placeholder="e.g. approve_performance"
                value={actionFilter}
                onChange={(e) => setActionFilter(e.target.value)}
              />
            </FormField>

            <FormField label="Limit" htmlFor="audit-limit">
              <select
                id="audit-limit"
                className="field-select"
                value={limit}
                onChange={(e) => setLimit(Number(e.target.value))}
              >
                <option value={50}>50 records</option>
                <option value={100}>100 records</option>
                <option value={250}>250 records</option>
              </select>
            </FormField>
          </div>

          <div className="toolbar-group">
            <Button type="submit" variant="primary" size="sm">
              Apply Filter
            </Button>
            {appliedAction && (
              <Button
                type="button"
                variant="ghost"
                size="sm"
                onClick={() => {
                  setActionFilter('');
                  setAppliedAction('');
                }}
              >
                Clear
              </Button>
            )}
          </div>
        </form>

        {loading ? (
          <StateView kind="loading" title="Loading audit logs" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void loadLogs()} />
        ) : logs.length === 0 ? (
          <StateView
            kind="empty"
            title="No audit logs found"
            message="No audit log entries match your current filter."
          />
        ) : (
          <DataTable
            caption="Immutable audit log"
            rows={logs}
            columns={columns}
            rowKey={(l) => l.id}
            pageSize={20}
          />
        )}
      </section>
    </div>
  );
}
