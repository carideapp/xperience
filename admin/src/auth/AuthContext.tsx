import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from 'react';
import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut as firebaseSignOut,
  type User,
} from 'firebase/auth';
import { auth } from '../services/firebase';
import { hasPermission, type AdminPermission } from './permissions';
import type { AdminRole } from '../types/admin';

export const INACTIVITY_TIMEOUT_MS = 30 * 60 * 1000;
export const INACTIVITY_WARNING_MS = 2 * 60 * 1000;

interface AuthContextValue {
  user: User | null;
  adminRole: AdminRole | null;
  loading: boolean;
  inactivityWarningSeconds: number | null;
  extendSession: () => void;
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
  const [inactivityWarningSeconds, setInactivityWarningSeconds] = useState<number | null>(null);

  const lastActivityRef = useRef<number>(Date.now());
  const warningActiveRef = useRef<boolean>(false);
  const autoSigningOutRef = useRef<boolean>(false);

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (nextUser) => {
      setUser(nextUser);
      if (nextUser) {
        lastActivityRef.current = Date.now();
        warningActiveRef.current = false;
        autoSigningOutRef.current = false;
        setInactivityWarningSeconds(null);
      }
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

  const signOut = useCallback(async () => {
    warningActiveRef.current = false;
    setInactivityWarningSeconds(null);
    await firebaseSignOut(auth);
    setUser(null);
    setAdminRole(null);
  }, []);

  const extendSession = useCallback(() => {
    lastActivityRef.current = Date.now();
    warningActiveRef.current = false;
    autoSigningOutRef.current = false;
    setInactivityWarningSeconds(null);
  }, []);

  useEffect(() => {
    if (!user) {
      warningActiveRef.current = false;
      setInactivityWarningSeconds(null);
      return;
    }

    lastActivityRef.current = Date.now();
    warningActiveRef.current = false;
    autoSigningOutRef.current = false;

    const recordActivity = () => {
      if (!warningActiveRef.current) {
        lastActivityRef.current = Date.now();
      }
    };

    const events: Array<keyof WindowEventMap> = [
      'mousemove',
      'mousedown',
      'keydown',
      'touchstart',
      'click',
    ];
    for (const evt of events) {
      window.addEventListener(evt, recordActivity, { passive: true });
    }

    const intervalId = window.setInterval(() => {
      const elapsed = Date.now() - lastActivityRef.current;
      const remainingMs = INACTIVITY_TIMEOUT_MS - elapsed;

      if (remainingMs <= 0) {
        if (!autoSigningOutRef.current) {
          autoSigningOutRef.current = true;
          warningActiveRef.current = false;
          setInactivityWarningSeconds(null);
          void signOut();
        }
        return;
      }

      if (remainingMs <= INACTIVITY_WARNING_MS) {
        warningActiveRef.current = true;
        setInactivityWarningSeconds(Math.ceil(remainingMs / 1000));
      } else if (warningActiveRef.current) {
        warningActiveRef.current = false;
        setInactivityWarningSeconds(null);
      }
    }, 1000);

    return () => {
      window.clearInterval(intervalId);
      for (const evt of events) {
        window.removeEventListener(evt, recordActivity);
      }
    };
  }, [user, signOut]);

  const signIn = async (email: string, password: string): Promise<AdminRole | null> => {
    const cred = await signInWithEmailAndPassword(auth, email.trim(), password);
    const role = await extractAdminRole(cred.user, true);
    lastActivityRef.current = Date.now();
    warningActiveRef.current = false;
    setInactivityWarningSeconds(null);
    setUser(cred.user);
    setAdminRole(role);
    return role;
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
        inactivityWarningSeconds,
        extendSession,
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
