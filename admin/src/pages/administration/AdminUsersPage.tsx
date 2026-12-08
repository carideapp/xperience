import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import { useAuth } from '../../auth/AuthContext';
import {
  ROLE_LABELS,
  ROLE_PERMISSIONS,
  type AdminPermission,
} from '../../auth/permissions';
import {
  Banner,
  Button,
  ConfirmDialog,
  DataTable,
  FormField,
  StateView,
  StatusBadge,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { AdminRole, AdminUserRecord } from '../../types/admin';

const ALL_ROLES = Object.keys(ROLE_LABELS) as AdminRole[];

const ALL_PERMISSIONS: Array<{ key: AdminPermission; label: string }> = [
  { key: 'view_overview', label: 'View Overview' },
  { key: 'view_investors', label: 'View Investors' },
  { key: 'manage_investor_status', label: 'Manage Investor Status' },
  { key: 'review_kyc', label: 'Review KYC' },
  { key: 'manage_packages', label: 'Manage Packages' },
  { key: 'view_subscriptions', label: 'View Subscriptions' },
  { key: 'view_investments', label: 'View Investments' },
  { key: 'view_finance', label: 'View Finance & Deposits' },
  { key: 'manage_withdrawals', label: 'Manage Withdrawals' },
  { key: 'submit_performance', label: 'Submit Daily Performance' },
  { key: 'approve_performance', label: 'Approve & Revise Performance' },
  { key: 'view_commissions', label: 'View Commissions' },
  { key: 'manage_commissions', label: 'Manage Commissions' },
  { key: 'view_referrals', label: 'View Referrals' },
  { key: 'manage_referrals', label: 'Manage Referrals' },
  { key: 'manage_admins', label: 'Manage Admin Users & Roles' },
  { key: 'view_audit_logs', label: 'View Audit Logs' },
  { key: 'manage_platform_settings', label: 'Manage Platform Settings' },
  { key: 'view_provider_status', label: 'View Provider Status' },
  { key: 'view_support', label: 'View Support Inbox' },
  { key: 'manage_support', label: 'Reply & Resolve Support' },
];

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

export function AdminUsersPage() {
  const { user, can } = useAuth();
  const canManageAdmins = can('manage_admins');

  const [users, setUsers] = useState<AdminUserRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [banner, setBanner] = useState<{ tone: 'success' | 'error' | 'info'; message: string } | null>(null);

  // Assign role / create admin form
  const [emailInput, setEmailInput] = useState('');
  const [displayNameInput, setDisplayNameInput] = useState('');
  const [passwordInput, setPasswordInput] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [roleInput, setRoleInput] = useState<AdminRole>('support_admin');
  const [formError, setFormError] = useState<string | null>(null);
  const [assignConfirmOpen, setAssignConfirmOpen] = useState(false);

  // Revoke role confirmation
  const [revokeTarget, setRevokeTarget] = useState<AdminUserRecord | null>(null);
  const [actionLoading, setActionLoading] = useState(false);

  const loadUsers = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listAdminUsers();
      setUsers(res.items ?? []);
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load administrative users.'));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadUsers();
  }, [loadUsers]);

  const handleRequestAssign = (e: FormEvent) => {
    e.preventDefault();
    if (!canManageAdmins) return;
    setFormError(null);

    const trimmedEmail = emailInput.trim().toLowerCase();
    if (!trimmedEmail || !trimmedEmail.includes('@')) {
      setFormError('Enter a valid email address.');
      return;
    }
    if (passwordInput && passwordInput.length < 8) {
      setFormError('Password must be at least 8 characters.');
      return;
    }
    setAssignConfirmOpen(true);
  };

  const handleConfirmAssign = async (reason: string) => {
    if (!canManageAdmins || actionLoading) return;
    setActionLoading(true);
    setBanner(null);
    try {
      const res = await adminApi.assignAdminRole({
        email: emailInput.trim().toLowerCase(),
        ...(passwordInput ? { password: passwordInput } : {}),
        ...(displayNameInput.trim() ? { displayName: displayNameInput.trim() } : {}),
        adminRole: roleInput,
        reason,
      });
      setAssignConfirmOpen(false);
      setBanner({
        tone: 'success',
        message: res.created
          ? `Created admin account and assigned ${ROLE_LABELS[roleInput]} role to ${emailInput.trim()} (UID: ${res.uid}).`
          : `Assigned ${ROLE_LABELS[roleInput]} role to ${emailInput.trim()} (UID: ${res.uid}).`,
      });
      setEmailInput('');
      setDisplayNameInput('');
      setPasswordInput('');
      setShowPassword(false);
      await loadUsers();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to assign admin role.'),
      });
      setAssignConfirmOpen(false);
    } finally {
      setActionLoading(false);
    }
  };

  const handleConfirmRevoke = async (reason: string) => {
    if (!revokeTarget || !canManageAdmins || actionLoading) return;
    setActionLoading(true);
    setBanner(null);
    try {
      await adminApi.revokeAdminRole({
        uid: revokeTarget.uid,
        reason,
      });
      setBanner({
        tone: 'success',
        message: `Revoked admin role for ${revokeTarget.email || revokeTarget.uid}.`,
      });
      setRevokeTarget(null);
      await loadUsers();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to revoke admin role.'),
      });
      setRevokeTarget(null);
    } finally {
      setActionLoading(false);
    }
  };

  const columns: ColumnDef<AdminUserRecord>[] = useMemo(
    () => [
      {
        key: 'displayName',
        header: 'Name',
        sortValue: (u) => u.displayName || u.email,
        render: (u) => <strong>{u.displayName || '—'}</strong>,
      },
      {
        key: 'email',
        header: 'Email',
        sortValue: (u) => u.email,
        render: (u) => <span>{u.email}</span>,
      },
      {
        key: 'uid',
        header: 'UID',
        render: (u) => <span className="mono">{u.uid}</span>,
      },
      {
        key: 'adminRole',
        header: 'Role',
        sortValue: (u) => u.adminRole,
        render: (u) => <StatusBadge label={ROLE_LABELS[u.adminRole] ?? u.adminRole} tone="primary" />,
      },
      {
        key: 'disabled',
        header: 'Status',
        sortValue: (u) => (u.disabled ? 'suspended' : 'active'),
        render: (u) => <StatusBadge label={u.disabled ? 'suspended' : 'active'} />,
      },
      {
        key: 'lastSignInTime',
        header: 'Last Sign-In',
        sortValue: (u) => u.lastSignInTime ?? '',
        render: (u) => <span className="tabular-nums">{formatDateTime(u.lastSignInTime)}</span>,
      },
      {
        key: 'actions',
        header: 'Actions',
        render: (u) => {
          if (!canManageAdmins) {
            return <span className="stat-label">Read-only</span>;
          }
          const isSelf = user?.uid === u.uid;
          return (
            <Button
              size="sm"
              variant="danger"
              disabled={isSelf}
              title={isSelf ? 'You cannot revoke your own active super_admin role.' : undefined}
              onClick={() => setRevokeTarget(u)}
            >
              {isSelf ? 'Current Session' : 'Revoke Role'}
            </Button>
          );
        },
      },
    ],
    [canManageAdmins, user?.uid]
  );

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Admin Users &amp; Roles</h1>
          <p className="page-subtitle">
            Manage administrative custom claims and inspect the 6-role × permission matrix enforced by Cloud Functions.
          </p>
        </div>
        <Button variant="secondary" onClick={() => void loadUsers()} disabled={loading}>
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

      {canManageAdmins && (
        <section className="card" aria-label="Add Admin or Assign Role">
          <h2 className="section-title">Add Admin / Assign Role</h2>
          <p className="page-subtitle">
            Create a new administrative account with email and password, or assign/update the role of an existing account.
          </p>
          <form className="form-stack" style={{ marginTop: 'var(--space-4)' }} onSubmit={handleRequestAssign}>
            <div className="form-grid">
              <FormField label="Admin Email" htmlFor="admin-assign-email" error={formError}>
                <input
                  id="admin-assign-email"
                  type="email"
                  className="field-input"
                  placeholder="operator@xperiencefx.com"
                  value={emailInput}
                  onChange={(e) => setEmailInput(e.target.value)}
                  required
                />
              </FormField>

              <FormField label="Full Name (optional)" htmlFor="admin-assign-name">
                <input
                  id="admin-assign-name"
                  type="text"
                  className="field-input"
                  placeholder="e.g. Jane Doe"
                  value={displayNameInput}
                  onChange={(e) => setDisplayNameInput(e.target.value)}
                  maxLength={100}
                />
              </FormField>

              <FormField label="Password" htmlFor="admin-assign-password">
                <div className="toolbar-group">
                  <input
                    id="admin-assign-password"
                    type={showPassword ? 'text' : 'password'}
                    className="field-input"
                    placeholder="Min 8 characters"
                    value={passwordInput}
                    onChange={(e) => setPasswordInput(e.target.value)}
                    autoComplete="new-password"
                    minLength={8}
                    maxLength={128}
                  />
                  <Button
                    type="button"
                    size="sm"
                    variant="secondary"
                    onClick={() => setShowPassword((prev) => !prev)}
                  >
                    {showPassword ? 'Hide' : 'Show'}
                  </Button>
                </div>
                <span className="field-hint">
                  Required for new admins (min 8 characters). Leave blank to keep an existing user&apos;s password.
                </span>
              </FormField>

              <FormField label="Role" htmlFor="admin-assign-role">
                <select
                  id="admin-assign-role"
                  className="field-select"
                  value={roleInput}
                  onChange={(e) => setRoleInput(e.target.value as AdminRole)}
                >
                  {ALL_ROLES.map((role) => (
                    <option key={role} value={role}>
                      {ROLE_LABELS[role]}
                    </option>
                  ))}
                </select>
              </FormField>
            </div>

            <div className="toolbar">
              <span className="stat-label">Requires Super Admin confirmation and an audit reason.</span>
              <Button type="submit" variant="primary" loading={actionLoading}>
                Save Admin User
              </Button>
            </div>
          </form>
        </section>
      )}

      <section className="card">
        <h2 className="section-title" style={{ marginBottom: 'var(--space-3)' }}>
          Active Admin Accounts
        </h2>
        {loading ? (
          <StateView kind="loading" title="Loading admin users" />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void loadUsers()} />
        ) : users.length === 0 ? (
          <StateView
            kind="empty"
            title="No admin users found"
            message="No Firebase Auth accounts currently carry an adminRole claim."
          />
        ) : (
          <DataTable
            caption="Administrative accounts"
            rows={users}
            columns={columns}
            rowKey={(u) => u.uid}
          />
        )}
      </section>

      <section className="card">
        <h2 className="section-title">Role &amp; Permission Matrix</h2>
        <p className="page-subtitle" style={{ marginBottom: 'var(--space-4)' }}>
          Mirrored between the client permission guard and server-side Cloud Function RBAC enforcement.
        </p>
        <div tabIndex={0} role="region" aria-label="Role permission matrix" className="table-wrapper">
          <table className="data-table">
            <thead>
              <tr>
                <th scope="col">Permission</th>
                {ALL_ROLES.map((role) => (
                  <th key={role} scope="col">
                    {ROLE_LABELS[role]}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {ALL_PERMISSIONS.map((perm) => (
                <tr key={perm.key}>
                  <td data-label="Permission">
                    <div>
                      <strong>{perm.label}</strong>
                      <div className="mono">{perm.key}</div>
                    </div>
                  </td>
                  {ALL_ROLES.map((role) => {
                    const granted = ROLE_PERMISSIONS[role].includes(perm.key);
                    return (
                      <td key={role} data-label={ROLE_LABELS[role]}>
                        {granted ? (
                          <StatusBadge label="granted" tone="success" />
                        ) : (
                          <span className="stat-label">—</span>
                        )}
                      </td>
                    );
                  })}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <ConfirmDialog
        open={assignConfirmOpen}
        title="Assign Administrative Role"
        description={`Grant "${ROLE_LABELS[roleInput]}" (${roleInput}) permissions to ${emailInput.trim().toLowerCase()}?`}
        confirmLabel="Assign Role"
        requireReason
        loading={actionLoading}
        onConfirm={(reason) => void handleConfirmAssign(reason)}
        onClose={() => setAssignConfirmOpen(false)}
      />

      <ConfirmDialog
        open={Boolean(revokeTarget)}
        title="Revoke Administrative Role"
        description={
          revokeTarget
            ? `Revoke "${ROLE_LABELS[revokeTarget.adminRole] ?? revokeTarget.adminRole}" access from ${revokeTarget.email} (${revokeTarget.uid})?`
            : ''
        }
        confirmLabel="Revoke Access"
        confirmVariant="danger"
        requireReason
        loading={actionLoading}
        onConfirm={(reason) => void handleConfirmRevoke(reason)}
        onClose={() => setRevokeTarget(null)}
      />
    </div>
  );
}
