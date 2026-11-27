import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  CurrencyAmount,
  DataTable,
  FormField,
  StatCard,
  StateView,
  StatusBadge,
  formatCurrency,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type {
  CommissionPayoutRecord,
  CommissionRecord,
  CommissionSettings,
  CurrencyCode,
} from '../../types/admin';

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

export function CommissionsPage() {
  const { can } = useAuth();
  const canManage = can('manage_commissions');

  const [settings, setSettings] = useState<CommissionSettings | null>(null);
  const [records, setRecords] = useState<CommissionRecord[]>([]);
  const [payouts, setPayouts] = useState<CommissionPayoutRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [banner, setBanner] = useState<{ tone: 'success' | 'error' | 'info'; message: string } | null>(null);

  // Settings form state
  const [smartPctInput, setSmartPctInput] = useState('');
  const [smartproPctInput, setSmartproPctInput] = useState('');
  const [basisInput, setBasisInput] = useState('');
  const [settingsError, setSettingsError] = useState<string | null>(null);
  const [settingsConfirmOpen, setSettingsConfirmOpen] = useState(false);

  // Payout form state
  const [payoutCurrency, setPayoutCurrency] = useState<CurrencyCode>('NGN');
  const [payoutAmountInput, setPayoutAmountInput] = useState('');
  const [payoutReference, setPayoutReference] = useState('');
  const [payoutNotes, setPayoutNotes] = useState('');
  const [payoutError, setPayoutError] = useState<string | null>(null);
  const [payoutConfirmOpen, setPayoutConfirmOpen] = useState(false);

  const [saving, setSaving] = useState(false);

  const loadOverview = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.getCommissionOverview();
      setSettings(res.settings);
      setRecords(res.records ?? []);
      setPayouts(res.payouts ?? []);
      setSmartPctInput(
        res.settings?.smartPercentage !== null && res.settings?.smartPercentage !== undefined
          ? String(res.settings.smartPercentage)
          : ''
      );
      setSmartproPctInput(
        res.settings?.smartproPercentage !== null && res.settings?.smartproPercentage !== undefined
          ? String(res.settings.smartproPercentage)
          : ''
      );
      setBasisInput(res.settings?.basis ?? '');
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load developer commission overview.'));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadOverview();
  }, [loadOverview]);

  const totals = useMemo(() => {
    let accruedNgn = 0;
    let accruedUsd = 0;
    for (const r of records) {
      if (r.currency === 'NGN') accruedNgn += r.commissionAmount;
      if (r.currency === 'USD') accruedUsd += r.commissionAmount;
    }
    let paidNgn = 0;
    let paidUsd = 0;
    for (const p of payouts) {
      if (p.currency === 'NGN') paidNgn += p.amount;
      if (p.currency === 'USD') paidUsd += p.amount;
    }
    return { accruedNgn, accruedUsd, paidNgn, paidUsd };
  }, [records, payouts]);

  const handleRequestSaveSettings = (e: FormEvent) => {
    e.preventDefault();
    if (!canManage) return;
    setSettingsError(null);

    const smart = Number(smartPctInput);
    const smartpro = Number(smartproPctInput);
    if (
      smartPctInput.trim() === '' ||
      smartproPctInput.trim() === '' ||
      Number.isNaN(smart) ||
      Number.isNaN(smartpro) ||
      smart < 0 ||
      smart > 100 ||
      smartpro < 0 ||
      smartpro > 100
    ) {
      setSettingsError('SMART and SMARTPRO commission percentages must be between 0 and 100.');
      return;
    }
    if (!basisInput.trim()) {
      setSettingsError('Commission calculation basis is required.');
      return;
    }
    setSettingsConfirmOpen(true);
  };

  const handleConfirmSaveSettings = async (reason: string) => {
    if (!canManage || saving) return;
    setSaving(true);
    setBanner(null);
    try {
      await adminApi.updateCommissionSettings({
        smartPercentage: Number(smartPctInput),
        smartproPercentage: Number(smartproPctInput),
        basis: basisInput.trim(),
        reason,
      });
      setSettingsConfirmOpen(false);
      setBanner({
        tone: 'success',
        message: 'Commission settings updated. New rates apply to future verified subscriptions only.',
      });
      await loadOverview();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to update commission settings.'),
      });
      setSettingsConfirmOpen(false);
    } finally {
      setSaving(false);
    }
  };

  const handleRequestRecordPayout = (e: FormEvent) => {
    e.preventDefault();
    if (!canManage) return;
    setPayoutError(null);

    const amount = Number(payoutAmountInput);
    if (payoutAmountInput.trim() === '' || Number.isNaN(amount) || amount <= 0) {
      setPayoutError('Payout amount must be greater than 0.');
      return;
    }
    if (payoutReference.trim().length < 3) {
      setPayoutError('Enter a valid payout reference (at least 3 characters).');
      return;
    }
    setPayoutConfirmOpen(true);
  };

  const handleConfirmRecordPayout = async (reason: string) => {
    if (!canManage || saving) return;
    setSaving(true);
    setBanner(null);
    const combinedNotes = [payoutNotes.trim(), `Audit reason: ${reason}`].filter(Boolean).join(' | ');
    try {
      const res = await adminApi.recordCommissionPayout({
        currency: payoutCurrency,
        amount: Number(payoutAmountInput),
        reference: payoutReference.trim(),
        notes: combinedNotes,
      });
      setPayoutConfirmOpen(false);
      setPayoutAmountInput('');
      setPayoutReference('');
      setPayoutNotes('');
      setBanner({
        tone: 'success',
        message: `Commission payout ${res.id} recorded (${formatCurrency(Number(payoutAmountInput), payoutCurrency)}).`,
      });
      await loadOverview();
    } catch (err) {
      setBanner({
        tone: 'error',
        message: getErrorMessage(err, 'Failed to record commission payout.'),
      });
      setPayoutConfirmOpen(false);
    } finally {
      setSaving(false);
    }
  };

  const ledgerColumns: ColumnDef<CommissionRecord>[] = useMemo(
    () => [
      {
        key: 'subscriptionId',
        header: 'Subscription ID',
        render: (r) => <span className="mono">{r.subscriptionId}</span>,
      },
      {
        key: 'packageName',
        header: 'Package',
        sortValue: (r) => r.packageName,
        render: (r) => <strong>{r.packageName}</strong>,
      },
      {
        key: 'subscriptionAmount',
        header: 'Subscription Paid',
        sortValue: (r) => r.subscriptionAmount,
        render: (r) => <CurrencyAmount amount={r.subscriptionAmount} currency={r.currency} />,
      },
      {
        key: 'commissionPercentage',
        header: 'Rate %',
        sortValue: (r) => r.commissionPercentage,
        render: (r) => <span className="tabular-nums">{r.commissionPercentage.toFixed(2)}%</span>,
      },
      {
        key: 'commissionAmount',
        header: 'Commission',
        sortValue: (r) => r.commissionAmount,
        render: (r) => (
          <strong>
            <CurrencyAmount amount={r.commissionAmount} currency={r.currency} />
          </strong>
        ),
      },
      {
        key: 'status',
        header: 'Status',
        sortValue: (r) => r.status,
        render: (r) => <StatusBadge label={r.status} />,
      },
      {
        key: 'createdAt',
        header: 'Recorded',
        sortValue: (r) => r.createdAt ?? '',
        render: (r) => <span className="tabular-nums">{formatDateTime(r.createdAt)}</span>,
      },
    ],
    []
  );

  const payoutColumns: ColumnDef<CommissionPayoutRecord>[] = useMemo(
    () => [
      {
        key: 'reference',
        header: 'Reference',
        render: (p) => <span className="mono">{p.reference}</span>,
      },
      {
        key: 'currency',
        header: 'Currency',
        sortValue: (p) => p.currency,
        render: (p) => <span>{p.currency}</span>,
      },
      {
        key: 'amount',
        header: 'Amount',
        sortValue: (p) => p.amount,
        render: (p) => (
          <strong>
            <CurrencyAmount amount={p.amount} currency={p.currency} />
          </strong>
        ),
      },
      {
        key: 'status',
        header: 'Status',
        sortValue: (p) => p.status,
        render: (p) => <StatusBadge label={p.status} />,
      },
      {
        key: 'notes',
        header: 'Notes',
        render: (p) => <span>{p.notes ?? '—'}</span>,
      },
      {
        key: 'createdAt',
        header: 'Created',
        sortValue: (p) => p.createdAt ?? '',
        render: (p) => <span className="tabular-nums">{formatDateTime(p.createdAt)}</span>,
      },
      {
        key: 'paidAt',
        header: 'Paid At',
        sortValue: (p) => p.paidAt ?? '',
        render: (p) => <span className="tabular-nums">{formatDateTime(p.paidAt)}</span>,
      },
    ],
    []
  );

  if (loading) {
    return <StateView kind="loading" title="Loading commissions" />;
  }

  if (error) {
    return <StateView kind="error" message={error} onRetry={() => void loadOverview()} />;
  }

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Developer Commissions</h1>
          <p className="page-subtitle">
            Commission rates, subscription-only commission ledger, and payout tracking (NGN and USD separated).
          </p>
        </div>
        <Button variant="secondary" onClick={() => void loadOverview()}>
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

      {!canManage && (
        <Banner
          tone="info"
          message="You have read-only access to developer commissions. Rate updates and payout recording require manage_commissions permission."
        />
      )}

      <div className="stats-grid">
        <StatCard
          label="XFX SMART Commission"
          value={
            settings?.smartPercentage !== null && settings?.smartPercentage !== undefined
              ? `${settings.smartPercentage.toFixed(2)}%`
              : 'Not configured yet'
          }
          hint={settings?.basis ? `Basis: ${settings.basis}` : 'Basis not configured'}
        />
        <StatCard
          label="XFX SMARTPRO Commission"
          value={
            settings?.smartproPercentage !== null && settings?.smartproPercentage !== undefined
              ? `${settings.smartproPercentage.toFixed(2)}%`
              : 'Not configured yet'
          }
          hint={settings?.updatedAt ? `Updated ${formatDateTime(settings.updatedAt)}` : 'Not updated yet'}
        />
        <StatCard
          label="Accrued Commissions (NGN)"
          value={<CurrencyAmount amount={totals.accruedNgn} currency="NGN" />}
          hint={`Paid out: ${formatCurrency(totals.paidNgn, 'NGN')}`}
        />
        <StatCard
          label="Accrued Commissions (USD)"
          value={<CurrencyAmount amount={totals.accruedUsd} currency="USD" />}
          hint={`Paid out: ${formatCurrency(totals.paidUsd, 'USD')}`}
        />
      </div>

      {canManage && (
        <div className="two-col-grid">
          <section className="card">
            <h2 className="section-title">Commission Settings</h2>
            <p className="page-subtitle">
              Applies to future verified subscriptions only. Historical commission records preserve their applied rate.
            </p>
            <form className="form-stack" style={{ marginTop: 'var(--space-4)' }} onSubmit={handleRequestSaveSettings}>
              <div className="form-grid">
                <FormField label="SMART Commission (%)" htmlFor="comm-smart">
                  <input
                    id="comm-smart"
                    type="number"
                    step="0.01"
                    min="0"
                    max="100"
                    className="field-input tabular-nums"
                    placeholder="Not configured"
                    value={smartPctInput}
                    onChange={(e) => setSmartPctInput(e.target.value)}
                    required
                  />
                </FormField>
                <FormField label="SMARTPRO Commission (%)" htmlFor="comm-smartpro">
                  <input
                    id="comm-smartpro"
                    type="number"
                    step="0.01"
                    min="0"
                    max="100"
                    className="field-input tabular-nums"
                    placeholder="Not configured"
                    value={smartproPctInput}
                    onChange={(e) => setSmartproPctInput(e.target.value)}
                    required
                  />
                </FormField>
              </div>

              <FormField label="Calculation Basis" htmlFor="comm-basis" error={settingsError}>
                <input
                  id="comm-basis"
                  type="text"
                  className="field-input"
                  placeholder="e.g. gross_subscription_amount"
                  value={basisInput}
                  onChange={(e) => setBasisInput(e.target.value)}
                  required
                />
              </FormField>

              <div className="toolbar">
                <span className="stat-label">
                  {settings?.updatedBy ? `Last updated by ${settings.updatedBy}` : 'No saved configuration yet'}
                </span>
                <Button type="submit" variant="primary" loading={saving}>
                  Save Rates
                </Button>
              </div>
            </form>
          </section>

          <section className="card">
            <h2 className="section-title">Record Commission Payout</h2>
            <p className="page-subtitle">
              Log a verified commission settlement in NGN or USD. Currencies are tracked independently.
            </p>
            <form className="form-stack" style={{ marginTop: 'var(--space-4)' }} onSubmit={handleRequestRecordPayout}>
              <div className="form-grid">
                <FormField label="Currency" htmlFor="payout-currency">
                  <select
                    id="payout-currency"
                    className="field-select"
                    value={payoutCurrency}
                    onChange={(e) => setPayoutCurrency(e.target.value as CurrencyCode)}
                  >
                    <option value="NGN">NGN (₦)</option>
                    <option value="USD">USD ($)</option>
                  </select>
                </FormField>
                <FormField label="Amount" htmlFor="payout-amount">
                  <input
                    id="payout-amount"
                    type="number"
                    step="0.01"
                    min="0.01"
                    className="field-input tabular-nums"
                    placeholder="0.00"
                    value={payoutAmountInput}
                    onChange={(e) => setPayoutAmountInput(e.target.value)}
                    required
                  />
                </FormField>
              </div>

              <FormField label="Payout Reference" htmlFor="payout-ref">
                <input
                  id="payout-ref"
                  type="text"
                  className="field-input mono"
                  placeholder="Bank or settlement reference"
                  value={payoutReference}
                  onChange={(e) => setPayoutReference(e.target.value)}
                  required
                />
              </FormField>

              <FormField label="Notes (optional)" htmlFor="payout-notes" error={payoutError}>
                <input
                  id="payout-notes"
                  type="text"
                  className="field-input"
                  placeholder="Optional settlement notes"
                  value={payoutNotes}
                  onChange={(e) => setPayoutNotes(e.target.value)}
                />
              </FormField>

              <div className="toolbar">
                <span className="stat-label">Requires audit reason confirmation.</span>
                <Button type="submit" variant="primary" loading={saving}>
                  Record Payout
                </Button>
              </div>
            </form>
          </section>
        </div>
      )}

      <section className="card">
        <h2 className="section-title" style={{ marginBottom: 'var(--space-3)' }}>
          Commission Ledger (Subscriptions Only)
        </h2>
        {records.length === 0 ? (
          <StateView
            kind="empty"
            title="No commission records yet"
            message="Commission entries appear automatically when verified subscription payments are processed."
          />
        ) : (
          <DataTable
            caption="Subscription commission ledger"
            rows={records}
            columns={ledgerColumns}
            rowKey={(r) => r.id}
          />
        )}
      </section>

      <section className="card">
        <h2 className="section-title" style={{ marginBottom: 'var(--space-3)' }}>
          Commission Payouts
        </h2>
        {payouts.length === 0 ? (
          <StateView
            kind="empty"
            title="No commission payouts recorded"
            message="Recorded developer commission payouts will appear here."
          />
        ) : (
          <DataTable
            caption="Commission payouts"
            rows={payouts}
            columns={payoutColumns}
            rowKey={(p) => p.id}
          />
        )}
      </section>

      <ConfirmDialog
        open={settingsConfirmOpen}
        title="Update Commission Settings"
        description={`Save SMART (${smartPctInput}%) and SMARTPRO (${smartproPctInput}%) with basis "${basisInput.trim()}"? This affects future verified subscriptions only.`}
        confirmLabel="Update Settings"
        requireReason
        loading={saving}
        onConfirm={(reason) => void handleConfirmSaveSettings(reason)}
        onClose={() => setSettingsConfirmOpen(false)}
      />

      <ConfirmDialog
        open={payoutConfirmOpen}
        title="Record Commission Payout"
        description={`Record a ${payoutCurrency} payout of ${payoutAmountInput} with reference "${payoutReference.trim()}"?`}
        confirmLabel="Record Payout"
        requireReason
        loading={saving}
        onConfirm={(reason) => void handleConfirmRecordPayout(reason)}
        onClose={() => setPayoutConfirmOpen(false)}
      />
    </div>
  );
}
