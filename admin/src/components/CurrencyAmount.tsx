import type { CurrencyCode } from '../types/admin';

export function formatCurrency(
  amount: number | null | undefined,
  currency: CurrencyCode,
  unavailableText = 'Not configured'
): string {
  if (amount === null || amount === undefined || Number.isNaN(amount)) {
    return unavailableText;
  }
  const symbol = currency === 'NGN' ? '₦' : '$';
  const abs = Math.abs(amount).toLocaleString('en-US', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
  return amount < 0 ? `-${symbol}${abs}` : `${symbol}${abs}`;
}

export function formatDate(iso: string | null | undefined): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('en-GB', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
}

export function formatDateTime(iso: string | null | undefined): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('en-GB', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export function CurrencyAmount({
  amount,
  currency,
  unavailableText = 'Not configured',
}: {
  amount: number | null | undefined;
  currency: CurrencyCode;
  unavailableText?: string;
}) {
  return (
    <span className="tabular-nums">
      {formatCurrency(amount, currency, unavailableText)}
    </span>
  );
}
