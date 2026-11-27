# XPERIENCEFX
## Master Product, Functional and Technical Specification

**Document Type:** Product Requirements and Technical Specification  
**Project:** XperienceFx  
**Application Type:** Cross-platform AI investment management platform  
**Primary Mobile Framework:** Flutter  
**Backend Infrastructure:** Firebase  
**Payment Integration:** TransactPay (provisional, subject to confirmation)  
**Primary Currencies:** NGN and USD  
**Platforms:** Android and iOS, with a separate administrative interface  
**Document Purpose:** To serve as the primary source of truth for AI development agents, software engineers, testers and project stakeholders.

---

# 1. PROJECT OVERVIEW

## 1.1 Product Description

XperienceFx is an AI-powered investment management platform that allows individuals to subscribe to AI investment packages, fund their accounts, invest their capital for selected durations, monitor reported investment performance and request eligible withdrawals.

The platform offers two AI investment packages:

- XFX SMART
- XFX SMARTPRO

Both packages use AI-powered automated trading strategies, but they operate under different risk profiles and package configurations.

The AI trading infrastructure and MetaTrader 5 (MT5) trading operations are managed separately by the client's existing trading team.

**The XperienceFx development project is NOT responsible for developing the AI trading bot, trading algorithms, automated trading execution or managing the MT5 trading infrastructure.**

Instead, the application provides the investor-facing experience and the administrative tools required to manage subscriptions, investor accounts, deposits, investments, daily performance records, withdrawals and financial reporting.

The platform must provide a secure, reliable and transparent environment for investors and administrators.

## 1.2 Primary Objectives

The platform should:

1. Allow investors to register and securely access their accounts.
2. Allow investors to subscribe to XFX SMART or XFX SMARTPRO.
3. Allow administrators to manage package prices and configurations.
4. Allow investors to fund their wallets in NGN or USD, subject to payment-provider support.
5. Allow investors to create investments using available wallet balances.
6. Allow investors to select investment durations within their remaining subscription validity.
7. Allow authorised administrators to submit daily trading performance.
8. Automatically calculate investor profit and loss based on approved performance records.
9. Allow investors to request eligible weekly profit withdrawals.
10. Allow investors to withdraw eligible investment capital after maturity.
11. Provide comprehensive administrative controls.
12. Provide developer commission management.
13. Maintain accurate financial records and transaction histories.
14. Protect investor accounts, administrative access, payment credentials and financial records.

---

# 2. IMPORTANT BUSINESS DISTINCTIONS

The platform must distinguish between three separate financial concepts.

## 2.1 Subscription Payment

A subscription payment grants access to an AI investment package for a defined period.

It is a fee for accessing the package, not investment capital.

Initial package configuration:

| Package | Initial price | Subscription validity |
|---|---:|---:|
| XFX SMART | ₦25,000 | 12 months |
| XFX SMARTPRO | ₦100,000 | 12 months |

These prices are initial reference values, not permanent prices.

Administrators must be able to modify package prices without requiring an application update.

Both packages have a default subscription validity of 12 months.

The subscription validity determines how long an investor can access investment functionality.

Subscription validity and investment duration must never be treated as the same thing.

## 2.2 Investment Capital

Investment capital is the amount an investor chooses to allocate after subscribing and funding their wallet.

Investors independently choose how much they want to invest.

They also select an investment duration based on the remaining validity of their active subscription.

For example:

- An investor subscribes to XFX SMART on January 1.
- The subscription expires on December 31.
- On March 1, the investor decides to invest.
- Approximately 10 months remain.
- The investor cannot select an investment duration exceeding those remaining 10 months.

The platform must calculate this restriction automatically using the actual subscription expiry timestamp.

## 2.3 Trading Profit and Loss

Trading profit and loss represents the performance recorded for the applicable investment strategy.

Administrators or authorised investment managers will manually submit daily trading performance.

The backend calculates the resulting investor profit or loss using the applicable investment allocation and approved calculation methodology.

The system must support positive and negative performance.

The package's advertised return figures must never be automatically treated as actual earnings.

---

# 3. INVESTMENT PACKAGES

## 3.1 XFX SMART

Initial configuration:

- Package name: XFX SMART.
- Initial subscription price: ₦25,000.
- Subscription validity: 12 months.
- Indicative monthly return: 10%–15%.
- Trading method: AI-powered automated trading.
- Risk profile: Lower risk relative to XFX SMARTPRO.

## 3.2 XFX SMARTPRO

Initial configuration:

- Package name: XFX SMARTPRO.
- Initial subscription price: ₦100,000.
- Subscription validity: 12 months.
- Indicative monthly return: 15%–30%.
- Trading method: AI-powered automated trading.
- Risk profile: Higher risk relative to XFX SMART.

Both packages use AI-powered automated trading.

XFX SMARTPRO must not be described as a manually traded package.

## 3.3 Administrative Package Configuration

Administrators must be able to manage package settings from the administrative dashboard.

Configurable fields should include:

- Package name.
- Package description.
- Subscription price.
- Subscription currency.
- Subscription validity.
- Indicative return range.
- Risk classification.
- Package availability.
- Package status.
- Investment eligibility.
- Available investment durations.
- Other package-specific settings.

Package configuration must be data-driven rather than hardcoded into Flutter screens.

Changes to a package must not silently alter existing investors' subscription terms.

Existing subscriptions should preserve their original purchase price and agreed validity.

Changes should normally apply to new subscriptions and renewals.

