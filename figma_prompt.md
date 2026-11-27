# FIGMA MASTER DESIGN PROMPT: XPERIENCEFX

Design a complete, high-fidelity, production-ready UI/UX design for **XperienceFx**, a premium AI-powered investment management platform.

This is a complete product design assignment. Do not design only a landing page or a few sample screens. Design the entire investor mobile application and the complete administrative dashboard, including every major screen, secondary screen, form, bottom sheet, empty state, loading state, error state, confirmation state and navigation flow.

The result should be a coherent, professionally designed financial technology product that can be handed over to Flutter developers for implementation.

Do not simplify the scope by omitting screens.

# 1. PRODUCT UNDERSTANDING

XperienceFx is an AI-powered investment management platform offering two investment packages:

1. XFX SMART
2. XFX SMARTPRO

Both packages use AI-powered automated trading strategies with different risk profiles.

The existing AI trading bot and MT5 trading infrastructure are operated separately by the client's trading team.

XperienceFx is responsible for:
- Investor registration and authentication.
- Subscription purchases and renewals.
- Wallet funding and balance management.
- Investment creation and management.
- Investment duration selection.
- Displaying administrator-reported trading performance.
- Profit and loss presentation.
- Weekly profit withdrawal requests.
- Matured investment capital withdrawals.
- Investor account management.
- Administrative operations.
- Developer commission management.

Do not design an interface for manually executing trades, placing forex orders, viewing trading terminals or configuring an AI trading algorithm.

This is an investment management application, not a forex trading terminal.

# 2. VISUAL DIRECTION AND BRAND IDENTITY

The visual direction must communicate:

- Professionalism.
- Financial trust.
- Stability.
- Security.
- Transparency.
- Premium service.
- Simplicity.
- Sophistication.

The design must not look playful, gamified, childish or like a betting application.

Avoid excessive decorative elements.

## 2.1 Light Mode: Primary Design

Design the entire product in light mode first.

Use this initial colour direction:

| Design token | Colour |
|---|---|
| Main background | #FFFFFF |
| Secondary background | #F7F6F7 |
| Primary brand colour | Deep wine / burgundy |
| Suggested primary colour | #7B263F |
| Dark burgundy | #53172B |
| Primary text | #191619 |
| Secondary text | #777078 |
| Borders | #EAE6E9 |
| Success | Muted green |
| Warning | Muted amber |
| Error | Refined red |
| Disabled | Soft grey |

Use burgundy primarily for:
- Primary buttons.
- Active navigation.
- Selected tabs.
- Important actions.
- Selected investment options.
- Brand identity.
- Important highlights.

Do not make every component burgundy.

The main interface should remain predominantly white.

Use neutral grey backgrounds for secondary sections, cards and grouped information.

## 2.2 Dark Mode Preparation

Do not create the full dark-mode design yet.

However, organise the design system using semantic colour variables so that dark mode can be introduced later without redesigning every component.

The intended future dark-mode direction is:

- Main background: #121212.
- Secondary surfaces: slightly lighter dark neutrals.
- Primary text: white.
- Secondary text: muted grey.
- Brand accent: an accessible burgundy or lighter wine variation.

Do not use gradients in either theme.

## 2.3 Shadows

Avoid shadows as much as possible.

Use:
- Thin borders.
- Subtle background differences.
- Spacing.
- Clear visual hierarchy.

If a shadow is necessary, make it extremely subtle.

Do not use large floating shadows, glowing cards or exaggerated elevation.

## 2.4 Gradients

Do not use gradients anywhere.

No:
- Gradient backgrounds.
- Gradient buttons.
- Gradient cards.
- Gradient chart fills.
- Gradient decorative elements.

Use solid colours only.

## 2.5 Typography

Use a modern professional typeface such as Inter, Manrope or a similar clean sans-serif.

Typography should have a clear hierarchy.

Use:
- Strong page titles.
- Medium-weight section titles.
- Highly readable body text.
- Muted secondary descriptions.
- Clear financial figures.
- Consistent numerical formatting.

Financial figures should be easy to scan.

Avoid unnecessarily large headings that consume screen space.

# 3. DESIGN PRINCIPLES

Follow these principles throughout the product.

1. Consistent spacing and alignment.
2. Clear information hierarchy.
3. Professional financial dashboard layouts.
4. Minimal decoration.
5. Reusable components.
6. Consistent button dimensions.
7. Clear form labels and validation.
8. Appropriate empty states.
9. Clear loading and success states.
10. Accessible contrast.
11. Responsive layouts.
12. Consistent navigation patterns.

