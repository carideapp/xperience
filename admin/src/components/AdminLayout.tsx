import { useEffect, useState } from 'react';
import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import {
  Activity,
  BarChart3,
  Bell,
  Briefcase,
  CreditCard,
  FileCheck,
  LayoutDashboard,
  LogOut,
  Menu,
  Moon,
  Package,
  Percent,
  Settings,
  Shield,
  Sun,
  Users,
  Wallet,
  ArrowDownUp,
} from 'lucide-react';
import { useAuth } from '../auth/AuthContext';
import { ROLE_LABELS, type AdminPermission } from '../auth/permissions';
import { Button } from './Button';

interface NavItem {
  to: string;
  label: string;
  permission: AdminPermission;
  icon: typeof LayoutDashboard;
}

const NAV_GROUPS: Array<{ title: string; items: NavItem[] }> = [
  {
    title: 'Overview',
    items: [{ to: '/', label: 'Dashboard', permission: 'view_overview', icon: LayoutDashboard }],
  },
  {
    title: 'Investor Management',
    items: [
      { to: '/investors', label: 'Investors', permission: 'view_investors', icon: Users },
      { to: '/kyc', label: 'KYC Queue', permission: 'review_kyc', icon: FileCheck },
    ],
  },
  {
    title: 'Packages & Subscriptions',
    items: [
      { to: '/packages', label: 'Packages', permission: 'manage_packages', icon: Package },
      { to: '/subscriptions', label: 'Subscriptions', permission: 'view_subscriptions', icon: CreditCard },
    ],
  },
  {
    title: 'Investment Operations',
    items: [
      { to: '/investments', label: 'Investments', permission: 'view_investments', icon: Briefcase },
      { to: '/performance', label: 'Daily Performance', permission: 'submit_performance', icon: BarChart3 },
    ],
  },
  {
    title: 'Financial Operations',
    items: [
      { to: '/transactions', label: 'Transactions & Ledger', permission: 'view_finance', icon: Wallet },
      { to: '/deposits', label: 'Deposits', permission: 'view_finance', icon: ArrowDownUp },
      { to: '/withdrawals', label: 'Withdrawals', permission: 'manage_withdrawals', icon: ArrowDownUp },
    ],
  },
  {
    title: 'Developer Commissions',
    items: [{ to: '/commissions', label: 'Commissions', permission: 'view_commissions', icon: Percent }],
  },
  {
    title: 'Administration',
    items: [
      { to: '/admin-users', label: 'Admin Users & Roles', permission: 'manage_admins', icon: Shield },
      { to: '/audit-logs', label: 'Audit Logs', permission: 'view_audit_logs', icon: Activity },
      { to: '/notifications-status', label: 'Providers & Alerts', permission: 'view_provider_status', icon: Bell },
      { to: '/settings', label: 'Platform Settings', permission: 'manage_platform_settings', icon: Settings },
    ],
  },
];

export function AdminLayout() {
  const { user, adminRole, can, signOut } = useAuth();
  const navigate = useNavigate();
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [theme, setTheme] = useState<'light' | 'dark'>(() => {
    return document.documentElement.getAttribute('data-theme') === 'dark' ? 'dark' : 'light';
  });

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', theme);
  }, [theme]);

  const handleSignOut = async () => {
    await signOut();
    navigate('/login', { replace: true });
  };

  return (
    <div className="admin-shell">
      {sidebarOpen && (
        <div
          className="sidebar-backdrop"
          onClick={() => setSidebarOpen(false)}
          aria-hidden="true"
        />
      )}

      <aside className={`admin-sidebar ${sidebarOpen ? 'open' : ''}`} aria-label="Sidebar Navigation">
        <div className="sidebar-brand">
          <div>
            <div className="sidebar-brand-title">XperienceFx</div>
            <div className="sidebar-brand-sub">Operations Console</div>
          </div>
        </div>

        <nav className="sidebar-nav">
          {NAV_GROUPS.map((group) => {
            const visible = group.items.filter((item) => can(item.permission));
            if (visible.length === 0) return null;
            return (
              <div key={group.title}>
                <div className="sidebar-group-title">{group.title}</div>
                {visible.map((item) => {
                  const Icon = item.icon;
                  return (
                    <NavLink
                      key={item.to}
                      to={item.to}
                      end={item.to === '/'}
                      onClick={() => setSidebarOpen(false)}
                      className={({ isActive }) =>
                        `sidebar-link ${isActive ? 'active' : ''}`
                      }
                    >
                      <Icon size={16} />
                      <span>{item.label}</span>
                    </NavLink>
                  );
                })}
              </div>
            );
          })}
        </nav>

        <div className="card" style={{ padding: 'var(--space-3)' }}>
          <div className="stat-label">{user?.email ?? 'Signed in'}</div>
          <div style={{ fontSize: 'var(--text-xs)', fontWeight: 600, marginTop: 'var(--space-1)' }}>
            {adminRole ? ROLE_LABELS[adminRole] : 'Restricted'}
          </div>
          <Button
            variant="secondary"
            size="sm"
            style={{ width: '100%', marginTop: 'var(--space-3)' }}
            onClick={handleSignOut}
          >
            <LogOut size={14} />
            Sign Out
          </Button>
        </div>
      </aside>

      <div className="admin-main">
        <header className="admin-topbar">
          <div className="toolbar-group">
            <Button
              variant="ghost"
              size="sm"
              className="mobile-menu-btn"
              onClick={() => setSidebarOpen((v) => !v)}
              aria-label="Toggle navigation menu"
            >
              <Menu size={18} />
            </Button>
            <span className="stat-label">Project: xperiencefxapp</span>
          </div>

          <div className="toolbar-group">
            <Button
              variant="ghost"
              size="sm"
              onClick={() => setTheme((t) => (t === 'light' ? 'dark' : 'light'))}
              aria-label="Toggle colour theme"
            >
              {theme === 'light' ? <Moon size={16} /> : <Sun size={16} />}
            </Button>
          </div>
        </header>

        <main className="admin-content">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
