import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { Link } from 'react-router-dom';
import {
  Button,
  DataTable,
  FormField,
  StateView,
  StatusBadge,
  formatDate,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { AdminInvestorSummary } from '../../types/admin';

function mapErrorMessage(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'message' in err) {
    const msg = String((err as { message?: unknown }).message ?? '').trim();
    if (msg) return msg;
  }
  return 'Unable to load investors. Please try again.';
}

export function InvestorsListPage() {
  const [investors, setInvestors] = useState<AdminInvestorSummary[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [searchInput, setSearchInput] = useState('');
  const [appliedSearch, setAppliedSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [kycFilter, setKycFilter] = useState('all');

  const loadInvestors = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listInvestors({
        search: appliedSearch || undefined,
        status: statusFilter === 'all' ? undefined : statusFilter,
        kycStatus: kycFilter === 'all' ? undefined : kycFilter,
      });
      setInvestors(res.items ?? []);
    } catch (err) {
      setError(mapErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, [appliedSearch, statusFilter, kycFilter]);

  useEffect(() => {
    void loadInvestors();
  }, [loadInvestors]);

  const handleSearchSubmit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setAppliedSearch(searchInput.trim());
  };

  const handleClearFilters = () => {
    setSearchInput('');
    setAppliedSearch('');
    setStatusFilter('all');
    setKycFilter('all');
  };

  const columns: ColumnDef<AdminInvestorSummary>[] = [
    {
      key: 'name',
      header: 'Investor',
      sortValue: (row) => `${row.firstName} ${row.lastName}`.trim().toLowerCase(),
      render: (row) => (
        <div className="form-stack">
          <strong>{`${row.firstName} ${row.lastName}`.trim() || 'Unnamed Investor'}</strong>
          <span className="stat-label">{row.email || '—'}</span>
        </div>
      ),
    },
    {
      key: 'contact',
      header: 'Phone / Country',
      sortValue: (row) => row.country ?? '',
      render: (row) => (
        <div className="form-stack">
          <span className="tabular-nums">{row.phoneNumber || '—'}</span>
          <span className="stat-label">{row.country || '—'}</span>
        </div>
      ),
    },
    {
      key: 'accountStatus',
      header: 'Account',
      sortValue: (row) => row.accountStatus,
      render: (row) => <StatusBadge label={row.accountStatus || 'unknown'} />,
    },
    {
      key: 'kycStatus',
      header: 'KYC',
      sortValue: (row) => row.kycStatus,
      render: (row) => <StatusBadge label={row.kycStatus || 'not_submitted'} />,
    },
    {
      key: 'package',
      header: 'Subscription',
      sortValue: (row) => row.activePackageName ?? '',
      render: (row) => (
        <div className="toolbar-group">
          <span>{row.activePackageName ?? 'None'}</span>
          {row.subscriptionStatus && <StatusBadge label={row.subscriptionStatus} />}
        </div>
      ),
    },
    {
      key: 'createdAt',
      header: 'Joined',
      sortValue: (row) => row.createdAt ?? '',
      render: (row) => <span className="tabular-nums">{formatDate(row.createdAt)}</span>,
    },
    {
      key: 'actions',
      header: 'Actions',
      render: (row) => (
        <Link to={`/investors/${row.uid}`} className="btn btn-secondary btn-sm">
          View Details
        </Link>
      ),
    },
  ];

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Investors Directory</h1>
          <p className="page-subtitle">
            Search and inspect investor accounts, KYC states, and active subscriptions.
          </p>
        </div>

        <Button variant="secondary" size="sm" onClick={loadInvestors} loading={loading}>
          Refresh
        </Button>
      </div>

      <form className="card form-grid" onSubmit={handleSearchSubmit}>
        <FormField label="Search by name, email, or UID" htmlFor="investors-search">
          <input
            id="investors-search"
            type="search"
            className="field-input"
            value={searchInput}
            onChange={(e) => setSearchInput(e.target.value)}
            placeholder="Name, email, or UID..."
          />
        </FormField>

        <FormField label="Account status" htmlFor="investors-status-filter">
          <select
            id="investors-status-filter"
            className="field-select"
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
          >
            <option value="all">All statuses</option>
            <option value="active">Active</option>
            <option value="suspended">Suspended</option>
          </select>
        </FormField>

        <FormField label="KYC status" htmlFor="investors-kyc-filter">
          <select
            id="investors-kyc-filter"
            className="field-select"
            value={kycFilter}
            onChange={(e) => setKycFilter(e.target.value)}
          >
            <option value="all">All KYC states</option>
            <option value="not_submitted">Not submitted</option>
            <option value="pending">Pending</option>
            <option value="under_review">Under review</option>
            <option value="verified">Verified</option>
            <option value="rejected">Rejected</option>
          </select>
        </FormField>

        <div className="toolbar-group">
          <Button type="submit" variant="primary" size="sm">
            Apply Search
          </Button>
          <Button type="button" variant="ghost" size="sm" onClick={handleClearFilters}>
            Reset
          </Button>
        </div>
      </form>

      {loading ? (
        <StateView
          kind="loading"
          title="Loading investors"
          message="Retrieving investor records from backend..."
        />
      ) : error ? (
        <StateView kind="error" title="Unable to load investors" message={error} onRetry={loadInvestors} />
      ) : investors.length === 0 ? (
        <StateView
          kind="empty"
          title="No investors found"
          message="No investor accounts match the current filters."
          onRetry={handleClearFilters}
          actionLabel="Clear Filters"
        />
      ) : (
        <DataTable
          caption="Registered investors"
          rows={investors}
          columns={columns}
          rowKey={(row) => row.uid}
          pageSize={15}
        />
      )}
    </div>
  );
}