---

# 4. SUBSCRIPTION MANAGEMENT

## 4.1 Subscription Registration

An investor must purchase a package before accessing investment functionality.

The subscription process should:

1. Allow the investor to select a package.
2. Display the current subscription price.
3. Display the subscription validity.
4. Display the package's risk classification and indicative returns.
5. Explain that returns are not guaranteed.
6. Allow the investor to initiate payment.
7. Verify payment on the backend.
8. Activate the subscription only after successful payment verification.
9. Record the subscription start and expiry dates.

## 4.2 Subscription Expiration

When the subscription expires:

- The investor cannot create new investments.
- The investor cannot reinvest matured capital.
- The investor cannot access subscription-dependent investment functionality.
- The investor should be prompted to renew or purchase an eligible subscription.

However, subscription expiry must NOT:

- Delete the investor's account.
- Delete investment records.
- Delete transaction histories.
- Destroy wallet balances.
- Remove the investor's right to access eligible withdrawals.
- Prevent access to records needed to understand existing investments.

Investors must retain sufficient account access to manage and withdraw eligible funds, even when their subscription has expired.

## 4.3 Subscription Renewal

Investors should be able to renew their subscriptions.

The system must:

- Record each subscription purchase separately.
- Maintain subscription history.
- Record renewal payments.
- Establish the correct new validity period.
- Avoid silently modifying existing investments.
- Prevent duplicate subscription activation from repeated payment notifications.

The precise renewal-date policy, including whether early renewal extends the current expiry date or starts a new period immediately, must be confirmed before implementation.

---

# 5. INVESTMENT MANAGEMENT

## 5.1 Creating an Investment

After subscribing and funding their wallet, investors can create investments.

The investment process should:

1. Display the available investment packages.
2. Show the investor's wallet balance.
3. Allow the investor to enter an investment amount.
4. Allow the investor to choose an available investment duration.
5. Display the investment start date.
6. Display the expected maturity date.
7. Display applicable investment conditions.
8. Require confirmation.
9. Validate the transaction on the backend.
10. Deduct or allocate the investment amount using a secure financial transaction.
11. Create the investment record.

## 5.2 Investment Duration Rules

Investment durations are separate from subscription validity.

Administrators should be able to configure the available duration options.

Possible initial options include:

- 1 month.
- 2 months.
- 3 months.
- 6 months.
- 9 months.
- 12 months.

These are configurable options, not a mandatory fixed list.

The backend must enforce the following rule:

**Investment maturity date must not exceed the active subscription expiry date.**

For example:

An investor has 7 months of subscription validity remaining.

The system must not allow that investor to select a 9-month or 12-month investment duration.

The maximum eligible duration is determined by the actual remaining subscription period and the durations enabled by the administrator.

Use accurate date arithmetic rather than assuming every month contains exactly 30 days.

## 5.3 Investment Maturity

When an investment reaches maturity:

- Its status changes to matured.
- The investor can request withdrawal of eligible remaining capital.
- Eligible accumulated profits are handled according to the platform's withdrawal rules.
- The investor can reinvest available capital if they have an active subscription.
- The investor can choose a new investment duration subject to subscription restrictions.

Maturity must not automatically guarantee the original invested capital.

If trading losses occur, the maturity settlement must reflect the actual remaining investment equity according to the approved calculation rules.

## 5.4 Investment Statuses

Suggested statuses:

- Pending.
- Active.
- Matured.
- Withdrawal Requested.
- Partially Withdrawn.
- Completed.
- Cancelled.
- Suspended.

Every status transition must be validated and recorded by the backend.

---

# 6. WALLET AND DEPOSIT MANAGEMENT

## 6.1 Investor Wallet

Each investor should have a wallet interface showing:

- Available balance.
- Allocated investment capital.
- Pending deposits.
- Pending withdrawals.
- Available profits.
- Total investment capital.
- Transaction history.

The system must clearly distinguish available money from money already allocated to active investments.

## 6.2 Supported Currencies

The intended supported currencies are:

- Nigerian Naira (NGN).
- United States Dollar (USD).

USDT is NOT an intended payment currency.

The payment provider's actual collection and settlement capabilities must be verified before enabling each currency.

Each currency must have properly separated financial records.

The platform must never silently mix NGN and USD balances or assume an exchange rate.

If currency conversion is introduced later, it must use an explicit, recorded exchange-rate process.

## 6.3 Deposits

Investors should be able to:

1. Select their preferred currency.
2. Enter the deposit amount.
3. Select an available payment method.
4. Initiate payment.
5. Complete payment through the provider.
6. Receive confirmation after backend verification.
7. View the completed deposit in transaction history.

Deposit statuses should include:

- Initiated.
- Pending.
- Successful.
- Failed.
- Cancelled.
- Reversed.

A successful-looking Flutter screen must never be sufficient to credit a wallet.

Only verified backend payment events can produce financial credits.

## 6.4 Administrative Deposit Management

Administrators should be able to:

- View deposit records.
- Search by investor.
- Search by transaction reference.
- Filter by date, currency and status.
- Review failed payments.
- Review suspicious transactions.
- Reconcile provider records with platform records.

Manual balance credits must be restricted, authorised and fully audited.

---

# 7. PAYMENT INTEGRATION

## 7.1 Payment Provider

TransactPay is the initial proposed payment provider, subject to confirmation.

The payment integration must be modular.

The application should not tightly couple its business logic to one payment provider.

