import { useMemo } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import { Button, StateView } from '../../components';
import { SubscriptionsPage } from '../packages/SubscriptionsPage';
import { PerformancePage } from '../performance/PerformancePage';
import { InvestmentsPage } from './InvestmentsPage';

type InvestmentsTab = 'investments' | 'performance' | 'subscriptions';

export function InvestmentsTradingPage() {
  const { can } = useAuth();
  const [searchParams, setSearchParams] = useSearchParams();

  const availableTabs = useMemo(() => {
    const tabs: Array<{ id: InvestmentsTab; label: string }> = [];
    if (can('view_investments')) tabs.push({ id: 'investments', label: 'Investments' });
    if (can('submit_performance')) tabs.push({ id: 'performance', label: 'Daily Performance' });
    if (can('view_subscriptions')) tabs.push({ id: 'subscriptions', label: 'Subscriptions' });
    return tabs;
  }, [can]);

  const requestedTab = searchParams.get('tab') as InvestmentsTab | null;
  const activeTab: InvestmentsTab =
    requestedTab && availableTabs.some((t) => t.id === requestedTab)
      ? requestedTab
      : availableTabs[0]?.id ?? 'investments';

  const handleTabChange = (tab: InvestmentsTab) => {
    setSearchParams({ tab }, { replace: true });
  };

  if (availableTabs.length === 0) {
    return (
      <StateView
        kind="unavailable"
        title="Access Restricted"
        message="You do not have permission to access Investments, Daily Performance, or Subscriptions."
      />
    );
  }

  return (
    <div className="form-stack">
      <div className="card toolbar" role="tablist" aria-label="Investments & Trading Sections">
        <div className="toolbar-group">
          {availableTabs.map((tab) => (
            <Button
              key={tab.id}
              role="tab"
              aria-selected={activeTab === tab.id}
              variant={activeTab === tab.id ? 'primary' : 'secondary'}
              size="sm"
              onClick={() => handleTabChange(tab.id)}
            >
              {tab.label}
            </Button>
          ))}
        </div>
      </div>

      {activeTab === 'investments' && <InvestmentsPage />}
      {activeTab === 'performance' && <PerformancePage />}
      {activeTab === 'subscriptions' && <SubscriptionsPage />}
    </div>
  );
}
