import type { ReactNode } from 'react';

export type BannerTone = 'info' | 'success' | 'warning' | 'error';

export function Banner({
  tone = 'info',
  title,
  message,
  action,
}: {
  tone?: BannerTone;
  title?: string;
  message: string;
  action?: ReactNode;
}) {
  return (
    <div className={`banner banner-${tone}`} role={tone === 'error' ? 'alert' : 'status'}>
      <div>
        {title && <strong>{title}: </strong>}
        <span>{message}</span>
      </div>
      {action}
    </div>
  );
}
