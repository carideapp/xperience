# PRODUCTION IMPLEMENTATION RULES

These rules are mandatory for every agent, sub-agent, and development task in this project. They apply to the entire application, including the Flutter mobile app, Firebase backend, Cloud Functions, payment integration, admin dashboard, and all future features.

**Production readiness, data integrity, security, and reliability take priority over visual completeness or implementation speed.**

No agent is permitted to ignore or override these rules for convenience.

## 1. ZERO HARDCODED DATA

This is one of the strictest rules in the project.

- Never implement hardcoded financial values, balances, profits, losses, statistics, percentages, subscription prices, investment amounts, transaction records, user information, or performance figures.
- Never copy sample values from Figma designs and present them as real application data.
- Never create fake users, fake transactions, fake investment records, fake dashboard statistics, or simulated account balances.
- Never use hardcoded values as temporary fallbacks when Firestore returns empty data or an error.
- Never fabricate data to make a screen appear complete.
- Never use locally generated sample data as a substitute for production backend data.

Figma is strictly a visual design reference. Its content is not an authoritative source of application data.

For example:
- If Figma displays ₦1,500,000 as a wallet balance, do not implement that amount. Retrieve the authenticated user's actual balance from Firestore.
- If Figma displays 'Sample account · All figures are illustrative', do not implement that text ui.
- if Figma displays 'Admin', 'Administrator' or any text that reveal backend, do not implement those text ui.
- If Figma displays a 15% return, retrieve the applicable configured rate from the backend.
- If Figma displays a subscription price of ₦25,000, retrieve the current price from the admin-managed configuration.
- If Figma displays transaction history, retrieve the actual transaction records belonging to the authenticated user.

**Never mistake design content for production data.**

### Static Interface Content vs. Configurable Business Content

This rule does **not** prohibit legitimate static interface content. Agents must clearly distinguish between the two:

- **Legitimate static interface content (allowed in UI code / localisation resources):** Structural UI labels such as button labels (e.g., "Sign In", "Continue", "Deposit", "Withdraw"), navigation labels, static screen headings, form field labels, validation prompts, and honest empty/loading/error/unavailable state messages.
- **Configurable business and user content (never hardcode — must come from the backend):** Subscription prices, subscription validity periods, indicative return ranges, investment duration options, minimum/maximum limits, withdrawal windows, fees, package descriptions/terms that admins manage, account balances, profits/losses, transactions, user profile data, and performance metrics.

## 2. MISSING DATA AND UNCONFIGURED FEATURES

When production data does not exist, is unavailable, or has not yet been configured, the application must communicate that honestly.

Examples of acceptable states:
- "Not configured yet"
- "Price currently unavailable"
- "No transactions yet"
- "No investment records found"
- "Performance data is not available"
- "This feature is currently unavailable"
- "Unable to retrieve your account information. Please try again."

The exact message should reflect the actual situation.

Mandatory behaviour:

1. If a required configuration does not exist in Firestore, display an appropriate unavailable or not-configured state.
2. If a feature depends on admin configuration that has not yet been implemented, do not invent a temporary configuration.
3. If a subscription price has not been configured, do not display an assumed price.
4. If investment return information has not been configured, do not display an assumed percentage.
5. If a backend request fails, do not replace the failed response with fake data.
6. If a value is genuinely zero, display zero. Do not confuse zero with missing data.
7. If data is still loading, display a proper loading state instead of a fabricated value.
8. If a record does not exist, display an appropriate empty state.

Do not use fallback values that could be mistaken for real financial information.

For optional UI elements, use a properly designed empty or unavailable state. For critical information, disable the dependent action until valid data becomes available.

## 3. FIRESTORE MUST BE THE SOURCE OF TRUTH

All production application data must come from the appropriate backend source.

- Use Firebase Authentication for identity and authentication state.
- Use Cloud Firestore for application records and configurations.
- Use Cloud Functions or another approved secure server-side component for privileged operations and financial calculations.
- Use Firebase Storage for files where appropriate.
- Use server-generated timestamps for authoritative financial and operational events.

The Flutter application must never independently determine authoritative financial information.

Never trust values supplied by the client for:
- Account balances.
- Deposits.
- Withdrawals.
- Investment capital.
- Investment returns.
- Profit and loss.
- Subscription prices.
- Subscription validity.
- Investment duration eligibility.
- Package configuration.
- Commission calculations.
- Payment confirmation.
- User roles and permissions.

