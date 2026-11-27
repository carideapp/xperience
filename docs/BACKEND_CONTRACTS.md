# XperienceFx Backend & UI Contracts

## 1. Authoritative Firestore Collections
All financial writes, calculations, and status transitions are executed **server-side** via Cloud Functions. Client apps have **read-only** access to their own records and public package/platform configs.

| Collection | Access | Purpose |
|---|---|---|
| `users/{uid}` | Owner read, Server write | Profile (`firstName`, `lastName`, `email`, `phoneNumber`, `country`, `address`, `emailVerified`, `phoneVerified`, `kycStatus`, `accountStatus`, `preferredLanguage`, `notificationPreferences`, `createdAt`) |
| `wallets/{uid}` | Owner read, Server write | Authoritative balances separated by currency (`availableNgn`, `availableUsd`, `allocatedCapitalNgn`, `allocatedCapitalUsd`, `currentEquityNgn`, `currentEquityUsd`, `reportedProfitLossNgn`, `reportedProfitLossUsd`, `eligibleProfitNgn`, `eligibleProfitUsd`, `pendingDepositsNgn`, `pendingDepositsUsd`, `pendingWithdrawalsNgn`, `pendingWithdrawalsUsd`) |
| `wallet_transactions/{id}` | Owner read (`userId == uid`), Server write | Append-only financial ledger entries (`userId`, `reference`, `type`, `currency`, `amount`, `status`, `createdAt`, `description`, `paymentProvider`, `paymentMethod`, `relatedEntityId`, `relatedEntityLabel`) |
| `packages/{packageId}` | Authenticated read, Admin/Server write | Admin-managed package configs (`xfx_smart`, `xfx_smartpro`): `name`, `description`, `subscriptionPriceNgn`, `subscriptionPriceUsd`, `validityMonths`, `indicativeMonthlyReturnMin`, `indicativeMonthlyReturnMax`, `riskClassification`, `tradingApproach`, `availableDurationsMonths`, `isAvailable`, `minInvestmentNgn`, `maxInvestmentNgn`, `minInvestmentUsd`, `maxInvestmentUsd`, `benefits` |
| `subscriptions/{id}` | Owner read (`userId == uid`), Server write | Purchased subscriptions (`userId`, `packageId`, `packageName`, `pricePaid`, `currency`, `validityMonths`, `startDate`, `expiryDate`, `status`, `paymentReference`) |
| `investments/{id}` | Owner read (`userId == uid`), Server write | Investor capital allocations (`reference`, `userId`, `packageId`, `packageName`, `currency`, `initialCapital`, `currentEquity`, `reportedProfitLoss`, `eligibleCapitalRemaining`, `durationMonths`, `startDate`, `maturityDate`, `status`) |
| `performance_records/{id}` | Authenticated read (`status in ['approved', 'revised']`), Server write | Administrator-reported daily performance (`tradingDate`, `packageId`, `packageName`, `dailyPercentage`, `status`, `notes`, `submittedBy`, `approvedBy`, `revisionOf`) |
| `investor_performance/{id}` | Owner read (`userId == uid`), Server write | Per-investment impact calculated server-side (`userId`, `investmentId`, `investmentReference`, `packageId`, `packageName`, `tradingDate`, `dailyPercentage`, `investmentImpactAmount`, `currency`, `status`, `notes`) |
| `withdrawals/{id}` | Owner read (`userId == uid`), Server write | Withdrawal requests & status timeline (`reference`, `userId`, `type`, `currency`, `amount`, `status`, `destinationSummary`, `bankAccountId`, `requestedAt`, `investmentId`, `rejectionReason`, `paidAt`, `statusTimeline`) |
| `bank_accounts/{id}` | Owner read (`userId == uid`), Server write | Verified payout bank accounts (`userId`, `bankCode`, `bankName`, `accountNumber`, `accountName`, `currency`, `isDefault`, `isVerified`) |
| `notifications/{id}` | Owner read & `isRead` update (`userId == uid`), Server create | Push & in-app notifications (`userId`, `title`, `body`, `category`, `isRead`, `createdAt`, `relatedRoute`, `relatedId`) |
| `activity_feed/{id}` | Owner read (`userId == uid`), Server write | Chronological investor activity feed |
| `kyc_records/{uid}` | Owner read, Server write | KYC verification status & metadata (documents stored in private Firebase Storage `kyc_documents/{uid}/`) |
| `user_security/{uid}` | Server-only (sensitive hashes/secrets), plus safe summary sub-fields | Transaction PIN hash, TOTP secret, recovery code hashes |
| `user_sessions/{id}` | Owner read (`userId == uid`), Server write | Active sessions & trusted devices |
| `security_events/{id}` | Owner read (`userId == uid`), Server write | Sign-in and security audit events |
| `commissions/{id}` | Admin/Developer/Server only | Developer commission records on verified qualifying subscriptions |
| `platform_settings/global` | Authenticated read (non-secret public config), Admin/Server write | `paymentProviderConfigured`, `ngnEnabled`, `usdEnabled`, `enabledPaymentMethods`, `businessTimezone`, `saturdayWindowStartHour`, `saturdayWindowStartMinute`, `saturdayWindowEndHour`, `saturdayWindowEndMinute`, `minWithdrawalNgn`, `minWithdrawalUsd` |
| `otp_challenges/{id}` | Server-only (no client read/write) | Hashed, expiring OTP challenges for Termii SMS & Resend email verification |
| `audit_logs/{id}` | Admin/Server only | Immutable audit trail |

