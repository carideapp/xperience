import { useCallback, useEffect, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  ConfirmDialog,
  CurrencyAmount,
  DataTable,
  StatCard,
  StateView,
  StatusBadge,
  formatDate,
  formatDateTime,
  type ColumnDef,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type {
  AccountRequestRecord,
  AdminInvestorDetail,
  InvestmentAdminRecord,
  InvestorBankAccountRecord,
  SubscriptionAdminRecord,
  TransactionAdminRecord,
  WithdrawalAdminRecord,
} from '../../types/admin';

function mapErrorMessage(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'message' in err) {
    const msg = String((err as { message?: unknown }).message ?? '').trim();
    if (msg) return msg;
  }
  return 'Unable to load investor details. Please try again.';
}

const SUBSCRIPTION_COLUMNS: ColumnDef<SubscriptionAdminRecord>[] = [
  { key: 'package', header: 'Package', render: (r) => r.packageName },
  {
    key: 'price',
    header: 'Price Paid',
    render: (r) => <CurrencyAmount amount={r.pricePaid} currency={r.currency} />,
  },
  {
    key: 'validity',
    header: 'Validity',
    render: (r) => `${r.validityMonths} mo`,
  },
  {
    key: 'dates',
    header: 'Period',
    render: (r) => `${formatDate(r.startDate)} – ${formatDate(r.expiryDate)}`,
  },
  { key: 'status', header: 'Status', render: (r) => <StatusBadge label={r.status} /> },
  {
    key: 'ref',
    header: 'Reference',
    render: (r) => <span className="mono">{r.paymentReference || '—'}</span>,
  },
];

const INVESTMENT_COLUMNS: ColumnDef<InvestmentAdminRecord>[] = [
  { key: 'ref', header: 'Reference', render: (r) => <span className="mono">{r.reference}</span> },
  { key: 'package', header: 'Package', render: (r) => r.packageName },
  {
    key: 'capital',
    header: 'Initial Capital',
    render: (r) => <CurrencyAmount amount={r.initialCapital} currency={r.currency} />,
  },
  {
    key: 'equity',
    header: 'Current Equity',
    render: (r) => <CurrencyAmount amount={r.currentEquity} currency={r.currency} />,
  },
  {
    key: 'pnl',
    header: 'Reported P&L',
    render: (r) => <CurrencyAmount amount={r.reportedProfitLoss} currency={r.currency} />,
  },
  {
    key: 'maturity',
    header: 'Maturity',
    render: (r) => formatDate(r.maturityDate),
  },
  { key: 'status', header: 'Status', render: (r) => <StatusBadge label={r.status} /> },
];

const WITHDRAWAL_COLUMNS: ColumnDef<WithdrawalAdminRecord>[] = [
  { key: 'ref', header: 'Reference', render: (r) => <span className="mono">{r.reference}</span> },
  { key: 'type', header: 'Type', render: (r) => <StatusBadge label={r.type} tone="primary" /> },
  {
    key: 'amount',
    header: 'Amount',
    render: (r) => <CurrencyAmount amount={r.amount} currency={r.currency} />,
  },
  { key: 'dest', header: 'Destination', render: (r) => r.destinationSummary || '—' },
  { key: 'status', header: 'Status', render: (r) => <StatusBadge label={r.status} /> },
  { key: 'requestedAt', header: 'Requested', render: (r) => formatDateTime(r.requestedAt) },
];

const TRANSACTION_COLUMNS: ColumnDef<TransactionAdminRecord>[] = [
  { key: 'ref', header: 'Reference', render: (r) => <span className="mono">{r.reference}</span> },
  { key: 'type', header: 'Type', render: (r) => <StatusBadge label={r.type} tone="neutral" /> },
  {
    key: 'amount',
    header: 'Amount',
    render: (r) => <CurrencyAmount amount={r.amount} currency={r.currency} />,
  },
  { key: 'status', header: 'Status', render: (r) => <StatusBadge label={r.status} /> },
  { key: 'desc', header: 'Description', render: (r) => r.description || '—' },
  { key: 'createdAt', header: 'Date', render: (r) => formatDateTime(r.createdAt) },
];