Avoid overcrowding screens with too many cards.

Use tables, compact lists, charts and structured information where appropriate.

Every screen should have a clear purpose.

Do not invent unnecessary features just to fill empty space.

# 4. GLOBAL FIGMA ORGANISATION

Organise the Figma project into clearly named pages.

Create these pages:

1. Brand and Design System.
2. Shared Components.
3. Investor App: Onboarding and Authentication.
4. Investor App: Dashboard and Navigation.
5. Investor App: Packages and Subscriptions.
6. Investor App: Wallet and Payments.
7. Investor App: Investments.
8. Investor App: Performance and Analytics.
9. Investor App: Withdrawals.
10. Investor App: Notifications and Profile.
11. Investor App: Security and Account Management.
12. Admin Dashboard: Overview.
13. Admin Dashboard: Investors and KYC.
14. Admin Dashboard: Packages and Subscriptions.
15. Admin Dashboard: Investments and Performance.
16. Admin Dashboard: Finance and Withdrawals.
17. Admin Dashboard: Developer Commissions.
18. Admin Dashboard: Security and Administration.
19. Admin Dashboard: Reports and Settings.
20. Complete User Flows and Prototypes.

Use Auto Layout, reusable components, component variants, variables and consistent naming conventions.

Create a proper design system rather than designing isolated screens.

# 5. MOBILE APPLICATION DESIGN

Design the investor application primarily for modern mobile devices.

Use a reference mobile frame around 390 × 844 pixels, while ensuring the design can adapt to smaller and larger phones.

Use responsive Auto Layout.

Respect iOS safe areas and Android system navigation.

The design must translate naturally into Flutter layouts.

# 6. SPLASH SCREEN

Design a refined launch screen.

Elements:
- XperienceFx logo.
- Brand name.
- Minimal loading indicator.
- Clean white background.
- Burgundy brand accent.

The screen should feel premium and simple.

Avoid decorative illustrations or excessive animation.

# 7. ONBOARDING

Create exactly three onboarding screens.

Each screen should use a professional visual composition, concise copy and a clear progression indicator.

## Onboarding 1: Invest with Intelligence

Headline:
"Invest with a Smarter Approach"

Description:
"Access AI-powered investment strategies designed to help you participate in managed investment opportunities."

Visual direction:
A refined abstract financial illustration showing structured investment growth and intelligent analytics.

## Onboarding 2: Stay Informed

Headline:
"Your Investments, Clearly Explained"

Description:
"Monitor your investment activity, review reported performance and understand your account from one place."

Visual direction:
A sophisticated dashboard illustration with financial figures and performance charts.

## Onboarding 3: Stay in Control

Headline:
"Your Account. Your Decisions."

Description:
"Manage your investments, track maturity dates and request eligible withdrawals with greater visibility."

Visual direction:
A minimal mobile financial interface illustration.

Navigation:
- Skip.
- Back.
- Continue.
- Get Started.

The final screen should navigate to authentication.

Keep the onboarding concise and professional.

Do not promise guaranteed returns or risk-free investments.

# 8. AUTHENTICATION AND ACCOUNT CREATION

Create every authentication screen.

## 8.1 Welcome Screen

Display:
- XperienceFx branding.
- Short introductory statement.
- Create Account button.
- Sign In button.
- Terms and Privacy links.

## 8.2 Registration Screen

Fields:
- First name.
- Last name.
- Email address.
- Phone number.
- Country.
- Password.
- Confirm password.

Include:
- Password visibility toggle.
- Password strength indicator.
- Terms acceptance checkbox.
- Create Account button.
- Existing account sign-in link.

## 8.3 Email Verification

Design:
- Verification instructions.
- Masked email address.
- Six-digit verification code input.
- Resend code.
- Change email address.

## 8.4 Phone Verification

Design:
- Country code selector.
- Phone number.
- OTP verification.
- Resend OTP.
- Change number.

## 8.5 Login

Fields:
- Email or phone number.
- Password.

Include:
- Forgot password.
- Remember device.
- Sign in.
- Continue with passkey.
- Optional biometric unlock on supported devices.
- Registration link.

## 8.6 Forgot Password

Screens:
- Enter registered email.
- Verification instructions.
- OTP verification.
- New password.
- Password confirmation.
- Reset success.