Create a payment-provider abstraction that allows the backend to support different providers without rewriting the entire application.

Flutter should use a single application-level payment interface, with provider-specific implementations or payment initiation methods where required.

The intended default mobile application is Flutter.

A compatible integration path for Xamarin/.NET mobile clients should be considered only if the selected provider actually supports it and there is a confirmed business requirement.

Xamarin is not a separate payment API. It is a mobile development framework.

All secret credentials and payment verification must remain on the backend regardless of which mobile client is used.

## 7.2 Payment Security

Implement:

- Backend-only secret API credentials.
- Official webhook signature verification.
- Transaction reference validation.
- Amount verification.
- Currency verification.
- Idempotent payment processing.
- Duplicate payment prevention.
- Transaction status reconciliation.
- Payment event logging.
- Secure credential rotation.

Before launch, verify merchant onboarding requirements, supported currencies, settlement arrangements, international card acceptance, available payment methods and whether the provider accepts the client's investment-related business model.

---

# 8. DAILY TRADING PERFORMANCE MANAGEMENT

## 8.1 Administrative Performance Entry

The existing AI bot and MT5 operation are managed outside this development project.

Authorised administrators or investment managers will enter daily trading performance manually.

The system must provide a dedicated performance management module.

The form should allow an authorised user to:

- Select the investment package or strategy.
- Select the trading date.
- Enter the daily percentage return.
- Enter an optional performance note.
- Attach supporting evidence where appropriate.
- Submit the performance record.

Negative percentages must be supported.

The platform must not assume that trading performance is always positive.

## 8.2 Performance Approval

The system should support a configurable approval workflow.

Where enabled:

1. An investment manager submits performance.
2. A second authorised administrator reviews it.
3. The second administrator approves or rejects it.
4. Approved performance is used for financial calculations.

The system must preserve submitted and approved values.

## 8.3 Performance History

Administrators should be able to:

- View historical performance.
- Filter by package and trading date.
- Review submitted and approved records.
- View who submitted each record.
- View who approved each record.
- Review corrections.
- View supporting evidence.

Previously approved records must never be silently overwritten.

Any correction must create an auditable revision.

## 8.4 Performance Transparency

Daily results entered by administrators must be identified as administrator-reported performance.

They must not be presented as independently verified MT5 records unless independent verification is later implemented.

The architecture should permit future reconciliation or MT5 integration without requiring the entire investment management system to be rebuilt.

---

# 9. PROFIT AND LOSS CALCULATION

This is one of the most financially sensitive components.

The backend must own all investment calculations.

Flutter must only display values returned by the backend.

The system must support:

- Positive daily returns.
- Negative daily returns.
- Daily performance history.
- Individual investor profit and loss.
- Cumulative investment performance.
- Available profit.
- Withdrawn profit.
- Remaining investment equity.
- Maturity settlement.

The exact calculation methodology must be approved by the client before implementation.

Questions requiring confirmation include:

1. Is daily performance applied to opening investment equity?
2. Are returns compounded daily?
3. Are losses applied using the same methodology?
4. How are fees and deductions handled?
5. How are deposits or withdrawals during an active investment treated?
6. What happens when investors enter or exit an investment pool at different times?
7. How are rounding and decimal precision handled?

The system must not invent these rules.

If the client's operation uses a genuine pooled PAMM allocation model, the allocation engine must be designed around the actual pool equity and investor share methodology rather than simply multiplying each investor's original capital by a percentage.

All calculations must be deterministic, reproducible and auditable.

---

# 10. WITHDRAWAL MANAGEMENT

## 10.1 Weekly Profit Withdrawals

Investors are allowed to request eligible profit withdrawals on Saturdays.

The withdrawal request functionality must only be available during the configured Saturday withdrawal window.

The system must enforce this rule on the backend using the configured business timezone.

Changing the phone's date or time must not bypass withdrawal restrictions.

The exact opening time and closing time of the Saturday withdrawal window must be configurable by authorised administrators.

## 10.2 Capital Withdrawals

Investors can request withdrawal of eligible remaining investment capital after their selected investment reaches maturity.

Capital must remain locked during the active investment period unless an explicitly approved exception policy is introduced.

## 10.3 Withdrawal Process

The withdrawal process should include:

1. Investor selects withdrawal type.
2. Investor enters or confirms the amount.
3. Backend validates available funds.
4. Backend validates withdrawal eligibility.
5. Investor completes the required transaction authentication.
6. Request is recorded.
7. Request enters the approval or processing workflow.
8. Authorised staff review and process the payout.
9. Final payout status is recorded.
10. Investor receives notification.

## 10.4 Withdrawal Statuses

Suggested statuses:

- Requested.
- Under Review.
- Approved.
- Processing.
- Paid.
- Rejected.
- Failed.
- Cancelled.

The system must prevent duplicate payouts and maintain a complete withdrawal history.

---

# 11. DEVELOPER COMMISSION MANAGEMENT

The developer has a separate commission arrangement based on sales of XFX SMART and XFX SMARTPRO subscriptions.

The system must provide a dedicated developer commission module.

## 11.1 Commission Configuration

Authorised administrators should be able to configure separate commission percentages for:

- XFX SMART.
- XFX SMARTPRO.

Commission percentages must not be hardcoded.

## 11.2 Commission Calculation

Commission should be calculated only after a qualifying subscription payment has been successfully verified.

It should not automatically be calculated on:

- Investor deposits.
- Investment capital.
- Trading profits.
- Investor withdrawals.

