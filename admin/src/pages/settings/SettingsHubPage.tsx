import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  FormField,
  StatCard,
  StateView,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { ReferralOverview } from '../../types/admin';
import {
  AdminUsersPage,
  AuditLogsPage,
  NotificationsStatusPage,
  PlatformSettingsPage,
} from '../administration';
import { CommissionsPage } from '../commissions';
import { PackagesPage } from '../packages';
import {
  formatRateOrUnconfigured,
  validateReferralConfigInput,
} from '../referrals/referralHelpers';

export type SettingsTab =
  | 'general'
  | 'packages'
  | 'referrals'
  | 'commissions'
  | 'admins'
  | 'providers'
  | 'audit';

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

function ReferralConfigSettingsPanel() {
  const { can } = useAuth();
  const canManageReferrals = can('manage_referrals');

  const [overview, setOverview] = useState<ReferralOverview | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [banner, setBanner] = useState<{
    tone: 'success' | 'error' | 'info' | 'warning';
    message: string;
  } | null>(null);

  const [enabledInput, setEnabledInput] = useState(false);
  const [directPctInput, setDirectPctInput] = useState('');
  const [profitSharePctInput, setProfitSharePctInput] = useState('');
  const [baseUrlInput, setBaseUrlInput] = useState('');
  const [settingsError, setSettingsError] = useState<string | null>(null);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [saving, setSaving] = useState(false);
  const [validatedConfig, setValidatedConfig] = useState<{
    directCommissionPercent: number;
    profitSharePercent: number;
    referralBaseUrl: string | null;
  } | null>(null);

  const loadConfig = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await adminApi.getReferralOverview();
      setOverview(data);
      setEnabledInput(data.config.enabled);
      setDirectPctInput(
        data.config.directCommissionPercent !== null &&
          data.config.directCommissionPercent !== undefined
          ? String(data.config.directCommissionPercent)
          : ''
      );
      setProfitSharePctInput(
        data.config.profitSharePercent !== null && data.config.profitSharePercent !== undefined
          ? String(data.config.profitSharePercent)
          : ''
      );
      setBaseUrlInput(data.config.referralBaseUrl ?? '');
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load referral program configuration.'));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadConfig();
  }, [loadConfig]);

  const handleRequestSave = (e: FormEvent) => {
    e.preventDefault();
    if (!canManageReferrals) return;
    setSettingsError(null);

    const validation = validateReferralConfigInput({
      directCommissionPercent: directPctInput,
      profitSharePercent: profitSharePctInput,
      referralBaseUrl: baseUrlInput,
    });

    if (!validation.valid) {
      setSettingsError(validation.error);
      return;
    }

    setValidatedConfig({
      directCommissionPercent: validation.directCommissionPercent,
      profitSharePercent: validation.profitSharePercent,
      referralBaseUrl: validation.referralBaseUrl,
    });
    setConfirmOpen(true);
  };

  const handleConfirmSave = async (reason: string) => {
    if (!canManageReferrals || !validatedConfig || saving) return;
    setSaving(true);
    setBanner(null);
    try {
      await adminApi.updateReferralConfig({
        enabled: enabledInput,
        directCommissionPercent: validatedConfig.directCommissionPercent,
        profitSharePercent: validatedConfig.profitSharePercent,
        referralBaseUrl: validatedConfig.referralBaseUrl,
        reason,
      });
      setConfirmOpen(false);
      setBanner({
        tone: 'success',
        message: 'Referral program configuration updated and logged to audit trail.',
      });
      await loadConfig();
    } catch (err) {
      setConfirmOpen(false);
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to update referral configuration.'),
      });
    } finally {
      setSaving(false);
    }
  };

  if (loading) {
    return <StateView kind="loading" title="Loading referral configuration" />;
  }

  if (error) {
    return <StateView kind="error" message={error} onRetry={() => void loadConfig()} />;
  }

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Referral Program Configuration</h1>
          <p className="page-subtitle">
            Manage referral activation, direct subscription commission rate, profit-share rate, and shareable link base URL.
          </p>
        </div>
        <Button variant="secondary" size="sm" onClick={() => void loadConfig()}>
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

      {!canManageReferrals ? (
        <>
          <Banner
            tone="info"
            message="You have read-only access to referral program settings. Updating commission rates or program status requires manage_referrals permission."
          />
          {overview && (
            <section className="card form-stack">
              <h2 className="section-title">Current Referral Program Configuration</h2>
              <div className="stats-grid">
                <StatCard
                  label="Program Status"
                  value={
                    !overview.config.configured
                      ? 'Not configured yet'
                      : overview.config.enabled
                      ? 'Enabled'
                      : 'Disabled'
                  }
                />
                <StatCard
                  label="Direct Commission (%)"
                  value={formatRateOrUnconfigured(overview.config.directCommissionPercent)}
                />
                <StatCard
                  label="Profit Share (%)"
                  value={formatRateOrUnconfigured(overview.config.profitSharePercent)}
                />
                <StatCard
                  label="Referral Base URL"
                  value={overview.config.referralBaseUrl ?? 'Not configured'}
                />
              </div>
            </section>
          )}
        </>
      ) : (
        <section className="card">
          <h2 className="section-title">Commission &amp; Link Settings</h2>
          <p className="page-subtitle">
            Changes apply to future events only and never rewrite historical commission records.
          </p>

          <form
            className="form-stack"
            style={{ marginTop: 'var(--space-4)' }}
            onSubmit={handleRequestSave}
          >
            <div className="toolbar-group">
              <input
                id="settings-ref-enabled"
                type="checkbox"
                checked={enabledInput}
                onChange={(e) => setEnabledInput(e.target.checked)}
              />
              <label htmlFor="settings-ref-enabled" className="field-label">
                Enable Referral Program (credits direct referral &amp; profit-share commissions)
              </label>
            </div>

            <div className="form-grid">
              <FormField label="Direct Referral Commission (%)" htmlFor="settings-ref-direct-pct">
                <input
                  id="settings-ref-direct-pct"
                  type="number"
                  step="0.01"
                  min="0"
                  max="100"
                  className="field-input tabular-nums"
                  placeholder="Not configured"
                  value={directPctInput}
                  onChange={(e) => setDirectPctInput(e.target.value)}
                  required
                />
              </FormField>

              <FormField label="Profit Share (%)" htmlFor="settings-ref-profit-pct">
                <input
                  id="settings-ref-profit-pct"
                  type="number"
                  step="0.01"
                  min="0"
                  max="100"
                  className="field-input tabular-nums"
                  placeholder="Not configured"
                  value={profitSharePctInput}
                  onChange={(e) => setProfitSharePctInput(e.target.value)}
                  required
                />
              </FormField>
            </div>

            <FormField
              label="Referral Base URL (optional, must use https://)"
              htmlFor="settings-ref-base-url"
              error={settingsError}
            >
              <input
                id="settings-ref-base-url"
                type="url"
                className="field-input"
                placeholder="https://xperiencefx.com"
                value={baseUrlInput}
                onChange={(e) => setBaseUrlInput(e.target.value)}
              />
            </FormField>

            <div className="toolbar">
              <span className="stat-label">Requires audit reason confirmation.</span>
              <Button type="submit" variant="primary" loading={saving}>
                Save Referral Settings
              </Button>
            </div>
          </form>
        </section>
      )}

      <ConfirmDialog
        open={confirmOpen}
        title="Update Referral Program Settings"
        description={`Save referral config: ${enabledInput ? 'Enabled' : 'Disabled'}, Direct Commission ${directPctInput}%, Profit Share ${profitSharePctInput}%${baseUrlInput.trim() ? `, Base URL ${baseUrlInput.trim()}` : ''}? This affects future transactions only.`}
        confirmLabel="Save Configuration"
        requireReason
        reasonLabel="Audit reason (required)"
        loading={saving}
        onConfirm={(reason) => void handleConfirmSave(reason)}
        onClose={() => setConfirmOpen(false)}
      />
    </div>
  );
}