const BANK_ACCOUNT_COLUMNS: ColumnDef<InvestorBankAccountRecord>[] = [
  { key: 'bankName', header: 'Bank Name', render: (r) => r.bankName || '—' },
  { key: 'accountNumber', header: 'Account Number', render: (r) => <span className="mono">{r.accountNumber || '—'}</span> },
  { key: 'accountName', header: 'Account Name', render: (r) => r.accountName || '—' },
  { key: 'currency', header: 'Currency', render: (r) => r.currency },
  {
    key: 'flags',
    header: 'Status',
    render: (r) => (
      <div className="toolbar-group">
        {r.isDefault && <StatusBadge label="default" tone="primary" />}
        <StatusBadge label={r.isVerified ? 'verified' : 'unverified'} tone={r.isVerified ? 'success' : 'neutral'} />
      </div>
    ),
  },
  { key: 'createdAt', header: 'Added', render: (r) => formatDateTime(r.createdAt) },
];

const ACCOUNT_REQUEST_COLUMNS: ColumnDef<AccountRequestRecord>[] = [
  { key: 'createdAt', header: 'Submitted', render: (r) => formatDateTime(r.createdAt) },
  { key: 'type', header: 'Type', render: (r) => <StatusBadge label={r.type.replace(/_/g, ' ')} tone="primary" /> },
  {
    key: 'details',
    header: 'Details',
    render: (r) => (
      <div>
        {r.newEmail && <div className="mono">New email: {r.newEmail}</div>}
        <div>{r.reason || '—'}</div>
      </div>
    ),
  },
  { key: 'status', header: 'Status', render: (r) => <StatusBadge label={r.status} /> },
  { key: 'resolution', header: 'Resolution', render: (r) => r.resolutionReason || '—' },
];