The exact commission basis must be confirmed, including whether it is calculated on gross subscription price or the amount remaining after payment fees, taxes and other deductions.

The system must preserve the commission rate applied to each transaction.

Changing the current commission rate must never recalculate historical commission records.

## 11.3 Commission Dashboard

The developer commission dashboard should display:

- Total earned commission.
- Pending commission.
- Approved commission.
- Paid commission.
- Commission by package.
- Commission by subscription transaction.
- Commission history.
- Payout history.

Refunded or reversed qualifying subscription payments must produce corresponding commission reversal entries.

Commission records must remain separate from investor balances.

---

# 12. INVESTOR APPLICATION FEATURES

The Flutter investor application should provide the following modules.

## 12.1 Authentication

- Account registration.
- Email verification.
- Phone number verification.
- Login.
- Logout.
- Password reset.
- Passkey registration and login.
- Optional authenticator-app MFA.
- Recovery codes.
- Session management.
- Account security settings.

## 12.2 Investor Dashboard

Display:

- Active subscription.
- Subscription expiry date.
- Remaining subscription time.
- Selected investment package.
- Total investment capital.
- Active investments.
- Available wallet balance.
- Accumulated reported profit or loss.
- Eligible withdrawal amount.
- Pending deposits.
- Pending withdrawals.
- Recent transactions.

All financial figures must be fetched from the backend.

## 12.3 Package Selection

Display:

- XFX SMART.
- XFX SMARTPRO.
- Subscription prices.
- Subscription validity.
- Risk classification.
- Indicative returns.
- Package descriptions.
- Subscription conditions.

Clearly explain that advertised returns are indicative and not guaranteed.

## 12.4 Investment Interface

Allow investors to:

- Select an investment package.
- Enter an amount.
- Select a duration.
- Review maturity date.
- Review investment terms.
- Confirm investment.
- View investment progress.
- View historical performance.
- View maturity information.

## 12.5 Wallet

Provide:

- Deposit.
- Available balance.
- Currency selection.
- Transaction history.
- Pending transaction information.
- Deposit details.

## 12.6 Withdrawals

Provide:

- Eligible profit withdrawals.
- Matured capital withdrawals.
- Withdrawal destination management.
- Transaction authentication.
- Withdrawal status tracking.
- Withdrawal history.

## 12.7 Notifications

Support:

- Subscription purchase confirmation.
- Subscription expiry reminders.
- Subscription renewal reminders.
- Deposit confirmation.
- Investment activation.
- Daily performance updates.
- Significant profit or loss notifications.
- Investment maturity reminders.
- Withdrawal request confirmation.
- Withdrawal approval or rejection.
- Withdrawal completion.
- New device login alerts.
- Security alerts.

Use Firebase Cloud Messaging for push notifications, with backend-controlled notification triggers.

## 12.8 Profile and Account Settings

Include:

- Personal information.
- Verified email.
- Verified phone number.
- KYC status.
- Password management.
- Passkey management.
- MFA settings.
- Recovery code management.
- Active sessions.
- Trusted devices.
- Notification preferences.
- Bank account management.
- Account security activity.

---

# 13. ADMINISTRATIVE DASHBOARD

The administrative environment must provide comprehensive control over platform operations.

It should be implemented as a separately protected application.

Flutter Web may be used for the administrative interface to maintain a shared Flutter technology stack, subject to desktop usability and browser compatibility testing.

## 13.1 Admin Dashboard Overview

Display:

- Total registered investors.
- Active subscribers.
- Expired subscriptions.
- SMART subscriptions.
- SMARTPRO subscriptions.
- Total deposits.
- Total active investment capital.
- Total pending withdrawals.
- Total completed withdrawals.
- Daily performance overview.
- Revenue from subscriptions.
- Developer commission liabilities.
- Suspicious account activity.
- Recent administrative activity.

Dashboard statistics must come from trusted backend records.

## 13.2 Investor Management

Administrators should be able to:

- View registered investors.
- Search investors.
- Filter investor records.
- View investor profiles.
- View subscription history.
- View wallet and transaction records.
- View active and matured investments.
- View withdrawal history.
- Review KYC status.
- Suspend accounts where authorised.
- Review security activity.

Sensitive account actions must require appropriate permissions and create audit records.

## 13.3 Subscription Management

Administrators should be able to:

- Create or modify package configurations.
- Change subscription prices.
- Manage subscription availability.
- Configure subscription validity.
- Review active subscriptions.
- Review expired subscriptions.
- Review renewal records.
- View subscription revenue.

## 13.4 Investment Management

Administrators should be able to:

- View active investments.
- View matured investments.
- Search investments.
- Review investment duration.
- Review maturity dates.
- Review investor allocation.
- Review performance history.
- Monitor withdrawal eligibility.

## 13.5 Performance Management

Provide the complete daily performance submission, approval, history and correction workflow described earlier.

## 13.6 Deposit and Withdrawal Management

Administrators should be able to:

- View transactions.
- Review payment status.
- Reconcile provider transactions.
- Review withdrawal requests.
- Approve or reject eligible requests.
- Record payout completion.
- Investigate failed transactions.
- Review suspicious financial activity.

## 13.7 Developer Commission Settings

Provide controls for:

- SMART commission percentage.
- SMARTPRO commission percentage.
- Commission records.
- Commission reversals.
- Commission payout tracking.
- Commission reports.

Changes to commission rates must be audited.

## 13.8 Administrative Configuration