## 8.7 Passkey Setup

Design:
- Explanation of passkeys.
- Enable passkey action.
- Device authentication illustration.
- Success state.
- Skip option.

## 8.8 Additional Authentication

Design:
- Authenticator app setup.
- QR code setup screen.
- Manual setup key screen.
- Six-digit verification.
- Recovery codes screen.
- Recovery code confirmation.

Recovery codes must be presented as one-time backup credentials.

Do not create cryptocurrency-style recovery phrases.

# 9. INVESTOR APPLICATION NAVIGATION

Use a professional bottom navigation bar with five primary destinations:

1. Home.
2. Investments.
3. Wallet.
4. Activity.
5. Profile.

Use simple line icons and clear active states.

The navigation should remain consistent throughout the application.

Do not overcrowd the bottom navigation with secondary destinations.

# 10. INVESTOR HOME DASHBOARD

This is one of the most important screens.

Design a sophisticated financial dashboard.

Include:

## Header
- Greeting.
- Investor name.
- Profile avatar or initials.
- Notification icon.

## Subscription Overview
Show:
- Active package.
- Subscription status.
- Subscription expiry date.
- Remaining subscription validity.
- Renew subscription action.

## Financial Overview

Display:
- Total investment capital.
- Current investment equity.
- Available wallet balance.
- Reported profit or loss.
- Pending withdrawals.

Make it clear that available balance and invested capital are different.

## Investment Summary

Display:
- Number of active investments.
- Number of matured investments.
- Upcoming maturity.
- Investment duration.

## Performance Overview

Include:
- A clean line chart.
- Date-range selection.
- Daily and cumulative performance.
- Positive and negative values.
- Clear performance labels.

Do not use gradients in the chart.

Use a restrained chart palette.

## Quick Actions

Include:
- Deposit.
- Invest.
- Withdraw.
- View Performance.

## Recent Activity

Show a compact list of:
- Recent deposits.
- Investment activities.
- Performance updates.
- Withdrawals.
- Subscription payments.

Include a View All action.

# 11. PACKAGE SELECTION AND SUBSCRIPTIONS

Create all screens associated with the two packages.

## 11.1 Package Listing

Show two distinct package cards.

### XFX SMART

- Initial reference price: ₦25,000.
- Subscription validity: 12 months.
- Indicative monthly return: 10%–15%.
- Lower-risk classification relative to SMARTPRO.
- AI-powered automated trading.

### XFX SMARTPRO

- Initial reference price: ₦100,000.
- Subscription validity: 12 months.
- Indicative monthly return: 15%–30%.
- Higher-risk classification.
- AI-powered automated trading.

Important:
Prices and return ranges are configurable by administrators. Do not hardcode them into reusable components.

Include:
- Package comparison.
- Package details.
- Subscribe action.
- Terms and risk disclosure.

## 11.2 Package Details

Show:
- Package description.
- Subscription price.
- Subscription duration.
- Risk classification.
- Indicative performance range.
- Trading approach.
- Subscription benefits.
- Important risk disclosure.

## 11.3 Subscription Checkout

Show:
- Selected package.
- Price.
- Currency.
- Subscription validity.
- Payment method.
- Total payable.
- Terms confirmation.
- Pay Now button.

## 11.4 Payment Processing

Design:
- Payment initiation.
- Processing indicator.
- Payment pending.
- Payment successful.
- Payment failed.
- Retry payment.

## 11.5 Subscription Management

Show:
- Current package.
- Start date.
- Expiry date.
- Remaining validity.
- Subscription status.
- Renewal option.
- Subscription history.

## 11.6 Subscription Expiry

Design:
- Expiry reminder.
- Expired subscription screen.
- Renewal prompt.

Expired subscription users must retain access to their financial records and eligible withdrawal functions.

Do not design an expiry screen that blocks access to existing funds.

# 12. WALLET AND DEPOSIT SCREENS

## 12.1 Wallet Overview

Show:
- Available NGN balance.
- Available USD balance.
- Allocated investment capital.
- Pending deposits.
- Pending withdrawals.
- Recent wallet transactions.

Clearly separate currencies.

Do not display a combined NGN and USD balance as though they were interchangeable.

## 12.2 Deposit Flow

Create:
1. Select currency.
2. Enter amount.
3. Select payment method.
4. Review deposit.
5. Payment processing.
6. Deposit success.
7. Deposit failure.