export function SettingsHubPage() {
  const { can } = useAuth();
  const [searchParams, setSearchParams] = useSearchParams();

  const availableTabs = useMemo(() => {
    const tabs: Array<{ id: SettingsTab; label: string }> = [];
    if (can('manage_platform_settings')) tabs.push({ id: 'general', label: 'General & Platform' });
    if (can('manage_packages')) tabs.push({ id: 'packages', label: 'Packages' });
    if (can('view_referrals') || can('manage_referrals')) {
      tabs.push({ id: 'referrals', label: 'Referrals' });
    }
    if (can('view_commissions')) tabs.push({ id: 'commissions', label: 'Commissions' });
    if (can('manage_admins')) tabs.push({ id: 'admins', label: 'Admin Users' });
    if (can('view_provider_status')) tabs.push({ id: 'providers', label: 'Providers & Alerts' });
    if (can('view_audit_logs')) tabs.push({ id: 'audit', label: 'Audit Logs' });
    return tabs;
  }, [can]);

  const requestedTab = searchParams.get('tab') as SettingsTab | null;
  const activeTab: SettingsTab =
    requestedTab && availableTabs.some((t) => t.id === requestedTab)
      ? requestedTab
      : availableTabs[0]?.id ?? 'general';

  const handleTabChange = (tab: SettingsTab) => {
    setSearchParams({ tab }, { replace: true });
  };

  if (availableTabs.length === 0) {
    return (
      <StateView
        kind="unavailable"
        title="Settings Restricted"
        message="You do not have permission to view or manage platform settings."
      />
    );
  }

  return (
    <div className="form-stack">
      <div className="card toolbar" role="tablist" aria-label="Settings Sections">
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

      {activeTab === 'general' && <PlatformSettingsPage />}
      {activeTab === 'packages' && <PackagesPage />}
      {activeTab === 'referrals' && <ReferralConfigSettingsPanel />}
      {activeTab === 'commissions' && <CommissionsPage />}
      {activeTab === 'admins' && <AdminUsersPage />}
      {activeTab === 'providers' && <NotificationsStatusPage />}
      {activeTab === 'audit' && <AuditLogsPage />}
    </div>
  );
}