Provide a dedicated settings module for configurable platform rules, including:

- Subscription prices.
- Subscription validity.
- Package status.
- Investment duration options.
- Minimum investment amounts.
- Maximum investment amounts.
- Withdrawal limits.
- Saturday withdrawal window.
- Business timezone.
- Currency availability.
- KYC requirements.
- Security settings.
- Notification settings.
- Approval thresholds.

Only authorised roles should be able to change each setting.

---

# 14. ADMINISTRATIVE ROLES AND PERMISSIONS

The platform must implement Role-Based Access Control.

Suggested roles:

| Role | Main responsibility |
|---|---|
| Super Admin | Overall platform configuration and privileged operations |
| Finance Admin | Deposits, withdrawals, reconciliation and financial reports |
| Investment Manager | Daily performance entry and investment monitoring |
| Support Admin | Investor support and restricted account management |
| Compliance Officer | KYC review and compliance records |
| Developer | Technical monitoring and explicitly authorised developer configuration |

Permissions must be enforced on the backend.

Hiding an interface button is not sufficient authorization.

Support configurable permissions where appropriate.

Sensitive actions should support two-person approval, including:

- Large withdrawals.
- Manual financial adjustments.
- Performance corrections.
- Commission setting changes.
- Payment configuration changes.
- Privileged account permission changes.

---

# 15. SECURITY REQUIREMENTS

Security is a foundational requirement and must be implemented throughout the project.

No application can be guaranteed completely immune to attacks. The objective is defence in depth, secure development and continuous monitoring.

## 15.1 Backend Security

- All financial business logic runs server-side.
- All privileged operations require authorization.
- Firebase security rules must follow least privilege.
- No public access to sensitive Firestore collections.
- No unrestricted database access from client applications.
- All API inputs must be validated.
- All sensitive endpoints must use rate limiting.
- Prevent broken object-level authorization.
- Protect against injection and abuse.
- Use secure error handling.
- Maintain security logs.
- Separate development, staging and production environments.

## 15.2 Firebase Security

Use Firebase services appropriately:

- Firebase Authentication for identity management.
- Cloud Firestore for application data and transactional records.
- Cloud Functions or Cloud Run for trusted backend operations.
- Firebase Storage for controlled document storage.
- Firebase Cloud Messaging for notifications.
- Firebase App Check for supported application integrity verification.
- Google Cloud Secret Manager for sensitive API credentials.
- Google Cloud IAM for service-level permissions.
- Cloud Logging and monitoring for operational visibility.

Important rules:

1. Never expose service account credentials in Flutter.
2. Never embed payment-provider secret keys in the mobile application.
3. Do not allow clients to write financial balances directly.
4. Validate payment events on trusted server infrastructure.
5. Use restrictive Firestore Security Rules.
6. Test security rules using automated tests.
7. Use separate Firebase projects or isolated environments for development, staging and production.
8. Restrict administrative service account permissions.
9. Enable appropriate audit logging.
10. Encrypt and protect backups.

## 15.3 Investor Authentication Security

Provide:

- Email verification.
- Phone verification.
- Strong password policy.
- Passkeys using supported platform authentication.
- Optional authenticator-app MFA.
- Recovery codes.
- Secure session handling.
- Session revocation.
- New-device notifications.
- Login rate limiting.
- Suspicious login detection.
- Progressive account lockouts.
- Secure account recovery.

Biometric unlock should use the device's supported biometric authentication system.

The server must still verify the underlying authenticated session or cryptographic credential.

## 15.4 Administrative Authentication Security

Administrative accounts must receive stronger protection than normal investor accounts.

Require:

- Mandatory MFA.
- Preferably passkeys or hardware security keys.
- Authenticator-app fallback.
- Verified administrator email.
- Shorter privileged sessions.
- Fresh authentication for sensitive actions.
- Role-based authorization.
- Administrative audit logs.
- New-device alerts.
- Session revocation.
- Optional IP restrictions.
- Two-person approval for high-risk actions.

## 15.5 Mobile Application Security

Implement:

- Secure token storage using Android Keystore and iOS Keychain-backed storage.
- HTTPS/TLS communication.
- Secure application configuration.
- Production code obfuscation.
- No hardcoded secrets.
- Sensitive logging restrictions.
- Root/jailbreak risk detection.
- Application integrity checks where supported.
- Certificate pinning with safe rotation and backup pins where justified.
- Dependency vulnerability monitoring.
- Secure local caching.
- Protection against accidental exposure of sensitive screens.

Mobile-side protections must not replace backend authorization.

## 15.6 Payment Security

- Verify provider webhooks.
- Verify payment references.
- Verify expected amount and currency.
- Implement idempotency.
- Prevent duplicate deposits.
- Protect API credentials.
- Log payment events.
- Reconcile provider records.
- Implement payment reversal handling.
- Never trust client-reported payment success.

## 15.7 Financial Integrity

Implement an append-only financial ledger.

Never silently overwrite historical financial records.

Use properly recorded transactions, reversals and adjustments.

Every financial operation must be traceable.

Ensure that deposits, investments, profits, losses, withdrawals, subscriptions and developer commissions are represented by distinct financial transaction types.

## 15.8 Infrastructure Security

Consider:

- Web Application Firewall.
- DDoS protection.
- Rate limiting.
- Bot detection.
- Secure production networking.
- Private database access.
- Secrets management.
- Centralised logs.
- Security alerts.
- Backup protection.
- Disaster recovery.
- Incident response procedures.