All sensitive calculations and financial state transitions must be validated and performed server-side.

## 4. ADMIN-MANAGED CONFIGURATION

Some application features depend on configurations that will be managed through the admin dashboard.

The mobile application must be architected to retrieve these configurations dynamically.

Examples include:
- XFX SMART subscription price.
- XFX SMARTPRO subscription price.
- Subscription validity.
- Indicative return ranges.
- Available investment durations.
- Investment eligibility rules.
- Withdrawal rules and permitted withdrawal windows.
- Applicable fees and charges.
- Other platform-wide settings.

Do not hardcode these values anywhere in the mobile application.

If the admin dashboard has not yet been implemented or a configuration has not yet been saved, the mobile application must still handle the situation correctly.

For example, if an investor opens the subscription page before the administrator configures the SMART subscription price, display "Price not configured" and prevent the user from proceeding with a purchase.

Do not invent temporary values to keep the workflow moving.

Configuration changes must be retrieved from the backend, validated, and applied according to the relevant business rules.

Where historical transactions or subscriptions depend on previously configured values, preserve the original applicable terms. An administrator changing a current configuration must not silently rewrite historical financial records.

## 5. FIGMA IMPLEMENTATION RULES

Figma designs define the intended visual appearance and user experience. They do not define production application data or backend behaviour.

When implementing any Figma screen:

- Preserve the intended layout, spacing, typography, colours, component hierarchy, and interaction patterns as closely as possible.
- Replace all sample financial values with actual backend data.
- Replace sample statistics with actual calculated or retrieved values.
- Replace sample transaction records with real Firestore records.
- Replace sample user information with authenticated user information.
- Replace sample charts with real data.
- Design proper loading, empty, unavailable, and error states.
- Do not leave fake content visible simply because it appears in the reference design.

If a Figma screen contains ten transaction records but the user has no transactions, implement the proper empty state rather than reproducing those ten records.

If a chart has no real data, show a meaningful empty state instead of generating artificial chart values.

**The objective is to reproduce the design, not reproduce its fake data.**

Figma is strictly a visual reference and never permission to hardcode colours, typography, spacing, dimensions, or duplicate component styling inside individual screens. Every Figma-to-Flutter implementation must follow the centralised design system rules in Section 6.

## 6. CENTRALISED DESIGN SYSTEM AND UI CONSISTENCY

Every UI agent, sub-agent, and developer **must** use the project's centralised, shared design system for **every screen and component** across the Flutter mobile app and administrative dashboard. Independently hardcoding visual styling inside individual screens or widgets is strictly prohibited.

Mandatory requirements:

1. **Colours:** Always use centralised app colours and theme definitions (e.g., `Theme.of(context).colorScheme`, semantic theme extensions, and shared colour tokens). Never hardcode `Color(...)`, hex values, `Colors.*`, text colours, background colours, border colours, button colours, or any other colour inside individual screens or feature widgets.
2. **Typography:** Always use the shared app typography system (e.g., `Theme.of(context).textTheme` and centralised text style tokens). Font family, font size, font weight, line height, letter spacing, and text styles must come from centralised typography definitions. Never hardcode `TextStyle(...)` properties inside individual screens.
3. **Spacing and Dimensions:** Always use shared spacing, radius, border, and sizing tokens for padding, margins, gaps, widths, heights, icon sizes, component dimensions, and responsive breakpoints wherever applicable. Avoid arbitrary magic numbers in layout code.
4. **Shared Components:** Always use shared reusable components — including buttons, text inputs, cards, app bars, navigation bars/sidebars, bottom sheets, badges, dividers, and state views (loading, empty, error) — instead of independently styling duplicate widgets per screen.
5. **Themes (Light and Dark):** All screens and components must consistently consume the centralised light and dark themes through semantic tokens. No individual agent may create a separate `ThemeData`, define screen-local themes, or override shared design tokens without explicit approval.
6. **Cross-Agent & Figma Consistency:** Every UI agent must follow these rules without exception, including when translating Figma designs into Flutter code. Figma is a visual reference, never permission to hardcode visual styling or bypass shared components.
7. **Missing Design Tokens or Components:** If a required colour, typography style, spacing/sizing token, or reusable component variant does not yet exist, extend the shared design system first and then consume it in the screen. Never invent one-off local styling values as a shortcut.