## 12.3 Payment Methods

Design a clean payment method selection interface.

Potential methods should only appear if enabled by the actual payment provider.

## 12.4 Deposit Details

Show:
- Transaction reference.
- Amount.
- Currency.
- Payment provider.
- Date.
- Status.
- Receipt information.

## 12.5 Wallet Transaction History

Include:
- All transactions.
- Deposits.
- Investment allocations.
- Investment returns.
- Withdrawals.
- Adjustments.

Provide filters by:
- Date.
- Transaction type.
- Currency.
- Status.

## 12.6 Transaction Details

Create a dedicated transaction details screen.

Show:
- Reference.
- Amount.
- Transaction type.
- Currency.
- Date and time.
- Status.
- Related investment or subscription.
- Description.

# 13. INVESTMENT SCREENS

## 13.1 Investments Overview

Display:
- Active investments.
- Matured investments.
- Total allocated capital.
- Current investment equity.
- Reported profit or loss.

Use clear tabs or segmented controls:
- Active.
- Matured.
- History.

## 13.2 Create Investment

Create a multi-step investment flow.

Step 1: Select package.

Step 2: Enter investment amount.

Step 3: Select investment duration.

Step 4: Review investment details.

Step 5: Confirm investment.

The duration selector must dynamically respect remaining subscription validity.

Example:

If an investor has 10 months remaining, the interface must not allow a 12-month investment.

Show:
- Available subscription validity.
- Available investment durations.
- Estimated maturity date.
- Investment amount.
- Applicable risk disclosure.

Do not invent expected or guaranteed profits.

## 13.3 Investment Details

Display:
- Investment reference.
- Package.
- Initial capital.
- Current investment equity.
- Reported profit or loss.
- Start date.
- Maturity date.
- Remaining duration.
- Investment status.

Include:
- Performance chart.
- Daily performance history.
- Transaction history.
- Withdrawal eligibility.
- Reinvestment action when eligible.

## 13.4 Investment Maturity

Design:
- Upcoming maturity notification.
- Maturity reached state.
- Capital settlement details.
- Available withdrawal amount.
- Reinvestment action, if subscription is active.

# 14. PERFORMANCE AND ANALYTICS

Create a dedicated performance section.

## 14.1 Performance Overview

Display:
- Total reported profit or loss.
- Current investment equity.
- Daily performance.
- Monthly performance.
- Historical performance chart.

## 14.2 Performance History

Include:
- Trading date.
- Package.
- Daily percentage.
- Positive or negative result.
- Applicable investment.

## 14.3 Performance Details

Show:
- Trading date.
- Reported percentage.
- Investment impact.
- Relevant notes where available.
- Record status.

Clearly label performance as administrator-reported unless independently verified through a future integration.

Do not imply that the application directly receives live MT5 trading data.

# 15. WITHDRAWAL SCREENS

Create the complete withdrawal experience.

## 15.1 Withdrawal Overview

Display:
- Eligible profit.
- Eligible matured capital.
- Pending withdrawal requests.
- Completed withdrawals.

## 15.2 Withdrawal Type Selection

Options:
- Withdraw Eligible Profit.
- Withdraw Matured Capital.

## 15.3 Profit Withdrawal

Show:
- Available eligible profit.
- Saturday withdrawal availability.
- Current withdrawal window status.
- Amount entry.
- Withdrawal destination.
- Transaction PIN.
- Confirmation.

When the withdrawal window is closed, display an informative disabled state and the next eligible window.

Do not rely on the mobile device clock.

## 15.4 Capital Withdrawal

Show:
- Matured investment.
- Eligible remaining capital.
- Available amount.
- Withdrawal destination.
- Transaction authentication.
- Confirmation.

## 15.5 Bank Account Management

Create:
- Add bank account.
- Select bank.
- Account number.
- Account name verification state.
- Save bank account.
- Default payout account.
- Edit or remove account with additional authentication.

## 15.6 Withdrawal Status

Create dedicated states for:
- Requested.
- Under Review.
- Approved.
- Processing.
- Paid.
- Rejected.
- Failed.
- Cancelled.

## 15.7 Withdrawal History

Show:
- Amount.
- Withdrawal type.
- Date.
- Destination.
- Status.
- Transaction reference.

## 15.8 Withdrawal Details

Include the full transaction breakdown and approval history where visible to the investor.

# 16. ACTIVITY AND NOTIFICATIONS

