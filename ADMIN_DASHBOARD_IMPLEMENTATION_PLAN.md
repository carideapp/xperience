# XPERIENCEFX ADMIN DASHBOARD — IMPLEMENTATION PLAN

## 1. Executive Overview
The XperienceFx Admin Dashboard is a standalone, RBAC-protected React 19 + TypeScript + Vite web application (`admin/`) backed by dedicated Cloud Functions v2 (`functions/src/admin/`) and existing Firebase services (`xperiencefxapp`). It provides operational visibility and controlled administrative workflows across investor accounts, KYC verification, XFX SMART / XFX SMARTPRO package configurations, subscriptions, investments, NGN/USD transactions, deposits, withdrawals, daily trading performance reporting/approvals, developer commissions, audit logs, and platform settings—without exposing secrets or weakening `firestore.rules`.

---

## 2. Existing Architecture Assessment
- **Investor App (`lib/`):** Flutter 3.44.1 app with 9 feature modules, centralised design system (`#FFFFFF` / `#F7F6F7` / `#7B263F` light; `#121212` / `#1C1A1D` / `#C45B78` dark), and 9 Firebase repositories.
- **Firestore & Storage Rules:** `firestore.rules` enforces default-deny, server-only financial writes, `adminRole` custom-claim RBAC (`super_admin`, `finance_admin`, `investment_manager`, `developer`), and strict schema validation on `packages/{id}` and `platform_settings/global`. `storage.rules` restricts `kyc_documents/{uid}/{fileName}` reads to the owner or `super_admin` / `finance_admin` / `compliance_admin`.
- **Existing Cloud Functions (`functions/src/`):**
  - `payments/flutterwave.ts`: Live-only Flutterwave checkout, webhook verification, idempotent wallet/subscription crediting, and developer commission accrual on verified subscriptions.
  - `notifications/resend.ts` & `notifications/termii.ts`: Transactional email (Resend) and SMS OTP (Termii, `N-Alert`).
  - `functions/investments.ts`, `functions/withdrawals.ts`, `functions/performance.ts` (already includes `submitDailyPerformance`, `approveDailyPerformance`, `reviseDailyPerformance`), `functions/security.ts`, `functions/user.ts`.
- **Gaps Filled by This Build:** Admin callable endpoints for reading aggregated overview metrics, investor directory/detail/suspension/KYC review, package CRUD with audit history, withdrawal review/approval/rejection/payout completion, deposit reconciliation lookup, developer commission configuration & payouts, admin user/role management (`super_admin` only), audit log querying, and provider status overview (without exposing secrets).

---

## 3. Recommended Admin Dashboard Architecture
- **Frontend (`admin/`):** Single-Page Application built with React 19, Vite, TypeScript, and `react-router-dom`. Communicates exclusively via Firebase Auth (ID tokens with `adminRole` custom claim) and HTTPS Callable Cloud Functions (`httpsCallable`) + authorised Firestore reads where permitted by `firestore.rules`.
- **Backend (`functions/src/admin/`):** Server-side RBAC enforcement (`requireAdminRole`), input validation, Firestore transactions, and mandatory `audit_logs` writes on every state-changing admin operation.

---

## 4. Technology Stack
- **Frontend:** React 19, TypeScript, Vite, `react-router-dom`, `firebase` (Auth + Functions + Firestore), `lucide-react`
- **Testing:** Vitest, `@testing-library/react`, `jsdom`
- **Backend:** Firebase Cloud Functions v2 (Node 22 TypeScript), Firebase Admin SDK, Cloud Firestore, Google Cloud Secret Manager

---

