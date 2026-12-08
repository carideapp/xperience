import type { ReactNode } from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../auth/AuthContext';
import type { AdminPermission } from '../auth/permissions';
import { StateView } from './StateView';

export function PermissionGuard({
  permission,
  anyOf,
  children,
}: {
  permission?: AdminPermission;
  anyOf?: readonly AdminPermission[];
  children: ReactNode;
}) {
  const { user, adminRole, loading, can } = useAuth();

  if (loading) {
    return <StateView kind="loading" title="Verifying session" message="Checking administrative credentials..." />;
  }

  if (!user) {
    return <Navigate to="/login" replace />;
  }

  const hasRequiredPermission =
    (!permission || can(permission)) &&
    (!anyOf || anyOf.length === 0 || anyOf.some((p) => can(p)));

  if (!adminRole || !hasRequiredPermission) {
    return <Navigate to="/access-denied" replace />;
  }

  return <>{children}</>;
}
