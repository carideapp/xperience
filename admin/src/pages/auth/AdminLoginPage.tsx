import { useState, type FormEvent } from 'react';
import { Navigate, useNavigate } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import { Banner, Button, FormField, StateView } from '../../components';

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

export function AdminLoginPage() {
  const { user, adminRole, loading, signIn } = useAuth();
  const navigate = useNavigate();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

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

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    if (submitting) return;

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
      const role = await signIn(trimmedEmail, password);
      if (!role) {
        navigate('/access-denied', { replace: true });
        return;
      }
      navigate('/', { replace: true });
    } catch (err) {
      setError(mapAuthError(err));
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

        {error && <Banner tone="error" title="Sign-in failed" message={error} />}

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
              disabled={submitting}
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
              disabled={submitting}
              required
            />
          </FormField>

          <Button type="submit" variant="primary" loading={submitting}>
            Sign In
          </Button>
        </form>
      </div>
    </div>
  );
}