## 16.1 Activity Screen

Display a chronological activity feed.

Include:
- Subscription events.
- Deposits.
- Investments.
- Performance updates.
- Withdrawals.
- Security events.

Use category filters.

## 16.2 Notification Centre

Design:
- All notifications.
- Unread notifications.
- Financial notifications.
- Investment notifications.
- Security notifications.

Include mark-as-read and mark-all-as-read.

## 16.3 Notification Details

Provide a clear detail screen for important notifications.

# 17. PROFILE AND SETTINGS

## 17.1 Profile Overview

Display:
- Name.
- Email.
- Phone.
- Account ID.
- KYC status.
- Account creation date.

## 17.2 Personal Information

Create:
- View profile.
- Edit personal information.
- Change email.
- Change phone number.
- Update address.

## 17.3 Security Centre

This should be a dedicated, well-designed screen.

Include:
- Change password.
- Enable or disable authenticator MFA.
- Manage passkeys.
- Recovery codes.
- Transaction PIN.
- Active sessions.
- Trusted devices.
- Recent security activity.
- Sign out of other devices.
- Account protection settings.

## 17.4 KYC

Create:
- KYC introduction.
- Personal information.
- Identity document selection.
- Document upload.
- Submission review.
- Verification pending.
- Verified.
- Rejected.
- Resubmission.

## 17.5 Account Settings

Include:
- Notification preferences.
- Language preferences if supported.
- Privacy settings.
- Terms and conditions.
- Privacy policy.
- Risk disclosure.
- Help and support.
- Contact support.
- Logout.
- Account closure request.

# 18. BOTTOM SHEET DESIGN SYSTEM

A major requirement is that the application should avoid conventional pop-up dialogs.

Use bottom sheets for secondary interactions.

Bottom sheets must be visually consistent.

Create reusable bottom sheet components and variants.

Design these bottom sheets:

1. Currency selection.
2. Payment method selection.
3. Investment package selection.
4. Investment duration selection.
5. Withdrawal type selection.
6. Bank selection.
7. Transaction confirmation.
8. Transaction PIN entry.
9. Authentication verification.
10. Date-range selection.
11. Transaction filters.
12. Performance filters.
13. Notification filters.
14. Investment actions.
15. Withdrawal actions.
16. Session management actions.
17. Device management actions.
18. Logout confirmation.
19. Account suspension confirmation.
20. Error explanation.
21. Payment failure information.
22. Subscription renewal confirmation.
23. Security setting confirmation.
24. Document upload options.
25. Support options.

Bottom sheet behaviour:

- Use rounded top corners.
- Use a subtle drag handle.
- Use consistent horizontal padding.
- Use clear titles.
- Provide concise descriptions.
- Use clear primary and secondary actions.
- Support scrollable content.
- Respect safe areas.
- Avoid excessive height when content is short.

Use a full-height page for complex workflows rather than forcing an entire multi-step process into one bottom sheet.

Critical financial actions must have a dedicated review screen or a sufficiently clear confirmation step.

Do not use conventional centre-screen pop-up dialogs.

Use inline error messages, bottom sheets or dedicated pages for validation and feedback.

# 19. ADMINISTRATIVE DASHBOARD

Create a complete, separate administrative dashboard for XperienceFx.

This is not the investor mobile interface enlarged to desktop.

It should be a professional financial operations dashboard.

Design primarily for desktop using a reference frame around 1440 × 1000 pixels.

Also design responsive tablet and mobile layouts.

The dashboard should have:

- Persistent left sidebar.
- Top navigation bar.
- Main content area.
- Page titles.
- Breadcrumbs where useful.
- Notification access.
- Admin profile menu.
- Global search where appropriate.

Use the same white and burgundy brand identity.

Keep tables clean, structured and readable.

Avoid excessive cards and decorative graphics.

# 20. ADMIN AUTHENTICATION

Create:

1. Admin login.
2. Admin passkey authentication.
3. MFA verification.
4. Authenticator setup.
5. Recovery code verification.
6. New device verification.
7. Session expired.
8. Access denied.
9. Admin password recovery.

Administrative authentication must be visually distinct from investor login.

# 21. ADMIN SIDEBAR NAVIGATION

Organise the administrative dashboard into the following groups.

**Overview**
- Dashboard.

**Investor Management**
- Investors.
- KYC Verification.
- Account Activity.

