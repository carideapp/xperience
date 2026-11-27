"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendResendEmail = sendResendEmail;
exports.sendResendEmailSafe = sendResendEmailSafe;
exports.buildTransactionalEmailHtml = buildTransactionalEmailHtml;
const https_1 = require("firebase-functions/v2/https");
const secrets_1 = require("../config/secrets");
async function sendResendEmail(payload) {
    const apiKey = (0, secrets_1.getSecretValue)(secrets_1.resendApiKey, 'RESEND_API_KEY');
    const fromEmail = (0, secrets_1.getSecretValue)(secrets_1.resendFromEmail, 'RESEND_FROM_EMAIL');
    if (!apiKey || !fromEmail) {
        throw new https_1.HttpsError('failed-precondition', 'Email service is not configured yet.');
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
        throw new https_1.HttpsError('internal', 'Unable to send email at this time.');
    }
    const json = (await response.json());
    return { id: json.id ?? '' };
}
/**
 * Non-blocking email sender for post-transaction notifications.
 * Logs unconfigured state without failing already-committed financial operations.
 */
async function sendResendEmailSafe(payload) {
    try {
        await sendResendEmail(payload);
    }
    catch (err) {
        if (err instanceof https_1.HttpsError && err.code === 'failed-precondition') {
            console.warn('Skipping email notification: Email service is not configured yet.');
            return;
        }
        console.error('Failed to send notification email:', err);
    }
}
function buildTransactionalEmailHtml(params) {
    const detailsRows = (params.details ?? [])
        .map((d) => `<tr><td style="padding:8px 12px;border-bottom:1px solid #e2e8f0;color:#475569;font-size:13px;">${d.label}</td>` +
        `<td style="padding:8px 12px;border-bottom:1px solid #e2e8f0;color:#0f172a;font-size:13px;font-weight:600;text-align:right;">${d.value}</td></tr>`)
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
//# sourceMappingURL=resend.js.map