## 15.9 Security Testing

Before launch:

- Test authentication.
- Test role-based authorization.
- Test Firestore security rules.
- Test payment verification.
- Test duplicate transaction handling.
- Test withdrawal restrictions.
- Test financial calculations.
- Test API abuse scenarios.
- Test mobile application security.
- Perform independent penetration testing.
- Test backup restoration.

Use OWASP ASVS, OWASP MASVS and OWASP API Security Top 10 as security reference standards.

---

# 16. FINANCIAL LEDGER AND TRANSACTION INTEGRITY

A dedicated financial ledger is mandatory.

The platform must not treat a wallet balance field as the only source of financial truth.

Every financial operation should produce a traceable ledger entry.

Suggested transaction types:

- Subscription Payment.
- Deposit.
- Investment Allocation.
- Investment Return.
- Investment Loss.
- Profit Withdrawal.
- Capital Withdrawal.
- Deposit Reversal.
- Withdrawal Reversal.
- Manual Adjustment.
- Developer Commission.
- Commission Reversal.
- Currency Conversion, if introduced.

Ledger entries must record:

- Unique transaction ID.
- Investor ID where applicable.
- Transaction type.
- Currency.
- Amount.
- Reference.
- Related investment or subscription.
- Transaction status.
- Creation timestamp.
- Initiating user or system process.
- Approval details where applicable.

Financial records must be protected against unauthorized modification and deletion.

Use server-side transactional operations to maintain consistency across wallet records, investment records and ledger entries.

Where possible, make financial transaction processing idempotent.

---

# 17. KYC AND COMPLIANCE

The platform should support an identity verification process.

Potential features:

- Personal information collection.
- Identity document submission.
- Document storage.
- KYC status.
- Manual or provider-assisted verification.
- Administrator review.
- Rejection reasons.
- Resubmission.
- KYC activity history.

Suggested statuses:

- Not Started.
- Pending.
- Under Review.
- Verified.
- Rejected.
- Expired.

KYC requirements, document types, data retention and verification procedures must be confirmed against the client's applicable regulatory obligations.

Sensitive identity documents must be stored securely and only accessible to authorised personnel.

The client must establish the legal and regulatory basis for operating the investment service, accepting investor funds and using the proposed payment provider before launch.

---

# 18. NOTIFICATION SYSTEM

The platform should support:

- Push notifications.
- Email notifications.
- SMS verification and alerts where required.
- In-app notifications.

Notification events should be generated by trusted backend processes.

Users should be able to manage non-essential notification preferences.

Security notifications and legally or operationally necessary transaction notifications must not be silently disabled where they are required.

---

# 19. TECHNICAL ARCHITECTURE

## 19.1 Primary Technology Stack

| Layer | Technology |
|---|---|
| Investor mobile application | Flutter / Dart |
| Android application | Flutter |
| iOS application | Flutter |
| Administrative application | Flutter Web, subject to validation |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| Backend operations | Firebase Cloud Functions / Cloud Run |
| File storage | Firebase Storage |
| Push notifications | Firebase Cloud Messaging |
| Application integrity | Firebase App Check |
| Secrets | Google Cloud Secret Manager |
| Permissions | Firebase Security Rules and backend authorization |
| Monitoring | Google Cloud Logging and monitoring |
| Payments | TransactPay, subject to verification |
| Charts | Flutter charting library |
| Version control | Git / GitHub |

## 19.2 Backend Architecture

The application must use a trusted backend layer for:

- Subscription activation.
- Subscription expiry calculation.
- Investment creation.
- Investment maturity.
- Daily performance processing.
- Profit and loss calculations.
- Wallet transactions.
- Payment verification.
- Withdrawal validation.
- Commission calculation.
- Financial ledger operations.
- Administrative permissions.
- Notifications.

Flutter applications must never directly perform privileged financial operations.

## 19.3 Firebase Database Structure

The final database design should be reviewed before implementation.

Potential logical collections include:

- users
- user_profiles
- user_security
- user_sessions
- admin_users
- admin_roles
- admin_permissions
- packages
- package_versions
- subscriptions
- subscription_payments
- wallets
- wallet_transactions
- deposits
- investments
- investment_performance
- performance_submissions
- performance_approvals
- withdrawals
- bank_accounts
- commissions
- commission_settings
- commission_payouts
- notifications
- kyc_records
- payment_events
- audit_logs
- platform_settings
- security_events

These are logical data domains, not an instruction to create every collection without reviewing the relationships and transactional requirements.

Financial data should be designed carefully to avoid inconsistent duplicate records.

---

# 20. USER EXPERIENCE AND DESIGN REQUIREMENTS

The application should have a polished, professional financial technology appearance.

It should communicate trust, transparency and reliability.

The interface should not resemble a gambling application.

Design priorities:

- Clean layouts.
- Professional financial dashboard.
- Clear investment information.
- Readable financial figures.
- Consistent typography.
- Intuitive navigation.
- Responsive layouts.
- Accessible contrast.
- Clear loading and error states.
- Appropriate confirmation dialogs.
- Clear distinction between available balances and invested capital.

The application must support:

- Android phones.
- iPhones.
- Different screen sizes.
- Different display densities.
- Tablet layouts where appropriate.
- Responsive administrative web layouts.

The application should use a consistent design system with reusable components.

Colours, typography, spacing, icons, buttons, forms, charts and cards should be centrally defined.

Avoid inconsistent screen-by-screen styling.