## 5. Application Folder Structure
```text
admin/
├── index.html
├── package.json
├── tsconfig.json
├── vite.config.ts
└── src/
    ├── main.tsx
    ├── App.tsx
    ├── styles/
    │   ├── tokens.css          # Centralised light/dark CSS custom properties
    │   └── global.css          # Typography, tables, forms, native <dialog>, layout
    ├── types/
    │   └── admin.ts            # Shared TypeScript contracts
    ├── auth/
    │   ├── permissions.ts      # 6-role x granular permission matrix
    │   └── AuthContext.tsx     # Firebase Auth + adminRole claim state
    ├── services/
    │   ├── firebase.ts         # Firebase web SDK init for xperiencefxapp
    │   └── adminApi.ts         # Typed Cloud Function callers + error mapping
    ├── components/
    │   ├── AdminLayout.tsx     # Persistent sidebar, responsive drawer, topbar, theme toggle
    │   ├── Banner.tsx
    │   ├── Button.tsx
    │   ├── ConfirmDialog.tsx   # Native <dialog> with showModal() & audit reason
    │   ├── CurrencyAmount.tsx  # Strict NGN/USD formatting; 0 vs null/unconfigured
    │   ├── DataTable.tsx       # Accessible sortable/paginated responsive table
    │   ├── FormField.tsx
    │   ├── PermissionGuard.tsx
    │   ├── StatCard.tsx
    │   ├── StateView.tsx       # loading, empty, error, unavailable, denied
    │   └── StatusBadge.tsx
    └── pages/
        ├── auth/               # AdminLoginPage, AccessDeniedPage
        ├── overview/           # DashboardOverviewPage
        ├── investors/          # InvestorsListPage, InvestorDetailPage, KycQueuePage
        ├── packages/           # PackagesPage, SubscriptionsPage
        ├── investments/        # InvestmentsPage
        ├── finance/            # TransactionsPage, DepositsPage, WithdrawalsPage
        ├── performance/        # PerformancePage
        ├── commissions/        # CommissionsPage
        └── administration/     # AdminUsersPage, AuditLogsPage, PlatformSettingsPage, NotificationsStatusPage
```

---

## 6. Complete Page & Route Inventory (16 Pages + 2 Auth Routes)
1. `/login` — **Admin Login** (Public): Distinct administrative sign-in; verifies `adminRole` custom claim.
2. `/access-denied` — **Access Denied** (Authenticated non-admin or missing permission).
3. `/` — **Dashboard Overview**: Platform metrics (NGN & USD separated), active/expired subscribers, pending withdrawals, pending KYC, latest reported performance, recent audit activity.
4. `/investors` — **Investors Directory**: Searchable/filterable investor list (status, KYC, package).
5. `/investors/:uid` — **Investor Detail**: Profile, subscription history, separated NGN/USD wallets, investments, withdrawals, KYC, security activity; authorised suspend/reactivate with mandatory reason.
6. `/kyc` — **KYC Verification Queue**: Pending/under-review submissions, signed document preview, approve/reject with mandatory rejection reason.
7. `/packages` — **Investment Packages**: Configure XFX SMART & XFX SMARTPRO (prices in NGN/USD, validity, indicative return range, risk label, durations, availability); preserves historical subscriptions.
8. `/subscriptions` — **Subscriptions**: Filterable active/expired/upcoming-expiry subscriptions & payment history.
9. `/investments` — **Investments**: Active, matured, and historical allocations (capital vs current equity separated).
10. `/transactions` — **Wallet Transactions & Ledger**: Read-only append-only ledger filterable by currency, type, status.
11. `/deposits` — **Deposits & Payment Reconciliation**: Genuine Flutterwave/deposit records; server-side `verifyPaymentStatus` re-check (no fake manual marking).
12. `/withdrawals` — **Withdrawals**: Profit vs Capital requests, Saturday window status, approve/reject/mark-processing/mark-paid workflow with server validation & mandatory reason on rejection.
13. `/performance` — **Daily Performance Management**: Submit daily %, review pending submissions, approve/reject, immutable revision history (never silent overwrite).
14. `/commissions` — **Developer Commissions**: Configure SMART/SMARTPRO commission %, view commission ledger (subscriptions only), and track commission payouts.
15. `/admin-users` — **Admin Users & Roles**: Role & permission matrix, assign/revoke admin roles (`super_admin` only).
16. `/audit-logs` — **Audit Logs**: Immutable chronological log of all admin & sensitive system actions.
17. `/notifications-status` — **Notifications & Providers Status**: Non-secret configuration status for Resend, Termii (`N-Alert`), and Flutterwave.
18. `/settings` — **Platform Settings**: Manage `platform_settings/global` (NGN/USD availability, Saturday withdrawal window & timezone, min withdrawal limits).

