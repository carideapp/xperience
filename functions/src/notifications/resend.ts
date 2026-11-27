import { HttpsError } from 'firebase-functions/v2/https';
import { getSecretValue, resendApiKey, resendFromEmail } from '../config/secrets';

export interface EmailPayload {
  to: string;
  subject: string;
  html: string;
  text?: string;
}

export async function sendResendEmail(payload: EmailPayload): Promise<{ id: string }> {
  const apiKey = getSecretValue(resendApiKey, 'RESEND_API_KEY');
  const fromEmail = getSecretValue(resendFromEmail, 'RESEND_FROM_EMAIL');

  if (!apiKey || !fromEmail) {
    throw new HttpsError('failed-precondition', 'Email service is not configured yet.');
  }

  const response = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from: fromEmail,
      to: [payload.to],
      subject: payload.subject,
      html: payload.html,
      text: payload.text,
    }),
  });

  if (!response.ok) {
    const errorBody = await response.text().catch(() => '');
    console.error('Resend API error:', response.status, errorBody);
    throw new HttpsError('internal', 'Unable to send email at this time.');
  }

  const json = (await response.json()) as { id?: string };
  return { id: json.id ?? '' };
}

/**
 * Non-blocking email sender for post-transaction notifications.
 * Logs unconfigured state without failing already-committed financial operations.
 */
export async function sendResendEmailSafe(payload: EmailPayload): Promise<void> {
  try {
    await sendResendEmail(payload);
  } catch (err) {
    if (err instanceof HttpsError && err.code === 'failed-precondition') {
      console.warn('Skipping email notification: Email service is not configured yet.');
      return;
    }
    console.error('Failed to send notification email:', err);
  }
}

export function buildTransactionalEmailHtml(params: {
  heading: string;
  greeting: string;
  bodyLines: string[];
  details?: Array<{ label: string; value: string }>;
  footerNote?: string;
}): string {
  const detailsRows = (params.details ?? [])
    .map(
      (d) =>
        `<tr><td style="padding:8px 12px;border-bottom:1px solid #e2e8f0;color:#475569;font-size:13px;">${d.label}</td>` +
        `<td style="padding:8px 12px;border-bottom:1px solid #e2e8f0;color:#0f172a;font-size:13px;font-weight:600;text-align:right;">${d.value}</td></tr>`
    )
    .join('');

  const bodyHtml = params.bodyLines
    .map((line) => `<p style="margin:0 0 12px;color:#334155;font-size:14px;line-height:1.6;">${line}</p>`)
    .join('');

  const detailsTable = detailsRows
    ? `<table style="width:100%;border-collapse:collapse;margin:16px 0;background:#f8fafc;border-radius:8px;">${detailsRows}</table>`
    : '';

  return `
    <div style="font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;max-width:560px;margin:0 auto;padding:24px;background:#ffffff;border:1px solid #e2e8f0;border-radius:12px;">
      <div style="margin-bottom:20px;padding-bottom:14px;border-bottom:1px solid #e2e8f0;">
        <span style="font-size:18px;font-weight:700;color:#0f172a;letter-spacing:-0.02em;">XperienceFx</span>
      </div>
      <h2 style="margin:0 0 14px;color:#0f172a;font-size:18px;">${params.heading}</h2>
      <p style="margin:0 0 12px;color:#334155;font-size:14px;">${params.greeting}</p>
      ${bodyHtml}
      ${detailsTable}
      <p style="margin:20px 0 0;color:#64748b;font-size:12px;line-height:1.5;">
        ${params.footerNote ?? 'If you did not authorize this activity, please contact XperienceFx support immediately.'}
      </p>
    </div>
  `.trim();
}
