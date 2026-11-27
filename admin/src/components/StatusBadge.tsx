export type BadgeTone = 'neutral' | 'primary' | 'success' | 'warning' | 'error';

export function statusTone(status: string): BadgeTone {
  const s = status.toLowerCase();
  if (
    s === 'active' ||
    s === 'verified' ||
    s === 'approved' ||
    s === 'paid' ||
    s === 'successful' ||
    s === 'completed' ||
    s === 'configured'
  ) {
    return 'success';
  }
  if (
    s === 'pending' ||
    s === 'pending_approval' ||
    s === 'under_review' ||
    s === 'requested' ||
    s === 'processing' ||
    s === 'expiring_soon' ||
    s === 'revised'
  ) {
    return 'warning';
  }
  if (
    s === 'rejected' ||
    s === 'failed' ||
    s === 'suspended' ||
    s === 'expired' ||
    s === 'cancelled' ||
    s === 'reversed' ||
    s === 'not_configured'
  ) {
    return 'error';
  }
  return 'neutral';
}

export function StatusBadge({
  label,
  tone,
}: {
  label: string;
  tone?: BadgeTone;
}) {
  const resolved = tone ?? statusTone(label);
  return <span className={`badge badge-${resolved}`}>{label.replace(/_/g, ' ')}</span>;
}