---

## 7. Detailed Page Functionality & Permissions
Every page enforces `PermissionGuard` on the client AND `requireAdminRole` on the corresponding Cloud Function:
- **Overview (`view_overview`):** All 6 admin roles.
- **Investors (`view_investors`, `manage_investor_status`):** `super_admin`, `support_admin`, `finance_admin`, `compliance_officer`.
- **KYC (`review_kyc`):** `super_admin`, `compliance_officer`.
- **Packages & Settings (`manage_packages`, `manage_platform_settings`):** `super_admin`.
- **Subscriptions, Transactions, Deposits (`view_finance`):** `super_admin`, `finance_admin`.
- **Withdrawals (`manage_withdrawals`):** `super_admin`, `finance_admin`.
- **Investments (`view_investments`):** `super_admin`, `finance_admin`, `investment_manager`.
- **Performance (`submit_performance`, `approve_performance`):** `super_admin`, `investment_manager`.
- **Commissions (`view_commissions`, `manage_commissions`):** `super_admin`, `finance_admin`, `developer` (read-only for `developer`, write for `super_admin`/`finance_admin`).
- **Admin Users & Audit Logs (`manage_admins`, `view_audit_logs`):** `super_admin` only.

---

## 8. Reusable Components & Centralised Design System
- Exact brand palette from `figma_prompt.md`: Light (`#FFFFFF`, `#F7F6F7`, `#7B263F`, `#53172B`, `#191619`, `#777078`, `#EAE6E9`), Dark (`#121212`, `#1C1A1D`, `#C45B78`, `#9E3D59`, `#F7F6F7`, `#A9A2AA`, `#2E2A30`), semantic status colours, zero gradients, `1px` hairline borders, Inter typography with `font-variant-numeric: tabular-nums`.
- Native `<dialog>` (`showModal()`) for `ConfirmDialog`, accessible `DataTable` (`<th scope="col">`, `aria-sort`, horizontal scroll wrapper), and `color-scheme: light dark` with theme toggle.

---

## 9. Data Models & Backend Contracts
Reuses all existing Firestore collections (`users`, `wallets`, `wallet_transactions`, `packages`, `subscriptions`, `investments`, `performance_records`, `investor_performance`, `withdrawals`, `kyc_records`, `commissions`, `commission_settings`, `commission_payouts`, `platform_settings/global`, `audit_logs`). New callable functions live under `functions/src/admin/` and are exported from `functions/src/index.ts`.

---

## 10. Firebase Integration Requirements
- Connects to `xperiencefxapp` using Firebase Web SDK (`apiKey`, `projectId`, `authDomain`, `appId` from `lib/firebase_options.dart`).
- Never embeds Firebase Admin SDK service accounts or Secret Manager keys in `admin/`.

---

## 11. Administrative Roles & Permission Matrix
6 roles (`super_admin`, `finance_admin`, `investment_manager`, `support_admin`, `compliance_officer`, `developer`) mapped to granular permissions in `admin/src/auth/permissions.ts` and mirrored in `functions/src/admin/rbac.ts`.

---

## 12. Security Architecture
- Treat browser as untrusted: all mutations and privileged reads execute in Cloud Functions v2 with `requireAdminRole`.
- `firestore.rules` remains strict and unweakened (default-deny).
- Never expose `FLW_SECRET_KEY`, `RESEND_API_KEY`, or `TERMII_API_KEY` to the browser; only boolean `configured` flags are returned.

---