**Packages and Subscriptions**
- Investment Packages.
- Subscription Management.
- Subscription Payments.

**Investment Operations**
- Investments.
- Daily Performance.
- Performance Approvals.
- Investment History.

**Financial Operations**
- Deposits.
- Wallet Transactions.
- Withdrawals.
- Payment Reconciliation.

**Developer Commissions**
- Commission Settings.
- Commission Earnings.
- Commission Payouts.

**Reports**
- Financial Reports.
- Investment Reports.
- Subscription Reports.
- Performance Reports.
- Security Reports.

**Administration**
- Admin Users.
- Roles and Permissions.
- Audit Logs.
- Security Monitoring.
- Platform Settings.

# 22. ADMIN DASHBOARD OVERVIEW

Create a professional overview page showing:

- Total registered investors.
- Active subscribers.
- Expired subscriptions.
- XFX SMART subscribers.
- XFX SMARTPRO subscribers.
- Total verified deposits.
- Active investment capital.
- Pending withdrawals.
- Completed withdrawals.
- Subscription revenue.
- Developer commission liability.
- Latest reported trading performance.
- Recent transactions.
- Recent administrative activities.
- Security alerts.

Include useful date filters.

Do not present fictional financial data as real operational figures.

Use clearly identifiable sample data for the prototype.

# 23. ADMIN INVESTOR MANAGEMENT

## Investor List

Create a searchable, filterable table.

Columns:
- Investor ID.
- Investor name.
- Email.
- Phone.
- Active package.
- Subscription status.
- KYC status.
- Registration date.
- Account status.
- Actions.

## Investor Details

Create a complete investor profile with tabs:

- Overview.
- Personal Information.
- Subscription History.
- Wallet.
- Investments.
- Performance.
- Deposits.
- Withdrawals.
- KYC.
- Security Activity.
- Audit History.

Include authorised actions such as:
- Suspend account.
- Reactivate account.
- Review KYC.
- View transactions.
- Review investment records.

Do not expose sensitive data to roles without permission.

# 24. ADMIN KYC MANAGEMENT

Create:
- KYC overview.
- Pending verification list.
- Document review screen.
- Investor identity details.
- Document preview.
- Approve verification.
- Reject verification.
- Rejection reason.
- KYC history.

# 25. ADMIN PACKAGE MANAGEMENT

Create:
- Package overview.
- XFX SMART details.
- XFX SMARTPRO details.
- Edit package.
- Change subscription price.
- Change subscription validity.
- Change indicative return range.
- Change risk classification.
- Enable or disable package.
- Configure available investment durations.
- Package change history.

Use dedicated forms with validation.

Important changes should require confirmation and be recorded in the audit log.

# 26. ADMIN SUBSCRIPTION MANAGEMENT

Create:
- Subscription overview.
- Active subscriptions.
- Expired subscriptions.
- Upcoming expirations.
- Renewal history.
- Subscription payment history.
- Subscription details.

Include filters for package, date, currency and status.

# 27. ADMIN INVESTMENT MANAGEMENT

Create:
- Investment overview.
- Active investments.
- Matured investments.
- Investment history.
- Investment details.
- Investor allocation details.
- Maturity calendar.
- Investment status history.

Display investment equity and capital separately.

# 28. ADMIN DAILY PERFORMANCE MANAGEMENT

This is an important administrative module.

Create:

## Performance Overview
- Current trading date.
- SMART performance.
- SMARTPRO performance.
- Pending submissions.
- Approved submissions.
- Historical performance.

## Add Performance

Form fields:
- Package or strategy.
- Trading date.
- Daily percentage return.
- Performance note.
- Supporting document or evidence.

Support negative percentages.

## Performance Review

Show:
- Submitted value.
- Submitted by.
- Submission timestamp.
- Supporting evidence.
- Approval status.
- Approve.
- Reject.
- Request correction.

## Performance History

Show:
- Date.
- Package.
- Daily percentage.
- Submission status.
- Submitted by.
- Approved by.
- Last modification.

Create a dedicated revision history.

Do not permit silent editing of approved financial performance records.

# 29. ADMIN FINANCIAL MANAGEMENT

## Deposits

Create:
- Deposit overview.
- Deposit table.
- Deposit details.
- Failed deposits.
- Pending deposits.
- Provider transaction reference.
- Reconciliation status.

## Wallet Transactions

Create:
- Transaction overview.
- Transaction history.
- Transaction details.
- Ledger entry details.
- Reversal history.
- Manual adjustment request.