Do not invent a final brand identity or colour palette if official branding assets have not been supplied.

---

# 21. REPORTING AND ANALYTICS

The administrative dashboard should provide reports for:

- Registered investors.
- Active subscriptions.
- Expired subscriptions.
- Package sales.
- Subscription revenue.
- Deposits.
- Withdrawals.
- Active investment capital.
- Matured investments.
- Daily performance.
- Investor profit and loss.
- Developer commissions.
- Payment reconciliation.
- Failed transactions.
- Suspicious account activity.

Support date filtering, package filtering, currency filtering and relevant transaction statuses.

Financial reports should be generated from trusted records, not independently calculated figures in the Flutter client.

Exporting reports should be restricted to authorised roles.

---

# 22. AUDIT LOGGING

The platform must maintain an auditable history of important events.

Record:

- Investor registration.
- Authentication events.
- Password changes.
- Passkey changes.
- Account recovery.
- Subscription purchases.
- Subscription renewals.
- Deposits.
- Investments.
- Performance submissions.
- Performance approvals.
- Performance corrections.
- Withdrawals.
- Commission changes.
- Package changes.
- Admin permission changes.
- Account suspensions.
- Manual adjustments.

Each relevant record should include:

- Actor.
- Action.
- Target.
- Timestamp.
- Previous value where applicable.
- New value where applicable.
- Reason where required.
- Request or transaction reference.
- Relevant security context.

Audit records must be protected from ordinary users and administrators who do not have explicit audit-management authority.

---

# 23. SYSTEM RELIABILITY AND DISASTER RECOVERY

The system must be designed to handle:

- Temporary internet failures.
- Payment provider downtime.
- Duplicate payment notifications.
- Delayed webhooks.
- Failed background processes.
- Server errors.
- Database interruptions.
- Application crashes.
- Unexpected deployment failures.

Implement:

- Retry mechanisms with safe idempotency.
- Background task monitoring.
- Payment reconciliation.
- Backup scheduling.
- Backup restoration testing.
- Error monitoring.
- Service health monitoring.
- Deployment rollback procedures.
- Incident response procedures.

Financial operations must not be repeated simply because a client or server retries a request.

---

# 24. DEVELOPMENT PHASES

Development should proceed in controlled phases.

## Phase 1: Project Foundation

- Review project requirements.
- Confirm unresolved business rules.
- Establish Flutter project architecture.
- Establish Firebase environments.
- Configure authentication.
- Configure security rules.
- Establish design system.
- Establish backend structure.
- Establish version control and deployment workflow.

## Phase 2: Authentication and Investor Accounts

- Registration.
- Email verification.
- Phone verification.
- Login.
- Password reset.
- Passkeys.
- MFA.
- Recovery.
- Investor profile.
- Session management.

## Phase 3: Subscription System

- Package configuration.
- Package selection.
- Payment integration.
- Subscription activation.
- Subscription expiry.
- Subscription renewal.
- Subscription history.

## Phase 4: Wallet and Deposits

- Wallet interface.
- Currency handling.
- Payment initiation.
- Payment verification.
- Deposit history.
- Financial ledger.
- Payment reconciliation.

## Phase 5: Investment Management

- Investment creation.
- Duration restrictions.
- Investment allocation.
- Active investments.
- Investment history.
- Maturity management.

## Phase 6: Performance Management

- Daily performance entry.
- Performance approval.
- Performance history.
- Profit and loss calculations.
- Investor performance dashboards.

## Phase 7: Withdrawal Management

- Weekly profit withdrawal eligibility.
- Capital maturity withdrawals.
- Transaction authentication.
- Administrative approval.
- Payout tracking.
- Withdrawal notifications.

## Phase 8: Administrative Dashboard

- Admin authentication.
- Roles and permissions.
- Investor management.
- Package management.
- Financial management.
- Performance management.
- Commission management.
- Reports.
- Audit logs.
- Platform settings.

## Phase 9: Security and Testing

- Security testing.
- API testing.
- Firestore rules testing.
- Financial integrity testing.
- Payment testing.
- Mobile testing.
- Performance testing.
- Penetration testing.
- Backup restoration testing.

## Phase 10: Production Deployment

- Production Firebase configuration.
- Production secrets.
- Payment provider production credentials.
- Android release.
- iOS release.
- Administrative deployment.
- Monitoring.
- Final acceptance testing.

---

# 25. ACCEPTANCE CRITERIA

The platform must not be considered complete simply because its screens look finished.

The following conditions must be met.

### Authentication

- Users can register and verify their accounts.
- Users can securely log in.
- Passkeys and supported MFA methods work correctly.
- Account recovery is secure.
- Users can revoke active sessions.

### Subscription

- Investors can purchase packages.
- Payment verification works.
- Subscription validity is calculated correctly.
- Package prices are configurable.
- Expired subscriptions cannot create new investments.
- Existing financial records remain accessible.

### Investment

- Investors can fund and allocate capital.
- Investment durations respect remaining subscription validity.
- Invalid investment requests are rejected by the backend.
- Maturity dates are calculated correctly.
- Matured investments can be settled according to approved rules.

### Performance

- Authorised managers can submit daily performance.
- Approval controls work.
- Positive and negative results are supported.
- Investor profit and loss is calculated correctly.
- Performance history cannot be silently overwritten.

### Wallet and Payments

- Deposits are verified server-side.
- Duplicate payment events cannot credit accounts twice.
- NGN and USD records remain separate.
- Failed and reversed payments are handled correctly.
- All financial changes have corresponding ledger records.

