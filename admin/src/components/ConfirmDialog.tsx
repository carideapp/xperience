import { useEffect, useId, useRef, useState } from 'react';
import { Button } from './Button';
import { FormField } from './FormField';

/**
 * Accessible modal confirmation dialog built on native <dialog> + showModal()
 * per modern-web-guidance `dialog` guidelines.
 */
export function ConfirmDialog({
  open,
  title,
  description,
  confirmLabel = 'Confirm',
  confirmVariant = 'primary',
  requireReason = false,
  reasonLabel = 'Audit reason',
  loading = false,
  onConfirm,
  onClose,
}: {
  open: boolean;
  title: string;
  description: string;
  confirmLabel?: string;
  confirmVariant?: 'primary' | 'danger';
  requireReason?: boolean;
  reasonLabel?: string;
  loading?: boolean;
  onConfirm: (reason: string) => void | Promise<void>;
  onClose: () => void;
}) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  const [reason, setReason] = useState('');
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const dialog = ref.current;
    if (!dialog) return;
    if (open && !dialog.open) {
      setReason('');
      setError(null);
      dialog.showModal();
    } else if (!open && dialog.open) {
      dialog.close();
    }
  }, [open]);

  const handleClose = () => {
    if (ref.current) {
      ref.current.returnValue = '';
    }
    onClose();
  };

  const handleConfirm = async () => {
    const trimmed = reason.trim();
    if (requireReason && trimmed.length < 3) {
      setError('Please enter a brief audit reason (at least 3 characters).');
      return;
    }
    setError(null);
    await onConfirm(trimmed);
  };

  return (
    <dialog
      ref={ref}
      className="xfx-dialog"
      aria-labelledby={titleId}
      onClose={handleClose}
    >
      <h2 id={titleId} className="section-title">
        {title}
      </h2>
      <p className="page-subtitle">{description}</p>

      {requireReason && (
        <div style={{ marginTop: 'var(--space-4)' }}>
          <FormField label={reasonLabel} error={error}>
            <textarea
              className="field-textarea"
              rows={3}
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder="Enter reason for audit log..."
              autoFocus
            />
          </FormField>
        </div>
      )}

      <div className="dialog-actions">
        <Button variant="secondary" onClick={handleClose} disabled={loading} autoFocus={!requireReason}>
          Cancel
        </Button>
        <Button variant={confirmVariant} onClick={handleConfirm} loading={loading}>
          {confirmLabel}
        </Button>
      </div>
    </dialog>
  );
}