## 13. Financial Integrity Requirements
- NGN and USD are never summed together.
- Subscriptions, deposits, allocated capital, reported P&L, withdrawals, and developer commissions are strictly separated.
- No direct ledger balance editing or fake payment confirmation.
- Commission rate updates only affect future verified subscriptions; historical commission records preserve their applied rate.

---

## 14. Audit Logging Requirements
Every admin mutation writes an immutable `audit_logs` document with `actorId`, `actorRole`, `action`, `targetCollection`, `targetId`, `reason` (where applicable), `metadata`, and server `createdAt`.

---

## 15. Loading, Empty, Unavailable, Error & Success States
Every page uses `StateView` (`loading`, `empty`, `error`, `unavailable`, `denied`) and inline `Banner` feedback. Missing configs display `"Not configured yet"` rather than invented defaults.

---

## 16. Responsive Design Strategy
Desktop (`>= 1024px`) persistent left sidebar (`260px`), Tablet/Mobile (`< 1024px`) collapsible drawer + responsive table scroll wrappers + stacked stat grids.

---

## 17. Agent Responsibilities & File Ownership
- **`admin-backend`**: `functions/src/admin/*`, `functions/src/index.ts`, `functions/test/admin.test.ts`
- **`admin-core-pages`**: `admin/src/pages/auth/*`, `admin/src/pages/overview/*`, `admin/src/pages/investors/*`
- **`admin-finance-pages`**: `admin/src/pages/packages/*`, `admin/src/pages/investments/*`, `admin/src/pages/finance/*`
- **`admin-ops-pages`**: `admin/src/pages/performance/*`, `admin/src/pages/commissions/*`, `admin/src/pages/administration/*`
- **`admin-qa`**: Independent static, functional, build, and test verification across `admin/`, `functions/`, and `lib/`.

---

## 18. Implementation Sequence & Dependencies
1. Foundation (`admin/` scaffold, `tokens.css`, `global.css`, `components/`, `auth/`, `services/`).
2. Parallel Swarm (`admin-backend` + `admin-core-pages` + `admin-finance-pages` + `admin-ops-pages`).
3. Route integration (`admin/src/App.tsx`), unit/component tests, and `admin-qa` verification.

---

## 19. Testing & Quality Assurance Strategy
- Backend unit tests (`functions/test/admin.test.ts`): RBAC enforcement, withdrawal state transitions, commission rate preservation, and immutable audit logging.
- Frontend tests (`admin/src/__tests__/`): Permission matrix, `CurrencyAmount` NGN/USD separation & `null` vs `0`, `ConfirmDialog`, `StateView`.
- Production builds: `npm --prefix functions run build`, `npm --prefix admin run typecheck`, `npm --prefix admin run build`, `flutter analyze --no-pub`.

---

## 20. Deployment & Production Verification Requirements
- Deploy `functions` and `firestore.rules` / `storage.rules` to `xperiencefxapp` (requires Blaze plan — active — and live `FLW_SECRET_KEY` / `FLW_WEBHOOK_HASH` when ready for payments).
- Bootstrap the initial `super_admin` custom claim via a secure server-side Admin SDK script (never client-side).

---

## 21. Confirmed vs. Architectural vs. Outstanding Business Decisions
- **Confirmed:** 2 packages (`xfx_smart`, `xfx_smartpro`), NGN & USD separated, Saturday profit withdrawal window, matured capital withdrawal, manual daily performance with immutable revisions, developer commissions on verified subscriptions only, Resend + Termii + live-only Flutterwave.
- **Architectural Decisions:** React 19 + Vite + TypeScript SPA in `admin/` sharing `xperiencefxapp` Firebase project and Cloud Functions v2.
- **Outstanding Business Decisions (per `product_specification.md` Section 26):** Exact two-person approval thresholds, exact Saturday window hours, exact commission percentages & gross/net basis, exact KYC document retention/provider rules, and exact daily compounding vs. pooled PAMM methodology.
