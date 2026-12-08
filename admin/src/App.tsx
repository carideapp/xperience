import { BrowserRouter, Navigate, Route, Routes, useParams } from 'react-router-dom';
import { AuthProvider } from './auth/AuthContext';
import { AdminLayout, PermissionGuard } from './components';
import { AccessDeniedPage, AdminLoginPage } from './pages/auth';
import { WithdrawalsHubPage } from './pages/finance';
import { InvestmentsTradingPage } from './pages/investments';
import { InvestorDetailPage, UsersPage } from './pages/investors';
import { DashboardOverviewPage } from './pages/overview';
import { ReferralsPage } from './pages/referrals';
import { SettingsHubPage } from './pages/settings';
import { SupportPage } from './pages/support';

function LegacyInvestorDetailRedirect() {
  const { uid } = useParams<{ uid: string }>();
  return <Navigate to={uid ? `/users/${uid}` : '/users'} replace />;
}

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
            {/* 7 Streamlined Primary Sections */}
            <Route
              path="/"
              element={
                <PermissionGuard permission="view_overview">
                  <DashboardOverviewPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/users"
              element={
                <PermissionGuard anyOf={['view_investors', 'review_kyc']}>
                  <UsersPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/users/:uid"
              element={
                <PermissionGuard permission="view_investors">
                  <InvestorDetailPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/investments"
              element={
                <PermissionGuard
                  anyOf={['view_investments', 'submit_performance', 'view_subscriptions']}
                >
                  <InvestmentsTradingPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/withdrawals"
              element={
                <PermissionGuard anyOf={['manage_withdrawals', 'view_finance']}>
                  <WithdrawalsHubPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/support"
              element={
                <PermissionGuard permission="view_support">
                  <SupportPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/referrals"
              element={
                <PermissionGuard permission="view_referrals">
                  <ReferralsPage />
                </PermissionGuard>
              }
            />
            <Route
              path="/settings"
              element={
                <PermissionGuard
                  anyOf={[
                    'manage_platform_settings',
                    'manage_packages',
                    'view_referrals',
                    'manage_referrals',
                    'view_commissions',
                    'manage_admins',
                    'view_provider_status',
                    'view_audit_logs',
                  ]}
                >
                  <SettingsHubPage />
                </PermissionGuard>
              }
            />

            {/* Legacy Route Redirects */}
            <Route path="/investors" element={<Navigate to="/users" replace />} />
            <Route path="/investors/:uid" element={<LegacyInvestorDetailRedirect />} />
            <Route path="/kyc" element={<Navigate to="/users?tab=kyc" replace />} />
            <Route path="/packages" element={<Navigate to="/settings?tab=packages" replace />} />
            <Route
              path="/subscriptions"
              element={<Navigate to="/investments?tab=subscriptions" replace />}
            />
            <Route
              path="/performance"
              element={<Navigate to="/investments?tab=performance" replace />}
            />
            <Route path="/deposits" element={<Navigate to="/withdrawals?tab=deposits" replace />} />
            <Route
              path="/transactions"
              element={<Navigate to="/withdrawals?tab=transactions" replace />}
            />
            <Route
              path="/commissions"
              element={<Navigate to="/settings?tab=commissions" replace />}
            />
            <Route path="/admin-users" element={<Navigate to="/settings?tab=admins" replace />} />
            <Route path="/audit-logs" element={<Navigate to="/settings?tab=audit" replace />} />
            <Route
              path="/notifications-status"
              element={<Navigate to="/settings?tab=providers" replace />}
            />
          </Route>

          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}
