import { Button } from './Button';

export type StateKind = 'loading' | 'empty' | 'error' | 'unavailable' | 'denied';

export function StateView({
  kind,
  title,
  message,
  onRetry,
  actionLabel = 'Retry',
}: {
  kind: StateKind;
  title?: string;
  message?: string;
  onRetry?: () => void;
  actionLabel?: string;
}) {
  const defaults: Record<StateKind, { t: string; m: string }> = {
    loading: { t: 'Loading data', m: 'Retrieving live records from backend...' },
    empty: { t: 'No records found', m: 'There are no matching records yet.' },
    error: { t: 'Unable to load data', m: 'A server or network error occurred. Please try again.' },
    unavailable: { t: 'Not configured yet', m: 'This configuration is not available yet.' },
    denied: { t: 'Access restricted', m: 'Your role does not have permission for this view.' },
  };

  return (
    <div className="state-view" role={kind === 'error' ? 'alert' : 'status'}>
      <div className="state-title">{title ?? defaults[kind].t}</div>
      <p className="state-message">{message ?? defaults[kind].m}</p>
      {onRetry && kind !== 'loading' && (
        <Button variant="secondary" onClick={onRetry}>
          {actionLabel}
        </Button>
      )}
    </div>
  );
}