## 7. PRODUCTION-READY SCREEN REQUIREMENTS

Every screen must be fully implemented and production-ready.

A screen is not complete merely because it looks correct.

Every applicable screen must include:

- Strict adherence to the centralised design system (shared colours, typography, spacing/dimensions, reusable components, and light/dark themes).
- Real backend data integration.
- Correct authentication and authorization checks.
- Loading states.
- Empty states.
- Error states.
- Unavailable and unconfigured states.
- Input validation.
- Appropriate success feedback.
- Appropriate failure feedback.
- Responsive layouts.
- Correct navigation behaviour.
- Protection against repeated submissions.
- Proper handling of network interruptions.
- Accessibility considerations.
- Proper handling of unexpected backend responses.

All buttons, links, menus, forms, and interactive elements must perform their intended actions.

Never leave a button that appears functional but does nothing.

Never implement decorative functionality that is presented as a working production feature.

If a feature cannot yet be connected because a required backend service or configuration is unavailable, communicate that clearly and prevent the user from performing an action that cannot be completed.

## 8. FLUTTERWAVE PAYMENT INTEGRATION

Flutterwave payment integration must be implemented with production architecture and live payment credentials only.

**Do not integrate Flutterwave test mode. Do not use test API keys, test payment links, test transactions, or sandbox payment flows in the production implementation.**

The following requirements are mandatory:

1. Use the production Flutterwave API and production endpoints.
2. Never expose secret API keys or privileged credentials in Flutter code.
3. Store payment credentials securely on the server using an approved secret-management solution.
4. Implement payment initiation through secure server-side functionality.
5. Verify payment status server-side before crediting any account or activating a subscription.
6. Validate the payment reference, amount, currency, transaction status, and relevant account ownership.
7. Implement secure webhook signature verification.
8. Handle duplicate webhook events and repeated payment verification safely.
9. Use idempotency protections to prevent duplicate wallet credits or subscription activation.
10. Handle cancelled, failed, pending, abandoned, expired, and successful payment scenarios.
11. Maintain transaction references and appropriate audit records.
12. Never trust a successful payment redirect from the Flutter application as proof of payment.

The client will provide the production API credentials when available.

Until the credentials and required merchant configuration are supplied, implement the secure integration architecture without inventing credentials or pretending that payments are operational.

Do not switch to test mode as a workaround.

If live payment credentials are unavailable, display a clear message such as "Payment service is not configured yet" and prevent payment initiation.

## 9. FINANCIAL DATA INTEGRITY

Financial operations require particular care.

Never directly manipulate balances from Flutter.

All financial operations must be performed through approved backend functionality with appropriate validation and database transaction controls.

Mandatory requirements:

- Maintain accurate transaction records.
- Prevent duplicate deposits and withdrawals.
- Prevent duplicate subscription purchases.
- Prevent unauthorized balance changes.
- Validate currency and amount.
- Preserve transaction references.
- Use atomic operations where necessary.
- Maintain an auditable financial ledger.
- Record reversals as new transactions rather than silently modifying posted financial history.
- Keep NGN and USD balances separate.
- Never combine different currencies without an explicit conversion and recorded exchange rate.
- Distinguish subscription payments, investor deposits, investment capital, trading performance, and withdrawals.

Every financial action must have a clear status and traceable history.

If a financial operation cannot be verified, do not report it as successful.

## 10. ERROR HANDLING IS COMPULSORY

Every operation that can fail must have deliberate error handling.

Do not implement only the successful scenario.

Consider and handle, where applicable:

- No internet connection.
- Slow network connection.
- Request timeout.
- Firestore unavailable.
- Firebase Authentication failure.
- Expired authentication session.
- Insufficient permissions.
- Missing Firestore document.
- Missing configuration.
- Invalid user input.
- Invalid server response.
- Payment provider failure.
- Payment still pending.
- Payment verification failure.
- Duplicate requests.
- Concurrent financial operations.
- Insufficient balance.
- Expired subscription.
- Invalid investment duration.
- Withdrawal outside the permitted window.
- Unexpected server errors.

Error messages must be understandable to users without exposing internal technical details, API secrets, stack traces, or sensitive backend information.

Log useful technical information securely for debugging and monitoring.

Never silently swallow errors.

Never display a success message when the operation failed or its result is unknown.

