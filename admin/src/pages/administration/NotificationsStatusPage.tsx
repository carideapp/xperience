import { useCallback, useEffect, useState } from 'react';
import { Banner, Button, StateView, StatusBadge } from '../../components';
import { adminApi } from '../../services/adminApi';
import type { ProviderStatusOverview } from '../../types/admin';

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

export function NotificationsStatusPage() {
  const [status, setStatus] = useState<ProviderStatusOverview | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadStatus = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminApi.getProviderStatusOverview();
      setStatus(res);
    } catch (err) {
      setError(getErrorMessage(err, 'Unable to load provider status overview.'));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadStatus();
  }, [loadStatus]);

  if (loading) {
    return <StateView kind="loading" title="Checking provider status" />;
  }

  if (error) {
    return <StateView kind="error" message={error} onRetry={() => void loadStatus()} />;
  }

  if (!status) {
    return <StateView kind="unavailable" title="Provider status unavailable" />;
  }

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Providers &amp; Alerts Status</h1>
          <p className="page-subtitle">
            Non-secret operational readiness for live payment processing, transactional email, and SMS OTP delivery.
          </p>
        </div>
        <Button variant="secondary" onClick={() => void loadStatus()}>
          Refresh
        </Button>
      </div>

      <Banner
        tone="info"
        title="Secret Isolation"
        message="API keys and webhook secrets are stored exclusively in Google Cloud Secret Manager. This console only displays non-secret readiness flags."
      />

      <div className="stats-grid">
        <section className="card form-stack">
          <div className="toolbar">
            <h2 className="section-title">Flutterwave (Live Payments)</h2>
            <StatusBadge label={status.flutterwaveConfigured ? 'configured' : 'not_configured'} />
          </div>
          <p className="page-subtitle">
            Live-only payment checkout and server-side verification. Test mode is disabled by policy.
          </p>
          <div className="toolbar">
            <span className="stat-label">Live Secret Key</span>
            <StatusBadge label={status.flutterwaveConfigured ? 'configured' : 'not_configured'} />
          </div>
          <div className="toolbar">
            <span className="stat-label">Webhook Signature Hash</span>
            <StatusBadge label={status.flutterwaveWebhookConfigured ? 'configured' : 'not_configured'} />
          </div>
        </section>

        <section className="card form-stack">
          <div className="toolbar">
            <h2 className="section-title">Resend (Transactional Email)</h2>
            <StatusBadge label={status.resendConfigured ? 'configured' : 'not_configured'} />
          </div>
          <p className="page-subtitle">
            Transactional notifications for deposits, subscriptions, withdrawals, and security alerts.
          </p>
          <div className="toolbar">
            <span className="stat-label">API Key Status</span>
            <StatusBadge label={status.resendConfigured ? 'configured' : 'not_configured'} />
          </div>
          <div className="toolbar">
            <span className="stat-label">Sender Address</span>
            <span className="mono">{status.resendFromEmail ?? 'Not configured yet'}</span>
          </div>
        </section>

        <section className="card form-stack">
          <div className="toolbar">
            <h2 className="section-title">Termii (SMS OTP)</h2>
            <StatusBadge label={status.termiiConfigured ? 'configured' : 'not_configured'} />
          </div>
          <p className="page-subtitle">
            SMS one-time passcode delivery for phone verification and sensitive account actions.
          </p>
          <div className="toolbar">
            <span className="stat-label">API Key Status</span>
            <StatusBadge label={status.termiiConfigured ? 'configured' : 'not_configured'} />
          </div>
          <div className="toolbar">
            <span className="stat-label">Sender ID</span>
            <span className="mono">{status.termiiSenderId ?? 'Not configured yet'}</span>
          </div>
        </section>
      </div>
    </div>
  );
}
