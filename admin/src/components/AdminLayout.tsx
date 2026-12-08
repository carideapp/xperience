import { useEffect, useState } from 'react';
import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import {
  ArrowDownUp,
  Briefcase,
  LayoutDashboard,
  LogOut,
  Menu,
  MessageSquare,
  Moon,
  Settings,
  Share2,
  Sun,
  Users,
} from 'lucide-react';
import { useAuth } from '../auth/AuthContext';
import { ROLE_LABELS, type AdminPermission } from '../auth/permissions';
import { Banner } from './Banner';
import { Button } from './Button';

export interface PrimaryNavItem {
  to: string;
  label: string;
  anyOf: readonly AdminPermission[];
  icon: typeof LayoutDashboard;
}

export const PRIMARY_NAV_ITEMS: readonly PrimaryNavItem[] = [
  {
    to: '/',
    label: 'Dashboard Overview',
    anyOf: ['view_overview'],
    icon: LayoutDashboard,
  },
  {
    to: '/users',
    label: 'Users',
    anyOf: ['view_investors', 'review_kyc'],
    icon: Users,
  },
  {
    to: '/investments',
    label: 'Investments & Trading',
    anyOf: ['view_investments', 'submit_performance', 'view_subscriptions'],
    icon: Briefcase,
  },
  {
    to: '/withdrawals',
    label: 'Withdrawals',
    anyOf: ['manage_withdrawals', 'view_finance'],
    icon: ArrowDownUp,
  },
  {
    to: '/support',
    label: 'Support',
    anyOf: ['view_support'],
    icon: MessageSquare,
  },
  {
    to: '/referrals',
    label: 'Referrals',
    anyOf: ['view_referrals'],
    icon: Share2,
  },
  {
    to: '/settings',
    label: 'Settings',
    anyOf: [
      'manage_platform_settings',
      'manage_packages',
      'view_referrals',
      'manage_referrals',
      'view_commissions',
      'manage_admins',
      'view_provider_status',
      'view_audit_logs',
    ],
    icon: Settings,
  },
];

function formatIdleCountdown(seconds: number): string {
  const safe = Math.max(0, Math.floor(seconds));
  const mins = Math.floor(safe / 60);
  const secs = safe % 60;
  return `${mins}:${secs.toString().padStart(2, '0')}`;
}

export function AdminLayout() {
  const { user, adminRole, can, signOut, inactivityWarningSeconds, extendSession } = useAuth();
  const navigate = useNavigate();
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [theme, setTheme] = useState<'light' | 'dark'>(() => {
    try {
      const saved = window.localStorage.getItem('xfx_admin_theme');
      if (saved === 'light' || saved === 'dark') return saved;
    } catch {
      // ignore storage errors
    }
    return document.documentElement.getAttribute('data-theme') === 'light' ? 'light' : 'dark';
  });

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', theme);
    try {
      window.localStorage.setItem('xfx_admin_theme', theme);
    } catch {
      // ignore storage errors
    }
  }, [theme]);

  const handleSignOut = async () => {
    await signOut();
    navigate('/login', { replace: true });
  };

  const visibleNavItems = PRIMARY_NAV_ITEMS.filter((item) =>
    item.anyOf.some((permission) => can(permission))
  );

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
          {visibleNavItems.map((item) => {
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
          {inactivityWarningSeconds !== null && (
            <Banner
              tone="warning"
              title="Session expiring due to inactivity"
              message={`You will be automatically signed out in ${formatIdleCountdown(inactivityWarningSeconds)}.`}
              action={
                <div className="toolbar-group">
                  <Button size="sm" variant="primary" onClick={extendSession}>
                    Stay Signed In
                  </Button>
                  <Button size="sm" variant="secondary" onClick={handleSignOut}>
                    Sign Out
                  </Button>
                </div>
              }
            />
          )}
          <Outlet />
        </main>
      </div>
    </div>
  );
}
