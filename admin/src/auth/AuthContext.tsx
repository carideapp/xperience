import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut as firebaseSignOut,
  type User,
} from 'firebase/auth';
import { auth } from '../services/firebase';
import { hasPermission, type AdminPermission } from './permissions';
import type { AdminRole } from '../types/admin';

interface AuthContextValue {
  user: User | null;
  adminRole: AdminRole | null;
  loading: boolean;
  can: (permission: AdminPermission) => boolean;
  signIn: (email: string, password: string) => Promise<AdminRole | null>;
  signOut: () => Promise<void>;
  refreshClaims: () => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

const VALID_ROLES = new Set<AdminRole>([
  'super_admin',
  'finance_admin',
  'investment_manager',
  'support_admin',
  'compliance_officer',
  'developer',
]);

async function extractAdminRole(user: User | null, forceRefresh = false): Promise<AdminRole | null> {
  if (!user) return null;
  const tokenResult = await user.getIdTokenResult(forceRefresh);
  const raw = tokenResult.claims.adminRole;
  if (typeof raw === 'string' && VALID_ROLES.has(raw as AdminRole)) {
    return raw as AdminRole;
  }
  return null;
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [adminRole, setAdminRole] = useState<AdminRole | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (nextUser) => {
      setUser(nextUser);
      try {
        const role = await extractAdminRole(nextUser);
        setAdminRole(role);
      } catch {
        setAdminRole(null);
      } finally {
        setLoading(false);
      }
    });
    return unsub;
  }, []);

  const signIn = async (email: string, password: string): Promise<AdminRole | null> => {
    const cred = await signInWithEmailAndPassword(auth, email.trim(), password);
    const role = await extractAdminRole(cred.user, true);
    setUser(cred.user);
    setAdminRole(role);
    return role;
  };

  const signOut = async () => {
    await firebaseSignOut(auth);
    setUser(null);
    setAdminRole(null);
  };

  const refreshClaims = async () => {
    const role = await extractAdminRole(auth.currentUser, true);
    setAdminRole(role);
  };

  return (
    <AuthContext.Provider
      value={{
        user,
        adminRole,
        loading,
        can: (p) => hasPermission(adminRole, p),
        signIn,
        signOut,
        refreshClaims,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider');
  return ctx;
}
