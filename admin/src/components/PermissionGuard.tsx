import type { ReactNode } from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../auth/AuthContext';
import type { AdminPermission } from '../auth/permissions';
import { StateView } from './StateView';

export function PermissionGuard({
  permission,
  children,
}: {
  permission?: AdminPermission;
  children: ReactNode;
}) {
  const { user, adminRole, loading, can } = useAuth();

  if (loading) {
    return <StateView kind="loading" title="Verifying session" message="Checking administrative credentials..." />;
  }

  if (!user) {
    return <Navigate to="/login" replace />;
  }

  if (!adminRole || (permission && !can(permission))) {
    return <Navigate to="/access-denied" replace />;
  }

  return <>{children}</>;
}
