import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import { ROLE_LABELS } from '../../auth/permissions';
import { Banner, Button, StateView } from '../../components';

export function AccessDeniedPage() {
  const { user, adminRole, refreshClaims, signOut } = useAuth();
  const navigate = useNavigate();

  const [refreshing, setRefreshing] = useState(false);
  const [signingOut, setSigningOut] = useState(false);
  const [feedback, setFeedback] = useState<{ tone: 'info' | 'error'; message: string } | null>(
    null
  );

  const handleRefresh = async () => {
    setRefreshing(true);
    setFeedback(null);
    try {
      await refreshClaims();
      setFeedback({
        tone: 'info',
        message: 'Permissions refreshed. If your role was updated, you can return to the dashboard.',
      });
    } catch {
      setFeedback({
        tone: 'error',
        message: 'Unable to refresh account permissions. Please try again.',
      });
    } finally {
      setRefreshing(false);
    }
  };

  const handleSignOut = async () => {
    setSigningOut(true);
    try {
      await signOut();
      navigate('/login', { replace: true });
    } finally {
      setSigningOut(false);
    }
  };

  const description = !user
    ? 'You must sign in with an authorized administrative account to access this console.'
    : !adminRole
      ? `The signed-in account (${user.email ?? user.uid}) does not have an active administrative role assigned.`
      : `Your current role (${ROLE_LABELS[adminRole]}) does not have permission to view the requested section.`;

  return (
    <div className="auth-page">
      <div className="auth-card">
        <StateView kind="denied" title="Access Denied" message={description} />

        {feedback && <Banner tone={feedback.tone} message={feedback.message} />}

        <div className="toolbar">
          {adminRole ? (
            <Button variant="primary" onClick={() => navigate('/', { replace: true })}>
              Go to Dashboard
            </Button>
          ) : (
            <Button variant="secondary" onClick={handleRefresh} loading={refreshing}>
              Refresh Permissions
            </Button>
          )}

          {user ? (
            <Button variant="secondary" onClick={handleSignOut} loading={signingOut}>
              Sign Out
            </Button>
          ) : (
            <Button variant="primary" onClick={() => navigate('/login', { replace: true })}>
              Go to Sign In
            </Button>
          )}
        </div>
      </div>
    </div>
  );
}
