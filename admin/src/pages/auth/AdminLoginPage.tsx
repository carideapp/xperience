import { useEffect, useState, type FormEvent } from 'react';
import { Navigate, useNavigate } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import { Banner, Button, FormField, StateView } from '../../components';
import { adminApi } from '../../services/adminApi';

function mapAuthError(err: unknown): string {
  const code =
    typeof err === 'object' && err !== null && 'code' in err
      ? String((err as { code?: unknown }).code)
      : '';

  switch (code) {
    case 'auth/invalid-credential':
    case 'auth/wrong-password':
    case 'auth/user-not-found':
    case 'auth/invalid-email':
      return 'Invalid email or password. Please check your credentials and try again.';
    case 'auth/user-disabled':
      return 'This account has been disabled. Contact a Super Admin for assistance.';
    case 'auth/too-many-requests':
      return 'Too many failed sign-in attempts. Please wait a few minutes and try again.';
    case 'auth/network-request-failed':
      return 'Network error while signing in. Check your internet connection and try again.';
    default:
      return 'Unable to sign in right now. Please try again.';
  }
}

function formatCountdown(seconds: number): string {
  const safe = Math.max(0, Math.floor(seconds));
  const mins = Math.floor(safe / 60);
  const secs = safe % 60;
  return `${mins}:${secs.toString().padStart(2, '0')}`;
}

export function AdminLoginPage() {
  const { user, adminRole, loading, signIn } = useAuth();
  const navigate = useNavigate();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [lockoutSeconds, setLockoutSeconds] = useState(0);

  useEffect(() => {
    if (lockoutSeconds <= 0) return;
    const timer = window.setInterval(() => {
      setLockoutSeconds((prev) => (prev <= 1 ? 0 : prev - 1));
    }, 1000);
    return () => window.clearInterval(timer);
  }, [lockoutSeconds]);

  if (loading) {
    return (
      <div className="auth-page">
        <div className="auth-card">
          <StateView
            kind="loading"
            title="Checking session"
            message="Verifying administrative credentials..."
          />
        </div>
      </div>
    );
  }

  if (user && adminRole) {
    return <Navigate to="/" replace />;
  }

  if (user && !adminRole) {
    return <Navigate to="/access-denied" replace />;
  }

  const isLocked = lockoutSeconds > 0;

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    if (submitting || isLocked) return;

    const trimmedEmail = email.trim();
    if (!trimmedEmail || !trimmedEmail.includes('@')) {
      setError('Please enter a valid administrative email address.');
      return;
    }
    if (!password) {
      setError('Please enter your password.');
      return;
    }

    setError(null);
    setSubmitting(true);
    try {
      const rateLimit = await adminApi.checkAdminLoginRateLimit(trimmedEmail);
      if (!rateLimit.allowed) {
        setLockoutSeconds(Math.max(1, rateLimit.retryAfterSeconds));
        setError(
          `Too many failed sign-in attempts. Account sign-in is temporarily locked for ${formatCountdown(rateLimit.retryAfterSeconds)}.`
        );
        return;
      }

      const role = await signIn(trimmedEmail, password);
      try {
        await adminApi.recordAdminLoginAttempt(trimmedEmail, true);
      } catch {
        // Best-effort clear of attempt counter after successful sign-in
      }

      if (!role) {
        navigate('/access-denied', { replace: true });
        return;
      }
      navigate('/', { replace: true });
    } catch (err) {
      let message = mapAuthError(err);
      try {
        const recorded = await adminApi.recordAdminLoginAttempt(trimmedEmail, false);
        if (!recorded.allowed && recorded.retryAfterSeconds > 0) {
          setLockoutSeconds(recorded.retryAfterSeconds);
          message = `Too many failed sign-in attempts. Sign-in is locked for ${formatCountdown(recorded.retryAfterSeconds)}.`;
        } else if (recorded.remainingAttempts > 0) {
          message = `${message} (${recorded.remainingAttempts} attempt${recorded.remainingAttempts === 1 ? '' : 's'} remaining before lockout.)`;
        }
      } catch {
        // Keep primary auth error message if rate-limit recording is unavailable
      }
      setError(message);
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="auth-page">
      <div className="auth-card">
        <div>
          <div className="sidebar-brand-title">XperienceFx</div>
          <h1 className="page-title">Operations Console</h1>
          <p className="page-subtitle">
            Sign in with your authorized administrative account.
          </p>
        </div>

        {isLocked && (
          <Banner
            tone="warning"
            title="Sign-in temporarily locked"
            message={`Please wait ${formatCountdown(lockoutSeconds)} before attempting to sign in again.`}
          />
        )}

        {error && !isLocked && <Banner tone="error" title="Sign-in failed" message={error} />}

        <form className="form-stack" onSubmit={handleSubmit} noValidate>
          <FormField label="Email address" htmlFor="admin-login-email">
            <input
              id="admin-login-email"
              type="email"
              className="field-input"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              autoComplete="email"
              placeholder="name@xperiencefx.com"
              disabled={submitting || isLocked}
              required
            />
          </FormField>

          <FormField label="Password" htmlFor="admin-login-password">
            <input
              id="admin-login-password"
              type="password"
              className="field-input"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              autoComplete="current-password"
              placeholder="Enter password"
              disabled={submitting || isLocked}
              required
            />
          </FormField>

          <Button type="submit" variant="primary" loading={submitting} disabled={isLocked}>
            {isLocked ? `Locked (${formatCountdown(lockoutSeconds)})` : 'Sign In'}
          </Button>
        </form>
      </div>
    </div>
  );
}