## 2. Cloud Functions (HTTPS Callable & Webhook) & Messaging Providers
- **Email Notifications (Resend API):** `functions/src/notifications/resend.ts` reads `RESEND_API_KEY` and `RESEND_FROM_EMAIL` from Google Cloud Secret Manager. Used for subscription confirmation, deposit confirmation, investment activation, withdrawal status updates, security/new-device alerts, and email verification/reset OTPs. Returns `failed-precondition` (`"Email service is not configured yet"`) if secrets are missing.
- **SMS OTP (Termii API):** `functions/src/notifications/termii.ts` reads `TERMII_API_KEY` and `TERMII_SENDER_ID` from Google Cloud Secret Manager. Stores hashed, expiring OTP challenges in `otp_challenges/{id}`. Used for `sendPhoneOtp`, `verifyPhoneOtp`, and phone change verification. Returns `failed-precondition` (`"SMS OTP service is not configured yet"`) if secrets are missing.
- `bootstrapUserProfile` — creates `users/{uid}` and zeroed `wallets/{uid}` on registration.
- `initiateSubscriptionPayment` — checks live Flutterwave secret config; returns `failed-precondition` (`Payment service is not configured yet`) if missing; otherwise creates pending payment record and returns live Flutterwave checkout URL.
- `initiateDepositPayment` — same live-only guard for wallet deposits in NGN/USD.
- `flutterwaveWebhook` — verifies `verif-hash` signature, verifies transaction via live Flutterwave API, ensures idempotency, credits wallet or activates subscription + records developer commission.
- `verifyPaymentStatus` — server-side status check by `reference` (never trusts client redirect).
- `createInvestment` — validates active subscription, sufficient wallet balance in matching currency, and `maturityDate <= subscription.expiryDate` using exact calendar arithmetic; atomically debits wallet, creates investment, and writes ledger entry.
- `requestWithdrawal` — enforces server-side Saturday window in `businessTimezone` for `profit` withdrawals, maturity check for `capital` withdrawals, verifies Transaction PIN hash, creates withdrawal + ledger hold.
- `manageBankAccount` — verifies account name via provider when configured, adds/sets default/removes bank accounts (PIN required for removal).
- `submitDailyPerformance` / `approveDailyPerformance` / `reviseDailyPerformance` — RBAC-protected admin performance workflow + immutable revisions.
- `manageTransactionPin`, `enrollTotp`, `disableTotp`, `regenerateRecoveryCodes`, `revokeSession`, `submitKyc`, `requestAccountClosure`, `submitSupportRequest`.

## 3. Unconfigured / Empty / Error Behaviour
- If `packages/{id}` has `null` price or `isAvailable == false`, UI displays `"Price not configured"` / `"Currently unavailable"` and disables checkout.
- If `platform_settings/global.paymentProviderConfigured == false` (or `FLW_SECRET_KEY` is missing), payment initiation returns `failed-precondition` with `"Payment service is not configured yet"` and UI disables Pay/Deposit.
- Genuine `0.00` balances render as `₦0.00` / `$0.00`; missing/loading documents render loading or honest unavailable states.