export function InvestorDetailPage() {
  const { uid } = useParams<{ uid: string }>();
  const { can } = useAuth();

  const [detail, setDetail] = useState<AdminInvestorDetail | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [confirmOpen, setConfirmOpen] = useState(false);
  const [mutating, setMutating] = useState(false);
  const [feedback, setFeedback] = useState<{ tone: 'success' | 'error'; message: string } | null>(
    null
  );

  const loadDetail = useCallback(async () => {
    if (!uid) {
      setLoading(false);
      setError('No investor ID was provided.');
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const data = await adminApi.getInvestorDetail(uid);
      setDetail(data);
    } catch (err) {
      setError(mapErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, [uid]);

  useEffect(() => {
    void loadDetail();
  }, [loadDetail]);

  if (!uid) {
    return (
      <StateView
        kind="empty"
        title="Investor not specified"
        message="Select an investor from the directory to view details."
      />
    );
  }

  const isSuspended = detail?.profile.accountStatus.toLowerCase() === 'suspended';
  const nextStatus: 'active' | 'suspended' = isSuspended ? 'active' : 'suspended';

  const handleConfirmStatusChange = async (reason: string) => {
    if (!detail) return;
    setMutating(true);
    setFeedback(null);
    try {
      await adminApi.updateInvestorStatus({
        uid: detail.profile.uid,
        accountStatus: nextStatus,
        reason,
      });
      setConfirmOpen(false);
      setFeedback({
        tone: 'success',
        message:
          nextStatus === 'suspended'
            ? 'Investor account has been suspended and logged to the audit trail.'
            : 'Investor account has been reactivated and logged to the audit trail.',
      });
      await loadDetail();
    } catch (err) {
      setFeedback({
        tone: 'error',
        message: mapErrorMessage(err),
      });
      setConfirmOpen(false);
    } finally {
      setMutating(false);
    }
  };

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <div className="toolbar-group">
            <Link to="/users" className="btn btn-ghost btn-sm">
              ← Back to Users
            </Link>
          </div>
          <h1 className="page-title">
            {detail
              ? `${detail.profile.firstName} ${detail.profile.lastName}`.trim() || 'Investor Detail'
              : 'Investor Detail'}
          </h1>
          <p className="page-subtitle">
            <span className="mono">{uid}</span>
          </p>
        </div>

        <div className="toolbar-group">
          <Button variant="secondary" size="sm" onClick={loadDetail} loading={loading}>
            Refresh
          </Button>
          {detail && can('manage_investor_status') && (
            <Button
              variant={isSuspended ? 'primary' : 'danger'}
              size="sm"
              onClick={() => setConfirmOpen(true)}
            >
              {isSuspended ? 'Reactivate Account' : 'Suspend Account'}
            </Button>
          )}
        </div>
      </div>

      {feedback && <Banner tone={feedback.tone} message={feedback.message} />}

      {loading && !detail ? (
        <StateView
          kind="loading"
          title="Loading investor profile"
          message="Retrieving profile, wallets, and history from backend..."
        />
      ) : error && !detail ? (
        <StateView kind="error" title="Unable to load investor" message={error} onRetry={loadDetail} />
      ) : !detail ? (
        <StateView
          kind="empty"
          title="Investor not found"
          message="No investor record was found for this ID."
        />
      ) : (
        <>
          <section className="card-elevated form-stack">
            <div className="toolbar">
              <h2 className="section-title">Profile & Verification</h2>
              <div className="toolbar-group">
                <StatusBadge label={detail.profile.accountStatus} />
                <StatusBadge label={detail.profile.kycStatus || 'not_submitted'} />
              </div>
            </div>

            <div className="stats-grid">
              <StatCard
                label="Email"
                value={detail.profile.email || '—'}
                hint={detail.profile.emailVerified ? 'Verified' : 'Unverified'}
              />
              <StatCard
                label="Phone"
                value={detail.profile.phoneNumber || '—'}
                hint={detail.profile.phoneVerified ? 'Verified' : 'Unverified'}
              />
              <StatCard label="Country" value={detail.profile.country || '—'} />
              <StatCard label="Address" value={detail.profile.address || 'Not provided'} />
              <StatCard
                label="Active Package"
                value={detail.profile.activePackageName ?? 'None'}
                hint={detail.profile.subscriptionStatus ?? 'No active subscription'}
              />
              <StatCard label="Joined" value={formatDateTime(detail.profile.createdAt)} />
            </div>
          </section>

          <section className="form-stack">
            <h2 className="section-title">Separated Currency Wallets</h2>
            {detail.wallet === null ? (
              <StateView
                kind="unavailable"
                title="Wallet not initialized"
                message="No wallet record exists for this investor yet."
              />
            ) : (
              <div className="two-col-grid">
                <div className="card-elevated form-stack">
                  <h3 className="section-title">NGN Wallet</h3>
                  <div className="stats-grid">
                    <StatCard
                      label="Available Balance"
                      value={<CurrencyAmount amount={detail.wallet.availableNgn} currency="NGN" />}
                    />
                    <StatCard
                      label="Allocated Capital"
                      value={
                        <CurrencyAmount amount={detail.wallet.allocatedCapitalNgn} currency="NGN" />
                      }
                    />
                    <StatCard
                      label="Current Equity"
                      value={
                        <CurrencyAmount amount={detail.wallet.currentEquityNgn} currency="NGN" />
                      }
                    />
                    <StatCard
                      label="Reported P&L"
                      value={
                        <CurrencyAmount
                          amount={detail.wallet.reportedProfitLossNgn}
                          currency="NGN"
                        />
                      }
                    />
                    <StatCard
                      label="Eligible Profit"
                      value={
                        <CurrencyAmount amount={detail.wallet.eligibleProfitNgn} currency="NGN" />
                      }
                    />
                    <StatCard
                      label="Pending Deposits / Withdrawals"
                      value={
                        <CurrencyAmount amount={detail.wallet.pendingDepositsNgn} currency="NGN" />
                      }
                      hint="Pending withdrawals shown below"
                    />
                    <StatCard
                      label="Pending Withdrawals"
                      value={
                        <CurrencyAmount
                          amount={detail.wallet.pendingWithdrawalsNgn}
                          currency="NGN"
                        />
                      }
                    />
                  </div>
                </div>

                <div className="card-elevated form-stack">
                  <h3 className="section-title">USD Wallet</h3>
                  <div className="stats-grid">
                    <StatCard
                      label="Available Balance"
                      value={<CurrencyAmount amount={detail.wallet.availableUsd} currency="USD" />}
                    />
                    <StatCard
                      label="Allocated Capital"
                      value={
                        <CurrencyAmount amount={detail.wallet.allocatedCapitalUsd} currency="USD" />
                      }
                    />
                    <StatCard
                      label="Current Equity"
                      value={
                        <CurrencyAmount amount={detail.wallet.currentEquityUsd} currency="USD" />
                      }
                    />
                    <StatCard
                      label="Reported P&L"
                      value={
                        <CurrencyAmount
                          amount={detail.wallet.reportedProfitLossUsd}
                          currency="USD"
                        />
                      }
                    />
                    <StatCard
                      label="Eligible Profit"
                      value={
                        <CurrencyAmount amount={detail.wallet.eligibleProfitUsd} currency="USD" />
                      }
                    />
                    <StatCard
                      label="Pending Deposits"
                      value={
                        <CurrencyAmount amount={detail.wallet.pendingDepositsUsd} currency="USD" />
                      }
                    />
                    <StatCard
                      label="Pending Withdrawals"
                      value={
                        <CurrencyAmount
                          amount={detail.wallet.pendingWithdrawalsUsd}
                          currency="USD"
                        />
                      }
                    />
                  </div>
                </div>
              </div>
            )}
          </section>

          <section className="card-elevated form-stack">
            <div className="toolbar">
              <h2 className="section-title">KYC Summary</h2>
              {can('review_kyc') && (
                <Link to="/users?tab=kyc" className="btn btn-secondary btn-sm">
                  Open KYC Queue
                </Link>
              )}
            </div>

            {detail.kyc === null ? (
              <StateView
                kind="empty"
                title="No KYC submission"
                message="This investor has not submitted KYC documents yet."
              />
            ) : (
              <div className="stats-grid">
                <StatCard label="KYC Status" value={<StatusBadge label={detail.kyc.status} />} />
                <StatCard
                  label="Document Type"
                  value={detail.kyc.documentType || 'Not specified'}
                />
                <StatCard label="Submitted" value={formatDateTime(detail.kyc.submittedAt)} />
                <StatCard label="Reviewed" value={formatDateTime(detail.kyc.reviewedAt)} />
                {detail.kyc.rejectionReason && (
                  <StatCard label="Rejection Reason" value={detail.kyc.rejectionReason} />
                )}
              </div>
            )}
          </section>

          <section className="form-stack">
            <h2 className="section-title">Subscriptions</h2>
            {detail.subscriptions.length === 0 ? (
              <StateView
                kind="empty"
                title="No subscriptions"
                message="This investor has no subscription records."
              />
            ) : (
              <DataTable
                caption="Investor subscriptions"
                rows={detail.subscriptions}
                columns={SUBSCRIPTION_COLUMNS}
                rowKey={(r) => r.id}
                pageSize={10}
              />
            )}
          </section>

          <section className="form-stack">
            <h2 className="section-title">Investments</h2>
            {detail.investments.length === 0 ? (
              <StateView
                kind="empty"
                title="No investments"
                message="This investor has no investment allocations."
              />
            ) : (
              <DataTable
                caption="Investor investments"
                rows={detail.investments}
                columns={INVESTMENT_COLUMNS}
                rowKey={(r) => r.id}
                pageSize={10}
              />
            )}
          </section>

          <section className="form-stack">
            <h2 className="section-title">Withdrawals</h2>
            {detail.withdrawals.length === 0 ? (
              <StateView
                kind="empty"
                title="No withdrawals"
                message="This investor has no withdrawal requests."
              />
            ) : (
              <DataTable
                caption="Investor withdrawals"
                rows={detail.withdrawals}
                columns={WITHDRAWAL_COLUMNS}
                rowKey={(r) => r.id}
                pageSize={10}
              />
            )}
          </section>

          <section className="form-stack">
            <h2 className="section-title">Wallet Transactions</h2>
            {detail.transactions.length === 0 ? (
              <StateView
                kind="empty"
                title="No transactions"
                message="No wallet ledger transactions recorded for this investor."
              />
            ) : (
              <DataTable
                caption="Investor transactions"
                rows={detail.transactions}
                columns={TRANSACTION_COLUMNS}
                rowKey={(r) => r.id}
                pageSize={10}
              />
            )}
          </section>

          <section className="form-stack">
            <h2 className="section-title">Bank Accounts</h2>
            {(detail.bankAccounts ?? []).length === 0 ? (
              <StateView
                kind="empty"
                title="No bank accounts saved"
                message="This investor has not saved any payout bank accounts yet."
              />
            ) : (
              <DataTable
                caption="Investor bank accounts"
                rows={detail.bankAccounts}
                columns={BANK_ACCOUNT_COLUMNS}
                rowKey={(r) => r.id}
                pageSize={10}
              />
            )}
          </section>

          <section className="card-elevated form-stack">
            <h2 className="section-title">Referral Stats &amp; Wallets</h2>
            <div className="stats-grid">
              <StatCard
                label="Referral Code"
                value={detail.referralStats?.referralCode ? <span className="mono">{detail.referralStats.referralCode}</span> : 'Not assigned'}
              />
              <StatCard
                label="Total Referrals"
                value={(detail.referralStats?.totalReferrals ?? 0).toLocaleString()}
                hint={`Active: ${(detail.referralStats?.activeReferrals ?? 0).toLocaleString()}`}
              />
              <StatCard
                label="Referred By"
                value={detail.referralStats?.referredByCode || detail.referralStats?.referredBy || 'None'}
              />
            </div>

            {detail.referralWallets === null ? (
              <StateView
                kind="empty"
                title="No referral wallet initialized"
                message="This investor has no referral commission wallet balances yet."
              />
            ) : (
              <div className="two-col-grid">
                <div className="card form-stack">
                  <h3 className="section-title">Direct Referral Wallet</h3>
                  <div className="stats-grid">
                    <StatCard
                      label="Available (NGN)"
                      value={<CurrencyAmount amount={detail.referralWallets.directReferral.availableNgn} currency="NGN" />}
                    />
                    <StatCard
                      label="Available (USD)"
                      value={<CurrencyAmount amount={detail.referralWallets.directReferral.availableUsd} currency="USD" />}
                    />
                    <StatCard
                      label="Lifetime Earned (NGN)"
                      value={<CurrencyAmount amount={detail.referralWallets.directReferral.lifetimeEarnedNgn} currency="NGN" />}
                    />
                    <StatCard
                      label="Lifetime Earned (USD)"
                      value={<CurrencyAmount amount={detail.referralWallets.directReferral.lifetimeEarnedUsd} currency="USD" />}
                    />
                  </div>
                </div>

                <div className="card form-stack">
                  <h3 className="section-title">Profit Share Wallet</h3>
                  <div className="stats-grid">
                    <StatCard
                      label="Available (NGN)"
                      value={<CurrencyAmount amount={detail.referralWallets.profitShare.availableNgn} currency="NGN" />}
                    />
                    <StatCard
                      label="Available (USD)"
                      value={<CurrencyAmount amount={detail.referralWallets.profitShare.availableUsd} currency="USD" />}
                    />
                    <StatCard
                      label="Lifetime Earned (NGN)"
                      value={<CurrencyAmount amount={detail.referralWallets.profitShare.lifetimeEarnedNgn} currency="NGN" />}
                    />
                    <StatCard
                      label="Lifetime Earned (USD)"
                      value={<CurrencyAmount amount={detail.referralWallets.profitShare.lifetimeEarnedUsd} currency="USD" />}
                    />
                  </div>
                </div>
              </div>
            )}
          </section>

          <section className="form-stack">
            <div className="toolbar">
              <h2 className="section-title">Account Requests</h2>
              <Link to="/users?tab=requests" className="btn btn-secondary btn-sm">
                Manage All Requests
              </Link>
            </div>
            {(detail.accountRequests ?? []).length === 0 ? (
              <StateView
                kind="empty"
                title="No account requests"
                message="No email change or account closure requests recorded for this investor."
              />
            ) : (
              <DataTable
                caption="Investor account requests"
                rows={detail.accountRequests}
                columns={ACCOUNT_REQUEST_COLUMNS}
                rowKey={(r) => r.id}
                pageSize={10}
              />
            )}
          </section>

          <section className="form-stack">
            <h2 className="section-title">Security Activity</h2>
            {detail.securityEvents.length === 0 ? (
              <StateView
                kind="empty"
                title="No security events"
                message="No security events have been logged for this account."
              />
            ) : (
              <DataTable
                caption="Account security events"
                rows={detail.securityEvents}
                columns={[
                  {
                    key: 'type',
                    header: 'Event',
                    render: (r) => <StatusBadge label={r.eventType} tone="neutral" />,
                  },
                  { key: 'desc', header: 'Description', render: (r) => r.description },
                  {
                    key: 'createdAt',
                    header: 'Timestamp',
                    render: (r) => formatDateTime(r.createdAt),
                  },
                ]}
                rowKey={(r) => r.id}
                pageSize={10}
              />
            )}
          </section>

          <ConfirmDialog
            open={confirmOpen}
            title={isSuspended ? 'Reactivate Investor Account' : 'Suspend Investor Account'}
            description={
              isSuspended
                ? `Reactivating ${detail.profile.email} will restore normal account access. This action is recorded in the audit log.`
                : `Suspending ${detail.profile.email} will block restricted account actions. This action is recorded in the audit log.`
            }
            confirmLabel={isSuspended ? 'Reactivate' : 'Suspend'}
            confirmVariant={isSuspended ? 'primary' : 'danger'}
            requireReason={true}
            reasonLabel="Mandatory audit reason"
            loading={mutating}
            onConfirm={handleConfirmStatusChange}
            onClose={() => setConfirmOpen(false)}
          />
        </>
      )}
    </div>
  );
}
