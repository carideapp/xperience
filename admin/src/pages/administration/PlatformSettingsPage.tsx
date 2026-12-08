import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  FormField,
  StateView,
  StatusBadge,
  formatDateTime,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { PlatformSettingsRecord } from '../../types/admin';

const STANDARD_PAYMENT_METHODS = [
  { id: 'card', label: 'Debit / Credit Card' },
  { id: 'bank_transfer', label: 'Bank Transfer' },
  { id: 'ussd', label: 'USSD' },
  { id: 'mobile_money', label: 'Mobile Money' },
] as const;

function parseNullableInt(raw: string): number | null {
  const trimmed = raw.trim();
  if (trimmed === '') return null;
  const num = Number(trimmed);
  if (!Number.isInteger(num)) return Number.NaN;
  return num;
}

function parseNullableNumber(raw: string): number | null {
  const trimmed = raw.trim();
  if (trimmed === '') return null;
  return Number(trimmed);
}

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

export function PlatformSettingsPage() {
  const { can } = useAuth();
  const canManage = can('manage_platform_settings');

  const [settings, setSettings] = useState<PlatformSettingsRecord | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [banner, setBanner] = useState<{ tone: 'success' | 'error' | 'info' | 'warning'; message: string } | null>(null);

  const [paymentProviderConfigured, setPaymentProviderConfigured] = useState(false);
  const [ngnEnabled, setNgnEnabled] = useState(false);
  const [usdEnabled, setUsdEnabled] = useState(false);
  const [enabledMethods, setEnabledMethods] = useState<string[]>([]);
  const [businessTimezone, setBusinessTimezone] = useState('');
  const [startHour, setStartHour] = useState('');
  const [startMinute, setStartMinute] = useState('');
  const [endHour, setEndHour] = useState('');
  const [endMinute, setEndMinute] = useState('');
  const [minWithdrawalNgn, setMinWithdrawalNgn] = useState('');
  const [minWithdrawalUsd, setMinWithdrawalUsd] = useState('');
  const [maintenanceMode, setMaintenanceMode] = useState(false);
  const [maintenanceMessage, setMaintenanceMessage] = useState('');
  const [supportEmail, setSupportEmail] = useState('');
  const [supportPhone, setSupportPhone] = useState('');

  const [validationError, setValidationError] = useState<string | null>(null);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [saving, setSaving] = useState(false);

  const hydrateForm = (rec: PlatformSettingsRecord | null) => {
    setPaymentProviderConfigured(rec?.paymentProviderConfigured ?? false);
    setNgnEnabled(rec?.ngnEnabled ?? false);
    setUsdEnabled(rec?.usdEnabled ?? false);
    setEnabledMethods(rec?.enabledPaymentMethods ?? []);
    setBusinessTimezone(rec?.businessTimezone ?? '');
    setStartHour(rec?.saturdayWindowStartHour !== null && rec?.saturdayWindowStartHour !== undefined ? String(rec.saturdayWindowStartHour) : '');
    setStartMinute(rec?.saturdayWindowStartMinute !== null && rec?.saturdayWindowStartMinute !== undefined ? String(rec.saturdayWindowStartMinute) : '');
    setEndHour(rec?.saturdayWindowEndHour !== null && rec?.saturdayWindowEndHour !== undefined ? String(rec.saturdayWindowEndHour) : '');
    setEndMinute(rec?.saturdayWindowEndMinute !== null && rec?.saturdayWindowEndMinute !== undefined ? String(rec.saturdayWindowEndMinute) : '');
    setMinWithdrawalNgn(rec?.minWithdrawalNgn !== null && rec?.minWithdrawalNgn !== undefined ? String(rec.minWithdrawalNgn) : '');
    setMinWithdrawalUsd(rec?.minWithdrawalUsd !== null && rec?.minWithdrawalUsd !== undefined ? String(rec.minWithdrawalUsd) : '');
    setMaintenanceMode(rec?.maintenanceMode ?? false);
    setMaintenanceMessage(rec?.maintenanceMessage ?? '');
    setSupportEmail(rec?.supportEmail ?? '');
    setSupportPhone(rec?.supportPhone ?? '');
  };

  const loadSettings = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.getPlatformSettings();
      setSettings(res.settings);
      hydrateForm(res.settings);
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load platform settings.'));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadSettings();
  }, [loadSettings]);

  const toggleMethod = (methodId: string) => {
    setEnabledMethods((prev) =>
      prev.includes(methodId) ? prev.filter((m) => m !== methodId) : [...prev, methodId]
    );
  };

  const buildPayload = () => {
    const sHour = parseNullableInt(startHour);
    const sMin = parseNullableInt(startMinute);
    const eHour = parseNullableInt(endHour);
    const eMin = parseNullableInt(endMinute);
    const minNgn = parseNullableNumber(minWithdrawalNgn);
    const minUsd = parseNullableNumber(minWithdrawalUsd);

    return {
      paymentProviderConfigured,
      ngnEnabled,
      usdEnabled,
      enabledPaymentMethods: enabledMethods,
      businessTimezone: businessTimezone.trim(),
      saturdayWindowStartHour: sHour,
      saturdayWindowStartMinute: sMin,
      saturdayWindowEndHour: eHour,
      saturdayWindowEndMinute: eMin,
      minWithdrawalNgn: minNgn,
      minWithdrawalUsd: minUsd,
      maintenanceMode,
      maintenanceMessage: maintenanceMessage.trim() || null,
      supportEmail: supportEmail.trim().toLowerCase() || null,
      supportPhone: supportPhone.trim() || null,
    };
  };

  const handleRequestSave = (e: FormEvent) => {
    e.preventDefault();
    if (!canManage) return;
    setValidationError(null);

    const payload = buildPayload();

    if (!payload.businessTimezone) {
      setValidationError('Business timezone is required (e.g. Africa/Lagos).');
      return;
    }

    const hourFields = [payload.saturdayWindowStartHour, payload.saturdayWindowEndHour];
    for (const h of hourFields) {
      if (h !== null && (Number.isNaN(h) || h < 0 || h > 23)) {
        setValidationError('Saturday window hours must be whole numbers between 0 and 23 (or blank if unconfigured).');
        return;
      }
    }

    const minuteFields = [payload.saturdayWindowStartMinute, payload.saturdayWindowEndMinute];
    for (const m of minuteFields) {
      if (m !== null && (Number.isNaN(m) || m < 0 || m > 59)) {
        setValidationError('Saturday window minutes must be whole numbers between 0 and 59 (or blank if unconfigured).');
        return;
      }
    }

    const hasPartialWindow =
      [
        payload.saturdayWindowStartHour,
        payload.saturdayWindowStartMinute,
        payload.saturdayWindowEndHour,
        payload.saturdayWindowEndMinute,
      ].some((v) => v !== null) &&
      [
        payload.saturdayWindowStartHour,
        payload.saturdayWindowStartMinute,
        payload.saturdayWindowEndHour,
        payload.saturdayWindowEndMinute,
      ].some((v) => v === null);

    if (hasPartialWindow) {
      setValidationError('Provide all four Saturday withdrawal window fields (start hour/minute and end hour/minute), or leave all blank.');
      return;
    }

    if (
      payload.saturdayWindowStartHour !== null &&
      payload.saturdayWindowStartMinute !== null &&
      payload.saturdayWindowEndHour !== null &&
      payload.saturdayWindowEndMinute !== null
    ) {
      const startTotal = payload.saturdayWindowStartHour * 60 + payload.saturdayWindowStartMinute;
      const endTotal = payload.saturdayWindowEndHour * 60 + payload.saturdayWindowEndMinute;
      if (startTotal >= endTotal) {
        setValidationError('Saturday withdrawal window start time must be earlier than end time.');
        return;
      }
    }

    if (
      (payload.minWithdrawalNgn !== null && (Number.isNaN(payload.minWithdrawalNgn) || payload.minWithdrawalNgn < 0)) ||
      (payload.minWithdrawalUsd !== null && (Number.isNaN(payload.minWithdrawalUsd) || payload.minWithdrawalUsd < 0))
    ) {
      setValidationError('Minimum withdrawal limits must be 0 or greater (or blank if unconfigured).');
      return;
    }

    if (
      payload.supportEmail !== null &&
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(payload.supportEmail)
    ) {
      setValidationError('Support email must be a valid email address (or blank).');
      return;
    }

    if (payload.maintenanceMessage !== null && payload.maintenanceMessage.length > 500) {
      setValidationError('Maintenance message must be 500 characters or fewer.');
      return;
    }

    setConfirmOpen(true);
  };

  const handleConfirmSave = async (reason: string) => {
    if (!canManage || saving) return;
    setSaving(true);
    setBanner(null);
    try {
      const payload = buildPayload();
      await adminApi.savePlatformSettings({
        ...payload,
        reason,
      });
      setConfirmOpen(false);
      setBanner({
        tone: 'success',
        message: 'Platform settings saved to platform_settings/global.',
      });
      await loadSettings();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to save platform settings.'),
      });
      setConfirmOpen(false);
    } finally {
      setSaving(false);
    }
  };

  if (loading) {
    return <StateView kind="loading" title="Loading platform settings" />;
  }

  if (error) {
    return <StateView kind="error" message={error} onRetry={() => void loadSettings()} />;
  }

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Platform Settings</h1>
          <p className="page-subtitle">
            Manage <span className="mono">platform_settings/global</span>: currency availability, payment methods, Saturday profit withdrawal window, and minimum withdrawal thresholds.
          </p>
        </div>
        <Button variant="secondary" onClick={() => void loadSettings()}>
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

      {!settings && (
        <Banner
          tone="warning"
          title="Not configured yet"
          message="platform_settings/global does not exist yet. No default business rules are assumed—configure and save valid values below."
        />
      )}

      <section className="card">
        <div className="toolbar" style={{ marginBottom: 'var(--space-4)' }}>
          <div>
            <h2 className="section-title">Global Configuration</h2>
            <p className="page-subtitle">
              {settings?.updatedAt
                ? `Last updated ${formatDateTime(settings.updatedAt)} by ${settings.updatedBy ?? 'system'}`
                : 'No saved configuration timestamp yet'}
            </p>
          </div>
          <div className="toolbar-group">
            <span className="stat-label">Payment Provider:</span>
            <StatusBadge
              label={settings?.paymentProviderConfigured ? 'configured' : 'not_configured'}
            />
          </div>
        </div>

        <form className="form-stack" onSubmit={handleRequestSave}>
          <div className="two-col-grid">
            <div className="card-elevated form-stack">
              <h3 className="section-title">Currencies &amp; Payment Methods</h3>
              <label className="toolbar-group" style={{ cursor: 'pointer' }}>
                <input
                  type="checkbox"
                  checked={paymentProviderConfigured}
                  onChange={(e) => setPaymentProviderConfigured(e.target.checked)}
                  disabled={!canManage}
                />
                <span>Enable Live Payment Provider (Flutterwave)</span>
              </label>
              <span className="field-hint">
                Turn ON only after confirming Flutterwave shows configured in Providers &amp; Alerts.
              </span>

              <label className="toolbar-group" style={{ cursor: 'pointer' }}>
                <input
                  type="checkbox"
                  checked={ngnEnabled}
                  onChange={(e) => setNgnEnabled(e.target.checked)}
                  disabled={!canManage}
                />
                <span>Enable NGN (₦) operations</span>
              </label>

              <label className="toolbar-group" style={{ cursor: 'pointer' }}>
                <input
                  type="checkbox"
                  checked={usdEnabled}
                  onChange={(e) => setUsdEnabled(e.target.checked)}
                  disabled={!canManage}
                />
                <span>Enable USD ($) operations</span>
              </label>

              <div className="field">
                <span className="field-label">Enabled Payment Methods</span>
                <div className="form-stack" style={{ gap: 'var(--space-2)' }}>
                  {STANDARD_PAYMENT_METHODS.map((method) => (
                    <label key={method.id} className="toolbar-group" style={{ cursor: 'pointer' }}>
                      <input
                        type="checkbox"
                        checked={enabledMethods.includes(method.id)}
                        onChange={() => toggleMethod(method.id)}
                        disabled={!canManage}
                      />
                      <span>{method.label}</span>
                      <span className="mono">({method.id})</span>
                    </label>
                  ))}
                </div>
              </div>
            </div>

            <div className="card-elevated form-stack">
              <h3 className="section-title">Timezone &amp; Minimum Withdrawals</h3>
              <FormField label="Business Timezone (IANA)" htmlFor="settings-tz">
                <input
                  id="settings-tz"
                  type="text"
                  className="field-input"
                  placeholder="e.g. Africa/Lagos"
                  value={businessTimezone}
                  onChange={(e) => setBusinessTimezone(e.target.value)}
                  disabled={!canManage}
                  required
                />
              </FormField>

              <div className="form-grid">
                <FormField label="Min Withdrawal NGN (₦)" htmlFor="settings-min-ngn">
                  <input
                    id="settings-min-ngn"
                    type="number"
                    step="0.01"
                    min="0"
                    className="field-input tabular-nums"
                    placeholder="Not configured"
                    value={minWithdrawalNgn}
                    onChange={(e) => setMinWithdrawalNgn(e.target.value)}
                    disabled={!canManage}
                  />
                </FormField>

                <FormField label="Min Withdrawal USD ($)" htmlFor="settings-min-usd">
                  <input
                    id="settings-min-usd"
                    type="number"
                    step="0.01"
                    min="0"
                    className="field-input tabular-nums"
                    placeholder="Not configured"
                    value={minWithdrawalUsd}
                    onChange={(e) => setMinWithdrawalUsd(e.target.value)}
                    disabled={!canManage}
                  />
                </FormField>
              </div>
            </div>
          </div>

          <div className="card-elevated form-stack">
            <h3 className="section-title">Saturday Profit Withdrawal Window</h3>
            <p className="page-subtitle">
              24-hour clock in the configured business timezone. Leave blank if not configured yet.
            </p>
            <div className="form-grid">
              <FormField label="Start Hour (0–23)" htmlFor="sat-start-hr">
                <input
                  id="sat-start-hr"
                  type="number"
                  min="0"
                  max="23"
                  className="field-input tabular-nums"
                  placeholder="Not configured"
                  value={startHour}
                  onChange={(e) => setStartHour(e.target.value)}
                  disabled={!canManage}
                />
              </FormField>
              <FormField label="Start Minute (0–59)" htmlFor="sat-start-min">
                <input
                  id="sat-start-min"
                  type="number"
                  min="0"
                  max="59"
                  className="field-input tabular-nums"
                  placeholder="Not configured"
                  value={startMinute}
                  onChange={(e) => setStartMinute(e.target.value)}
                  disabled={!canManage}
                />
              </FormField>
              <FormField label="End Hour (0–23)" htmlFor="sat-end-hr">
                <input
                  id="sat-end-hr"
                  type="number"
                  min="0"
                  max="23"
                  className="field-input tabular-nums"
                  placeholder="Not configured"
                  value={endHour}
                  onChange={(e) => setEndHour(e.target.value)}
                  disabled={!canManage}
                />
              </FormField>
              <FormField label="End Minute (0–59)" htmlFor="sat-end-min">
                <input
                  id="sat-end-min"
                  type="number"
                  min="0"
                  max="59"
                  className="field-input tabular-nums"
                  placeholder="Not configured"
                  value={endMinute}
                  onChange={(e) => setEndMinute(e.target.value)}
                  disabled={!canManage}
                />
              </FormField>
            </div>
          </div>

          <div className="card-elevated form-stack">
            <h3 className="section-title">Maintenance Mode &amp; Support Contacts</h3>
            <p className="page-subtitle">
              Enable maintenance mode to display a service notice to investors. Configure official support contact details shown across client apps.
            </p>
            <label className="toolbar-group" style={{ cursor: 'pointer' }}>
              <input
                type="checkbox"
                checked={maintenanceMode}
                onChange={(e) => setMaintenanceMode(e.target.checked)}
                disabled={!canManage}
              />
              <span>Enable Platform Maintenance Mode</span>
            </label>

            <FormField label="Maintenance Banner Message (optional, max 500 chars)" htmlFor="settings-maint-msg">
              <textarea
                id="settings-maint-msg"
                className="field-textarea"
                rows={2}
                maxLength={500}
                placeholder="e.g. Scheduled platform maintenance is underway. Withdrawals and deposits will resume shortly."
                value={maintenanceMessage}
                onChange={(e) => setMaintenanceMessage(e.target.value)}
                disabled={!canManage}
              />
            </FormField>

            <div className="form-grid">
              <FormField label="Support Email (optional)" htmlFor="settings-support-email">
                <input
                  id="settings-support-email"
                  type="email"
                  className="field-input"
                  placeholder="support@xperiencefx.com"
                  value={supportEmail}
                  onChange={(e) => setSupportEmail(e.target.value)}
                  disabled={!canManage}
                />
              </FormField>

              <FormField label="Support Phone (optional)" htmlFor="settings-support-phone">
                <input
                  id="settings-support-phone"
                  type="tel"
                  className="field-input"
                  maxLength={40}
                  placeholder="+234 ..."
                  value={supportPhone}
                  onChange={(e) => setSupportPhone(e.target.value)}
                  disabled={!canManage}
                />
              </FormField>
            </div>
          </div>

          {validationError && <Banner tone="error" message={validationError} />}

          <div className="toolbar">
            <span className="stat-label">Changes are recorded in audit_logs with a mandatory reason.</span>
            {canManage && (
              <Button type="submit" variant="primary" loading={saving}>
                Save Platform Settings
              </Button>
            )}
          </div>
        </form>
      </section>

      <ConfirmDialog
        open={confirmOpen}
        title="Save Platform Settings"
        description="Apply these changes to platform_settings/global? All active apps and withdrawal checks read from this configuration."
        confirmLabel="Save Settings"
        requireReason
        loading={saving}
        onConfirm={(reason) => void handleConfirmSave(reason)}
        onClose={() => setConfirmOpen(false)}
      />
    </div>
  );
}