### Withdrawals

- Saturday profit withdrawal restrictions work on the backend.
- Capital cannot be withdrawn prematurely under normal rules.
- Eligible matured capital can be withdrawn.
- Duplicate withdrawals are prevented.
- Withdrawal approvals and payout statuses are traceable.

### Administration

- Roles and permissions work.
- Sensitive actions require appropriate authorization.
- Administrative activity is recorded.
- Financial configuration changes are audited.
- High-risk actions can require a second approver.

### Security

- No payment secrets are exposed in Flutter.
- Unauthorized database access is prevented.
- Unauthorized API access is rejected.
- Firestore rules are tested.
- Production credentials are protected.
- Security monitoring and recovery procedures are operational.

---

# 26. UNRESOLVED REQUIREMENTS THAT MUST BE CONFIRMED

AI development agents must not invent answers to these questions.

They should record them as unresolved requirements and continue with non-dependent work.

## Business and financial rules

1. Are the initial package prices of ₦25,000 and ₦100,000 still correct?
2. Are SMART and SMARTPRO subscription prices available in USD as well as NGN?
3. Are the advertised return ranges still 10%–15% for SMART and 15%–30% for SMARTPRO?
4. What exact investment duration options will be enabled?
5. What is the minimum and maximum investment amount?
6. Is investment performance calculated using daily compounding?
7. What is the exact allocation methodology for investors?
8. How are trading losses allocated?
9. What is the policy for investments affected by subscription expiry?
10. Does early subscription renewal extend the existing expiry date?

## Payment rules

11. Is TransactPay the final payment provider?
12. Does it support the required NGN and USD payment and settlement arrangements?
13. Which payment methods will be enabled?
14. What are the provider's merchant restrictions for investment-related services?

## Withdrawal rules

15. What time does the Saturday withdrawal window open?
16. What time does it close?
17. Are profit withdrawals automatically paid or manually processed?
18. What withdrawal fees or minimum amounts apply?
19. What are the capital settlement rules when an investment matures with a trading loss?

## Commission rules

20. What percentage does the developer earn on SMART?
21. What percentage does the developer earn on SMARTPRO?
22. Is commission calculated on gross subscription payments or net receipts?
23. How and when are developer commissions paid?

## Compliance and operations

24. What KYC verification requirements apply?
25. Who legally holds and manages investor capital?
26. Who authorises actual payouts?
27. What regulatory and compliance arrangements govern the investment operation?
28. Who is responsible for reviewing and approving daily performance records?

These decisions must be documented before the affected financial workflows are finalised.

---

# 27. MANDATORY INSTRUCTIONS FOR AI DEVELOPMENT AGENTS

Every AI agent working on XperienceFx must follow these instructions.

1. Read this specification before making changes.
2. Understand the complete business model before implementing individual features.
3. Do not build an AI trading bot.
4. Do not implement trading algorithms.
5. Do not build MT5 execution infrastructure.
6. Do not assume live MT5 integration is required.
7. The existing trading team manages the AI bot and MT5 operation.
8. Administrators enter daily trading performance manually.
9. Both XFX SMART and XFX SMARTPRO use AI-powered automated trading.
10. Subscription validity and investment duration are separate concepts.
11. The default subscription validity is 12 months for both packages.
12. Package prices and configurable business settings must not be hardcoded.
13. Investment duration must never exceed remaining subscription validity.
14. The intended payment currencies are NGN and USD, not USDT.
15. Never trust financial values submitted by the Flutter client.
16. Never expose secret credentials in mobile application code.
17. Implement all financial calculations on trusted backend infrastructure.
18. Never silently overwrite financial records.
19. Every important financial operation must be auditable.
20. Security must be considered in every development phase.
21. Do not invent unresolved financial or legal requirements.
22. Do not implement placeholder payment success flows as real payment processing.
23. Do not claim trading performance is independently verified when it is manually entered.
24. Do not sacrifice backend security to make frontend development easier.
25. Do not consider a feature complete until its loading, success, failure, validation and security states are implemented.

## AI AGENT WORKFLOW

Before implementing a feature:

- Inspect the existing repository.
- Understand its architecture.
- Identify related modules.
- Review existing reusable components.
- Review backend dependencies.
- Identify security implications.
- Implement the feature without unnecessarily breaking existing functionality.

After implementing a feature:

- Test the relevant functionality.
- Test unauthorized access.
- Test invalid inputs.
- Test failure scenarios.
- Check for duplicate transactions where relevant.
- Document significant architectural decisions.
- Report completed work and remaining issues.

Do not rewrite the entire project just because a different architecture is preferred.

Prioritise maintainability, security, correctness and a reliable production-ready implementation.

---

# FINAL PRODUCT DEFINITION

XperienceFx is a cross-platform AI investment management application built primarily with Flutter and powered by Firebase backend infrastructure.

It provides a secure environment where investors can subscribe to XFX SMART or XFX SMARTPRO, fund their accounts, allocate investment capital, choose investment durations, monitor administrator-reported AI trading performance and request eligible withdrawals.

The existing AI trading bot and MT5 trading infrastructure are operated separately by the client's trading team.

XperienceFx provides the investor experience, financial management, subscription management, administrative controls, payment integration, performance calculations, withdrawal workflows, developer commission management and security infrastructure.

**The central principle of the product is financial accuracy, security, transparency and reliable investment account management.**