## 11. SECURITY REQUIREMENTS

Security must be implemented at the backend level, not merely through Flutter UI restrictions.

Mandatory requirements:

- Firebase Security Rules must deny access by default and explicitly authorize permitted operations.
- Every sensitive operation must perform server-side authorization.
- Users must only access records they are authorized to view.
- Never trust user IDs, roles, amounts, balances, or permissions supplied by the client.
- Privileged administrative operations must run through secure server-side functionality.
- Apply role-based access control.
- Protect administrator accounts with strong authentication and MFA where supported.
- Keep API keys and service credentials out of source code and client applications.
- Apply appropriate rate limits and abuse protections.
- Validate all incoming requests.
- Maintain security audit logs for sensitive operations.
- Protect payment and withdrawal workflows against replay, duplication, and unauthorized access.
- Use secure transport and appropriate data protection measures.

Do not treat hidden UI elements, obfuscated Flutter code, or client-side checks as security controls.

## 12. SUBSCRIPTION AND INVESTMENT RULES

Do not confuse subscription validity with investment duration.

The subscription grants access to the investment package for its configured validity period.

An investment is a separate financial operation with its own duration, maturity, and settlement rules.

The application must retrieve subscription validity and investment eligibility from the backend.

Investment duration must not exceed the investor's remaining subscription validity.

When a subscription expires:
- Prevent new investments and other restricted package actions.
- Allow the investor to access financial history and existing investment records.
- Do not block eligible withdrawals.
- Do not hide or restrict access to funds simply because a subscription expired.

Investment maturity, profit eligibility, and capital withdrawal must follow the actual configured business rules.

Never assume that an investor will receive their original capital or a guaranteed profit. Display actual recorded investment performance and settlement information.

## 13. TESTING AND QUALITY ASSURANCE

Every implemented feature must be tested.

Do not assume a feature works because it compiles or appears correctly in the emulator.

Test:
- Successful workflows.
- Failed workflows.
- Empty data.
- Missing configuration.
- Invalid input.
- Authentication restrictions.
- Authorization restrictions.
- Network interruption.
- Duplicate submissions.
- Payment verification.
- Relevant financial edge cases.
- Different screen sizes and device configurations.

Add automated tests where appropriate, especially for financial calculations, business rules, authorization, and payment verification.

Do not use fake production records to make testing easier. Use isolated test environments and clearly separated test fixtures. Test environments must never be confused with production.

Do not deploy unverified changes to production.

## 14. IMPLEMENTATION DISCIPLINE

Before implementing a feature:

1. Inspect the existing project structure.
2. Understand the current architecture and established coding conventions.
3. Identify the relevant Firestore collections, documents, Cloud Functions, and authentication requirements.
4. Identify dependencies and features that are not yet available.
5. Implement the complete feature using the existing architecture where appropriate.
6. Add necessary backend functionality rather than simulating missing backend behaviour.
7. Test the implementation.
8. Check for regressions in existing features.

Do not create duplicate services, collections, models, or business logic unnecessarily.

Do not bypass existing security or architectural decisions to save time.

Do not make destructive changes to working features without understanding their dependencies.

Do not silently remove existing functionality.

If an implementation decision could affect financial integrity, security, existing data, or business rules, investigate it before proceeding.

## 15. NO FAKE COMPLETION

Never claim a feature is complete when it is only partially implemented.

For every feature, distinguish between:

- Fully implemented and verified.
- Implemented but awaiting external credentials.
- Implemented but awaiting admin configuration.
- Blocked by an unavailable backend dependency.
- Not yet implemented.
- Implemented but not yet tested.

Do not mark payment integration as operational until live credentials are configured, deployment is complete, and a valid production verification process has been completed.

Do not mark admin-dependent functionality as operational until the required configuration can actually be managed and retrieved.

Report blockers honestly. Do not hide missing functionality behind mock data or placeholder success messages.

## 16. FINAL NON-NEGOTIABLE PRINCIPLE

**Never sacrifice data integrity, security, or real functionality to make the application look complete.**

A truthful empty state is better than fake data.

An unavailable message is better than an invented configuration.

A disabled action is better than a button that cannot complete its advertised operation.

A properly handled error is better than a misleading success message.

Every screen and feature must be built for real users, real backend data, real financial operations, and real production conditions.

These rules apply throughout the entire development lifecycle. Every agent must follow them without exception.