## Withdrawals

Create:
- Withdrawal overview.
- Pending requests.
- Under-review requests.
- Approved requests.
- Processing payouts.
- Completed payouts.
- Failed withdrawals.
- Withdrawal details.
- Approval workflow.
- Rejection reasons.
- Payout confirmation.

Include a clear distinction between approval and actual payout completion.

## Payment Reconciliation

Create:
- Payment provider overview.
- Provider transaction records.
- Platform transaction records.
- Matched transactions.
- Unmatched transactions.
- Discrepancies.
- Reconciliation history.

# 30. ADMIN DEVELOPER COMMISSION MANAGEMENT

Create a dedicated section.

## Commission Settings

Show:
- SMART commission percentage.
- SMARTPRO commission percentage.
- Commission calculation basis.
- Effective date.
- Change history.

## Commission Dashboard

Display:
- Total earned.
- Pending commission.
- Approved commission.
- Paid commission.
- Outstanding commission liability.

## Commission Transactions

Table columns:
- Reference.
- Package.
- Subscription transaction.
- Subscription amount.
- Commission percentage.
- Commission amount.
- Status.
- Date.

## Commission Payouts

Create:
- Payout requests.
- Approved payouts.
- Completed payouts.
- Payout history.
- Payout details.

Commission records must remain separate from investor financial records.

# 31. ADMIN ROLES AND PERMISSIONS

Create:
- Admin users.
- Admin profile.
- Create administrator.
- Edit administrator.
- Role management.
- Permission management.
- Permission assignment.
- Admin activity.
- Account suspension.

Suggested roles:

- Super Admin.
- Finance Admin.
- Investment Manager.
- Support Admin.
- Compliance Officer.
- Developer.

Show permissions in an organised matrix.

Make the permission structure understandable and easy to review.

# 32. ADMIN SECURITY CENTRE

Create:

- Security overview.
- Recent login activity.
- Failed login attempts.
- Active administrator sessions.
- Suspicious activity.
- Device history.
- Security alerts.
- API credential status overview without exposing secret values.
- Security configuration.
- Admin audit logs.
- Emergency account suspension controls.

Never design a screen that displays full payment-provider secret keys.

Sensitive actions should use additional authentication and, where required, second-person approval.

# 33. ADMIN REPORTING

Create professional reporting interfaces for:

- Investors.
- Subscriptions.
- Subscription revenue.
- Deposits.
- Withdrawals.
- Investment capital.
- Daily performance.
- Investor profit and loss.
- Developer commissions.
- Payment reconciliation.
- Security incidents.

Provide:
- Date filters.
- Package filters.
- Currency filters.
- Status filters.
- Export options for authorised roles.
- Summary statistics.
- Tables and appropriate charts.

# 34. ADMIN PLATFORM SETTINGS

Create organised settings pages.

Sections:

**General**
- Platform name.
- Branding.
- Contact information.
- Business timezone.

**Packages**
- Package pricing.
- Package availability.
- Subscription validity.
- Indicative returns.
- Risk labels.

**Investments**
- Available durations.
- Minimum investment.
- Maximum investment.
- Investment rules.

**Withdrawals**
- Saturday withdrawal window.
- Timezone.
- Minimum withdrawal.
- Maximum withdrawal.
- Approval thresholds.

**Payments**
- Enabled currencies.
- Enabled providers.
- Payment methods.
- Provider connection status.

**Security**
- Authentication policies.
- Session settings.
- Admin MFA requirements.
- Account lockout policies.
- Security alerts.

**Notifications**
- Email templates.
- Push notification settings.
- SMS settings.

**Compliance**
- KYC configuration.
- Required documents.
- Verification policies.

# 35. EMPTY, LOADING, ERROR AND SUCCESS STATES

Do not design only ideal states.

Every major module must have:

- Loading state.
- Empty state.
- No search results.
- Network error.
- Server error.
- Permission denied.
- Validation error.
- Successful submission.
- Pending transaction.
- Failed transaction.
- Retry action.

Examples:

- No active investments.
- No wallet transactions.
- No notifications.
- No withdrawal history.
- No pending KYC submissions.
- No performance data.
- No commission transactions.

Empty states should be helpful and concise.

Avoid cartoon illustrations.

Use simple icons and professional descriptions.

# 36. INTERACTION AND PROTOTYPE REQUIREMENTS

