import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AuthProvider } from './auth/AuthContext';
import { AdminLayout, PermissionGuard } from './components';
import {
  AdminUsersPage,
  AuditLogsPage,
  NotificationsStatusPage,
  PlatformSettingsPage,
} from './pages/administration';
import { AccessDeniedPage, AdminLoginPage } from './pages/auth';
import { CommissionsPage } from './pages/commissions';
import {
  DepositsPage,
  TransactionsPage,
  WithdrawalsPage,
} from './pages/finance';
import { InvestmentsPage } from './pages/investments';
import {
  InvestorDetailPage,
  InvestorsListPage,
  KycQueuePage,
} from './pages/investors';
import { DashboardOverviewPage } from './pages/overview';
import { PackagesPage, SubscriptionsPage } from './pages/packages';
import { PerformancePage } from './pages/performance';

export function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/login" element={<AdminLoginPage />} />
          <Route path="/access-denied" element={<AccessDeniedPage />} />

          <Route
            element={
              <PermissionGuard>
                <AdminLayout />
              </PermissionGuard>
            }
          >
            <Route
              path="/"
              element={
                <PermissionGuard permission="view_overview">
                  <DashboardOverviewPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/investors"
              element={
                <PermissionGuard permission="view_investors">
                  <InvestorsListPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/investors/:uid"
              element={
                <PermissionGuard permission="view_investors">
                  <InvestorDetailPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/kyc"
              element={
                <PermissionGuard permission="review_kyc">
                  <KycQueuePage />
                </PermissionGuard>
              }
            />
            <Route
              path="/packages"
              element={
                <PermissionGuard permission="manage_packages">
                  <PackagesPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/subscriptions"
              element={
                <PermissionGuard permission="view_subscriptions">
                  <SubscriptionsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/investments"
              element={
                <PermissionGuard permission="view_investments">
                  <InvestmentsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/transactions"
              element={
                <PermissionGuard permission="view_finance">
                  <TransactionsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/deposits"
              element={
                <PermissionGuard permission="view_finance">
                  <DepositsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/withdrawals"
              element={
                <PermissionGuard permission="manage_withdrawals">
                  <WithdrawalsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/performance"
              element={
                <PermissionGuard permission="submit_performance">
                  <PerformancePage />
                </PermissionGuard>
              }
            />
            <Route
              path="/commissions"
              element={
                <PermissionGuard permission="view_commissions">
                  <CommissionsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/admin-users"
              element={
                <PermissionGuard permission="manage_admins">
                  <AdminUsersPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/audit-logs"
              element={
                <PermissionGuard permission="view_audit_logs">
                  <AuditLogsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/notifications-status"
              element={
                <PermissionGuard permission="view_provider_status">
                  <NotificationsStatusPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/settings"
              element={
                <PermissionGuard permission="manage_platform_settings">
                  <PlatformSettingsPage />
                </PermissionGuard>
              }
            />
          </Route>

          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}
