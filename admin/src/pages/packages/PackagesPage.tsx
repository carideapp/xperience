import { useCallback, useEffect, useState } from 'react';
import {
  Banner,
  Button,
  ConfirmDialog,
  CurrencyAmount,
  FormField,
  PermissionGuard,
  StateView,
  StatusBadge,
  formatDateTime,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type { PackageAdminConfig } from '../../types/admin';

interface PackageDraft {
  id: string;
  name: string;
  description: string;
  subscriptionPriceNgn: string;
  subscriptionPriceUsd: string;
  validityMonths: string;
  indicativeMonthlyReturnMin: string;
  indicativeMonthlyReturnMax: string;
  riskClassification: string;
  tradingApproach: string;
  availableDurationsText: string;
  isAvailable: boolean;
  minInvestmentNgn: string;
  maxInvestmentNgn: string;
  minInvestmentUsd: string;
  maxInvestmentUsd: string;
  benefitsText: string;
}

function toDraft(pkg: PackageAdminConfig): PackageDraft {
  return {
    id: pkg.id,
    name: pkg.name ?? '',
    description: pkg.description ?? '',
    subscriptionPriceNgn: pkg.subscriptionPriceNgn !== null && pkg.subscriptionPriceNgn !== undefined ? String(pkg.subscriptionPriceNgn) : '',
    subscriptionPriceUsd: pkg.subscriptionPriceUsd !== null && pkg.subscriptionPriceUsd !== undefined ? String(pkg.subscriptionPriceUsd) : '',
    validityMonths: pkg.validityMonths !== null && pkg.validityMonths !== undefined ? String(pkg.validityMonths) : '',
    indicativeMonthlyReturnMin:
      pkg.indicativeMonthlyReturnMin !== null && pkg.indicativeMonthlyReturnMin !== undefined
        ? String(pkg.indicativeMonthlyReturnMin)
        : '',
    indicativeMonthlyReturnMax:
      pkg.indicativeMonthlyReturnMax !== null && pkg.indicativeMonthlyReturnMax !== undefined
        ? String(pkg.indicativeMonthlyReturnMax)
        : '',
    riskClassification: pkg.riskClassification ?? '',
    tradingApproach: pkg.tradingApproach ?? '',
    availableDurationsText: (pkg.availableDurationsMonths ?? []).join(', '),
    isAvailable: Boolean(pkg.isAvailable),
    minInvestmentNgn: pkg.minInvestmentNgn !== null && pkg.minInvestmentNgn !== undefined ? String(pkg.minInvestmentNgn) : '',
    maxInvestmentNgn: pkg.maxInvestmentNgn !== null && pkg.maxInvestmentNgn !== undefined ? String(pkg.maxInvestmentNgn) : '',
    minInvestmentUsd: pkg.minInvestmentUsd !== null && pkg.minInvestmentUsd !== undefined ? String(pkg.minInvestmentUsd) : '',
    maxInvestmentUsd: pkg.maxInvestmentUsd !== null && pkg.maxInvestmentUsd !== undefined ? String(pkg.maxInvestmentUsd) : '',
    benefitsText: (pkg.benefits ?? []).join('\n'),
  };
}

const STANDARD_PACKAGES: ReadonlyArray<{ id: string; name: string }> = [
  { id: 'xfx_smart', name: 'XFX SMART' },
  { id: 'xfx_smartpro', name: 'XFX SMARTPRO' },
];

function createEmptyPackageConfig(id: string, name: string): PackageAdminConfig {
  return {
    id,
    name,
    description: '',
    subscriptionPriceNgn: null,
    subscriptionPriceUsd: null,
    validityMonths: null,
    indicativeMonthlyReturnMin: null,
    indicativeMonthlyReturnMax: null,
    riskClassification: '',
    tradingApproach: '',
    availableDurationsMonths: [],
    isAvailable: false,
    minInvestmentNgn: null,
    maxInvestmentNgn: null,
    minInvestmentUsd: null,
    maxInvestmentUsd: null,
    benefits: [],
    updatedAt: null,
    updatedBy: null,
  };
}

function parseOptionalNumber(raw: string, label: string, integerOnly = false): { value: number | null; error?: string } {
  const trimmed = raw.trim();
  if (!trimmed) return { value: null };
  const num = Number(trimmed);
  if (!Number.isFinite(num) || num < 0) {
    return { value: null, error: `${label} must be a valid non-negative number.` };
  }
  if (integerOnly && (!Number.isInteger(num) || num < 1)) {
    return { value: null, error: `${label} must be a whole number of at least 1.` };
  }
  return { value: num };
}

function parseDurations(raw: string): { value: number[]; error?: string } {
  const trimmed = raw.trim();
  if (!trimmed) return { value: [] };
  const parts = trimmed
    .split(',')
    .map((p) => p.trim())
    .filter(Boolean);
  const parsed: number[] = [];
  for (const part of parts) {
    const n = Number(part);
    if (!Number.isInteger(n) || n < 1) {
      return { value: [], error: 'Durations must be comma-separated whole months (e.g. 1, 3, 6).' };
    }
    if (!parsed.includes(n)) parsed.push(n);
  }
  parsed.sort((a, b) => a - b);
  return { value: parsed };
}

function validateAndBuildPayload(draft: PackageDraft): {
  payload?: Omit<PackageAdminConfig, 'updatedAt' | 'updatedBy'>;
  errors: Record<string, string>;
} {
  const errors: Record<string, string> = {};

  if (!draft.name.trim()) errors.name = 'Package name is required.';
  if (!draft.description.trim()) errors.description = 'Package description is required.';

  const ngnPrice = parseOptionalNumber(draft.subscriptionPriceNgn, 'NGN subscription price');
  if (ngnPrice.error) errors.subscriptionPriceNgn = ngnPrice.error;

  const usdPrice = parseOptionalNumber(draft.subscriptionPriceUsd, 'USD subscription price');
  if (usdPrice.error) errors.subscriptionPriceUsd = usdPrice.error;

  const validity = parseOptionalNumber(draft.validityMonths, 'Validity (months)', true);
  if (validity.error) {
    errors.validityMonths = validity.error;
  } else if (validity.value === null) {
    errors.validityMonths = 'Validity (months) is required (whole number 1–120).';
  }

  const retMin = parseOptionalNumber(draft.indicativeMonthlyReturnMin, 'Minimum indicative return');
  if (retMin.error) errors.indicativeMonthlyReturnMin = retMin.error;

  const retMax = parseOptionalNumber(draft.indicativeMonthlyReturnMax, 'Maximum indicative return');
  if (retMax.error) errors.indicativeMonthlyReturnMax = retMax.error;

  if (retMin.value !== null && retMax.value !== null && retMin.value > retMax.value) {
    errors.indicativeMonthlyReturnMax = 'Maximum return must be greater than or equal to minimum return.';
  }

  const durations = parseDurations(draft.availableDurationsText);
  if (durations.error) {
    errors.availableDurationsText = durations.error;
  } else if (validity.value !== null && durations.value.some((d) => d > validity.value!)) {
    errors.availableDurationsText = 'Investment durations cannot exceed the package validity period.';
  }

  const minNgn = parseOptionalNumber(draft.minInvestmentNgn, 'Minimum NGN investment');
  if (minNgn.error) errors.minInvestmentNgn = minNgn.error;

  const maxNgn = parseOptionalNumber(draft.maxInvestmentNgn, 'Maximum NGN investment');
  if (maxNgn.error) errors.maxInvestmentNgn = maxNgn.error;

  if (minNgn.value !== null && maxNgn.value !== null && minNgn.value > maxNgn.value) {
    errors.maxInvestmentNgn = 'Maximum NGN investment must be >= minimum NGN investment.';
  }

  const minUsd = parseOptionalNumber(draft.minInvestmentUsd, 'Minimum USD investment');
  if (minUsd.error) errors.minInvestmentUsd = minUsd.error;

  const maxUsd = parseOptionalNumber(draft.maxInvestmentUsd, 'Maximum USD investment');
  if (maxUsd.error) errors.maxInvestmentUsd = maxUsd.error;

  if (minUsd.value !== null && maxUsd.value !== null && minUsd.value > maxUsd.value) {
    errors.maxInvestmentUsd = 'Maximum USD investment must be >= minimum USD investment.';
  }

  if (Object.keys(errors).length > 0) {
    return { errors };
  }

  const benefits = draft.benefitsText
    .split('\n')
    .map((b) => b.trim())
    .filter(Boolean);

  return {
    errors: {},
    payload: {
      id: draft.id,
      name: draft.name.trim(),
      description: draft.description.trim(),
      subscriptionPriceNgn: ngnPrice.value,
      subscriptionPriceUsd: usdPrice.value,
      validityMonths: validity.value,
      indicativeMonthlyReturnMin: retMin.value,
      indicativeMonthlyReturnMax: retMax.value,
      riskClassification: draft.riskClassification.trim(),
      tradingApproach: draft.tradingApproach.trim(),
      availableDurationsMonths: durations.value,
      isAvailable: draft.isAvailable,
      minInvestmentNgn: minNgn.value,
      maxInvestmentNgn: maxNgn.value,
      minInvestmentUsd: minUsd.value,
      maxInvestmentUsd: maxUsd.value,
      benefits,
    },
  };
}

export function PackagesPage() {
  const [packages, setPackages] = useState<PackageAdminConfig[]>([]);
  const [drafts, setDrafts] = useState<Record<string, PackageDraft>>({});
  const [fieldErrors, setFieldErrors] = useState<Record<string, Record<string, string>>>({});
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [feedback, setFeedback] = useState<{ tone: 'success' | 'error'; message: string } | null>(null);
  const [pendingSave, setPendingSave] = useState<{
    pkgId: string;
    payload: Omit<PackageAdminConfig, 'updatedAt' | 'updatedBy'>;
  } | null>(null);
  const [saving, setSaving] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.listPackages();
      const items = res.items ?? [];
      setPackages(items);
      const nextDrafts: Record<string, PackageDraft> = {};
      for (const pkg of items) {
        nextDrafts[pkg.id] = toDraft(pkg);
      }
      setDrafts(nextDrafts);
      setFieldErrors({});
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load package configurations.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  const updateDraft = (pkgId: string, patch: Partial<PackageDraft>) => {
    setDrafts((prev) => ({
      ...prev,
      [pkgId]: { ...prev[pkgId], ...patch },
    }));
  };

  const handleRequestSave = (pkgId: string) => {
    setFeedback(null);
    const draft = drafts[pkgId];
    if (!draft) return;
    const { payload, errors } = validateAndBuildPayload(draft);
    setFieldErrors((prev) => ({ ...prev, [pkgId]: errors }));
    if (!payload) return;
    setPendingSave({ pkgId, payload });
  };

  const handleConfirmSave = async () => {
    if (!pendingSave) return;
    setSaving(true);
    setFeedback(null);
    try {
      await adminApi.savePackageConfig(pendingSave.payload);
      const savedName = pendingSave.payload.name;
      setPendingSave(null);
      setFeedback({
        tone: 'success',
        message: `${savedName} configuration updated. Historical subscriptions preserve their original terms.`,
      });
      await load();
    } catch (err) {
      setPendingSave(null);
      setFeedback({
        tone: 'error',
        message: err instanceof Error ? err.message : 'Failed to save package configuration.',
      });
    } finally {
      setSaving(false);
    }
  };

  const handleReset = (pkg: PackageAdminConfig) => {
    setDrafts((prev) => ({ ...prev, [pkg.id]: toDraft(pkg) }));
    setFieldErrors((prev) => ({ ...prev, [pkg.id]: {} }));
    setFeedback(null);
  };

  const handleInitPackage = (id: string, name: string) => {
    if (packages.some((p) => p.id === id)) return;
    const emptyPkg = createEmptyPackageConfig(id, name);
    setPackages((prev) => [...prev, emptyPkg]);
    setDrafts((prev) => ({ ...prev, [id]: toDraft(emptyPkg) }));
    setFieldErrors((prev) => ({ ...prev, [id]: {} }));
    setFeedback(null);
  };

  const missingStandardPackages = STANDARD_PACKAGES.filter(
    (sp) => !packages.some((p) => p.id === sp.id)
  );

  return (
    <PermissionGuard permission="manage_packages">
      <div className="form-stack">
        <div className="page-header">
          <div>
            <h1 className="page-title">Investment Packages</h1>
            <p className="page-subtitle">
              Configure XFX SMART and XFX SMARTPRO pricing, validity, indicative returns, and eligibility rules.
            </p>
          </div>
          <div className="toolbar-group">
            {missingStandardPackages.map((sp) => (
              <Button
                key={sp.id}
                variant="primary"
                onClick={() => handleInitPackage(sp.id, sp.name)}
                disabled={loading}
              >
                + Configure {sp.name}
              </Button>
            ))}
            <Button variant="secondary" onClick={() => void load()} disabled={loading}>
              Refresh
            </Button>
          </div>
        </div>

        {feedback && <Banner tone={feedback.tone} message={feedback.message} />}

        {loading ? (
          <StateView kind="loading" title="Loading packages" message="Retrieving package configurations from Firestore..." />
        ) : error ? (
          <StateView kind="error" message={error} onRetry={() => void load()} />
        ) : packages.length === 0 ? (
          <div className="card form-stack">
            <Banner
              tone="warning"
              title="No packages configured yet"
              message="No XFX SMART or XFX SMARTPRO package documents exist in Firestore yet. Click a button below to create and configure each package with your live pricing and terms."
            />
            <div className="toolbar-group">
              {STANDARD_PACKAGES.map((sp) => (
                <Button
                  key={sp.id}
                  variant="primary"
                  onClick={() => handleInitPackage(sp.id, sp.name)}
                >
                  + Configure {sp.name}
                </Button>
              ))}
            </div>
          </div>
        ) : (
          <div className="form-stack">
            {packages.map((pkg) => {
              const draft = drafts[pkg.id] ?? toDraft(pkg);
              const errs = fieldErrors[pkg.id] ?? {};

              return (
                <section key={pkg.id} className="card form-stack" aria-labelledby={`pkg-${pkg.id}`}>
                  <div className="page-header">
                    <div>
                      <div className="toolbar-group">
                        <h2 id={`pkg-${pkg.id}`} className="section-title">
                          {pkg.name || pkg.id}
                        </h2>
                        <span className="mono">{pkg.id}</span>
                        <StatusBadge
                          label={pkg.isAvailable ? 'active' : 'suspended'}
                          tone={pkg.isAvailable ? 'success' : 'neutral'}
                        />
                      </div>
                      <p className="page-subtitle">
                        Current prices:{' '}
                        <CurrencyAmount amount={pkg.subscriptionPriceNgn} currency="NGN" />
                        {' · '}
                        <CurrencyAmount amount={pkg.subscriptionPriceUsd} currency="USD" />
                        {pkg.updatedAt && ` · Updated ${formatDateTime(pkg.updatedAt)}`}
                      </p>
                    </div>
                  </div>

                  <div className="form-grid">
                    <FormField label="Package Name" htmlFor={`${pkg.id}-name`} error={errs.name}>
                      <input
                        id={`${pkg.id}-name`}
                        className="field-input"
                        value={draft.name}
                        onChange={(e) => updateDraft(pkg.id, { name: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Availability" htmlFor={`${pkg.id}-avail`}>
                      <select
                        id={`${pkg.id}-avail`}
                        className="field-select"
                        value={draft.isAvailable ? 'available' : 'unavailable'}
                        onChange={(e) => updateDraft(pkg.id, { isAvailable: e.target.value === 'available' })}
                      >
                        <option value="available">Available for new subscriptions</option>
                        <option value="unavailable">Unavailable (paused)</option>
                      </select>
                    </FormField>

                    <FormField
                      label="Subscription Price (NGN)"
                      htmlFor={`${pkg.id}-price-ngn`}
                      error={errs.subscriptionPriceNgn}
                    >
                      <input
                        id={`${pkg.id}-price-ngn`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.subscriptionPriceNgn}
                        onChange={(e) => updateDraft(pkg.id, { subscriptionPriceNgn: e.target.value })}
                      />
                    </FormField>

                    <FormField
                      label="Subscription Price (USD)"
                      htmlFor={`${pkg.id}-price-usd`}
                      error={errs.subscriptionPriceUsd}
                    >
                      <input
                        id={`${pkg.id}-price-usd`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.subscriptionPriceUsd}
                        onChange={(e) => updateDraft(pkg.id, { subscriptionPriceUsd: e.target.value })}
                      />
                    </FormField>

                    <FormField
                      label="Validity Period (Months)"
                      htmlFor={`${pkg.id}-validity`}
                      error={errs.validityMonths}
                    >
                      <input
                        id={`${pkg.id}-validity`}
                        type="number"
                        min="1"
                        step="1"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.validityMonths}
                        onChange={(e) => updateDraft(pkg.id, { validityMonths: e.target.value })}
                      />
                    </FormField>

                    <FormField
                      label="Available Investment Durations (Months, comma-separated)"
                      htmlFor={`${pkg.id}-durations`}
                      error={errs.availableDurationsText}
                    >
                      <input
                        id={`${pkg.id}-durations`}
                        className="field-input"
                        placeholder="e.g. 1, 3, 6"
                        value={draft.availableDurationsText}
                        onChange={(e) => updateDraft(pkg.id, { availableDurationsText: e.target.value })}
                      />
                    </FormField>

                    <FormField
                      label="Indicative Monthly Return Min (%)"
                      htmlFor={`${pkg.id}-ret-min`}
                      error={errs.indicativeMonthlyReturnMin}
                    >
                      <input
                        id={`${pkg.id}-ret-min`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.indicativeMonthlyReturnMin}
                        onChange={(e) => updateDraft(pkg.id, { indicativeMonthlyReturnMin: e.target.value })}
                      />
                    </FormField>

                    <FormField
                      label="Indicative Monthly Return Max (%)"
                      htmlFor={`${pkg.id}-ret-max`}
                      error={errs.indicativeMonthlyReturnMax}
                    >
                      <input
                        id={`${pkg.id}-ret-max`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.indicativeMonthlyReturnMax}
                        onChange={(e) => updateDraft(pkg.id, { indicativeMonthlyReturnMax: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Risk Classification" htmlFor={`${pkg.id}-risk`}>
                      <input
                        id={`${pkg.id}-risk`}
                        className="field-input"
                        placeholder="e.g. Moderate"
                        value={draft.riskClassification}
                        onChange={(e) => updateDraft(pkg.id, { riskClassification: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Trading Approach" htmlFor={`${pkg.id}-approach`}>
                      <input
                        id={`${pkg.id}-approach`}
                        className="field-input"
                        placeholder="e.g. Automated FX"
                        value={draft.tradingApproach}
                        onChange={(e) => updateDraft(pkg.id, { tradingApproach: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Min Investment (NGN)" htmlFor={`${pkg.id}-min-ngn`} error={errs.minInvestmentNgn}>
                      <input
                        id={`${pkg.id}-min-ngn`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.minInvestmentNgn}
                        onChange={(e) => updateDraft(pkg.id, { minInvestmentNgn: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Max Investment (NGN)" htmlFor={`${pkg.id}-max-ngn`} error={errs.maxInvestmentNgn}>
                      <input
                        id={`${pkg.id}-max-ngn`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.maxInvestmentNgn}
                        onChange={(e) => updateDraft(pkg.id, { maxInvestmentNgn: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Min Investment (USD)" htmlFor={`${pkg.id}-min-usd`} error={errs.minInvestmentUsd}>
                      <input
                        id={`${pkg.id}-min-usd`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.minInvestmentUsd}
                        onChange={(e) => updateDraft(pkg.id, { minInvestmentUsd: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Max Investment (USD)" htmlFor={`${pkg.id}-max-usd`} error={errs.maxInvestmentUsd}>
                      <input
                        id={`${pkg.id}-max-usd`}
                        type="number"
                        min="0"
                        step="0.01"
                        className="field-input"
                        placeholder="Not configured"
                        value={draft.maxInvestmentUsd}
                        onChange={(e) => updateDraft(pkg.id, { maxInvestmentUsd: e.target.value })}
                      />
                    </FormField>
                  </div>

                  <div className="two-col-grid">
                    <FormField label="Description" htmlFor={`${pkg.id}-desc`} error={errs.description}>
                      <textarea
                        id={`${pkg.id}-desc`}
                        rows={3}
                        className="field-textarea"
                        value={draft.description}
                        onChange={(e) => updateDraft(pkg.id, { description: e.target.value })}
                      />
                    </FormField>

                    <FormField label="Benefits (one per line)" htmlFor={`${pkg.id}-benefits`}>
                      <textarea
                        id={`${pkg.id}-benefits`}
                        rows={3}
                        className="field-textarea"
                        value={draft.benefitsText}
                        onChange={(e) => updateDraft(pkg.id, { benefitsText: e.target.value })}
                      />
                    </FormField>
                  </div>

                  <div className="toolbar">
                    <span className="stat-label">
                      Changes apply only to new subscriptions; existing subscribers keep their original terms.
                    </span>
                    <div className="toolbar-group">
                      <Button variant="secondary" onClick={() => handleReset(pkg)} disabled={saving}>
                        Reset
                      </Button>
                      <Button variant="primary" onClick={() => handleRequestSave(pkg.id)} disabled={saving}>
                        Save Configuration
                      </Button>
                    </div>
                  </div>
                </section>
              );
            })}
          </div>
        )}

        <ConfirmDialog
          open={Boolean(pendingSave)}
          title="Save Package Configuration"
          description={
            pendingSave
              ? `Update ${pendingSave.payload.name} (${pendingSave.payload.id}) configuration? This action is recorded in the audit log and applies to future subscriptions.`
              : ''
          }
          confirmLabel="Save Configuration"
          loading={saving}
          onConfirm={() => void handleConfirmSave()}
          onClose={() => setPendingSave(null)}
        />
      </div>
    </PermissionGuard>
  );
}