Create connected Figma prototypes for the major user journeys.

At minimum, connect the following flows:

## Investor Flow A: Registration

Splash → Onboarding → Welcome → Registration → Email Verification → Phone Verification → Security Setup → Dashboard.

## Investor Flow B: Subscription

Dashboard → Packages → Package Details → Checkout → Payment → Success → Active Subscription.

## Investor Flow C: Deposit

Wallet → Deposit → Currency Selection → Amount → Payment Method → Payment → Success → Updated Wallet.

## Investor Flow D: Investment

Dashboard → Invest → Package → Amount → Duration → Review → Confirmation → Active Investment.

## Investor Flow E: Performance

Dashboard → Performance → Performance History → Performance Details → Investment Details.

## Investor Flow F: Profit Withdrawal

Wallet → Withdraw → Profit Withdrawal → Eligibility Check → Amount → Destination → Transaction Authentication → Confirmation → Withdrawal Status.

## Investor Flow G: Capital Withdrawal

Investments → Matured Investment → Withdraw Capital → Review → Authentication → Confirmation → Withdrawal Status.

## Investor Flow H: Security Management

Profile → Security Centre → Passkeys / MFA / Sessions / Recovery Codes.

## Admin Flow A: Performance Management

Admin Login → Dashboard → Daily Performance → Add Performance → Review → Submit → Approval → Published Performance.

## Admin Flow B: Withdrawal Management

Admin Dashboard → Withdrawals → Pending Requests → Withdrawal Details → Review → Approve or Reject → Payout Processing → Completion.

## Admin Flow C: Package Management

Admin Dashboard → Packages → Edit Package → Update Pricing or Configuration → Review Changes → Confirm.

## Admin Flow D: Developer Commissions

Admin Dashboard → Developer Commissions → Commission Settings → Update Rates → Confirm → Commission Overview.

## Admin Flow E: Investor Management

Admin Dashboard → Investors → Investor Details → Account History → Relevant Administrative Action.

Make the prototype functional enough to demonstrate the complete experience.

# 37. BOTTOM SHEET AND NAVIGATION CONSISTENCY

All bottom sheets should use consistent:
- Corner radius.
- Padding.
- Typography.
- Drag handle.
- Button styling.
- Background.
- Dismiss behaviour.

Use bottom sheets for quick selections and lightweight actions.

Use full screens for complex tasks and detailed workflows.

Avoid conventional centre-screen modal pop-ups.

Use inline form validation rather than opening unnecessary pop-ups.

For destructive or financially sensitive actions, use an explicit review and confirmation experience.

# 38. DESIGN QUALITY REQUIREMENTS

The final design must feel like a real premium financial application.

Do not produce:
- Generic AI-generated dashboard layouts.
- Excessive rounded cards.
- Oversized empty spaces.
- Random icon styles.
- Inconsistent typography.
- Too many accent colours.
- Gradient effects.
- Heavy shadows.
- Gambling-style visual elements.
- Unnecessary illustrations.
- Cluttered financial dashboards.
- Inconsistent navigation.
- Incomplete secondary screens.

Pay particular attention to the design of:
- Financial dashboard.
- Investment details.
- Performance charts.
- Wallet.
- Withdrawal flow.
- Admin financial tables.
- Daily performance management.
- Commission dashboard.
- Security centre.

These screens should receive the highest design attention.

# 39. FINAL DELIVERABLE

Deliver a complete Figma design file containing:

1. Full brand and design system.
2. Reusable component library.
3. Complete investor mobile application.
4. Complete onboarding and authentication.
5. All investor dashboard screens.
6. All subscription screens.
7. All wallet and payment screens.
8. All investment screens.
9. All performance screens.
10. All withdrawal screens.
11. All profile and security screens.
12. Complete administrative dashboard.
13. All admin management screens.
14. All financial management screens.
15. All commission screens.
16. All settings screens.
17. All required bottom sheets.
18. Empty, loading, success and error states.
19. Connected interactive prototypes.
20. Responsive mobile, tablet and desktop layouts where applicable.

Organise the file professionally with clear page names, component names, variants and design tokens.

The output should be detailed enough for a Flutter development team to implement without having to guess how important screens or interactions should work.

**Final instruction: Design the complete XperienceFx product, not just its appearance. Every screen must reflect the actual business rules, subscription model, investment duration restrictions, financial workflows, security requirements and administrative responsibilities described in this specification.**