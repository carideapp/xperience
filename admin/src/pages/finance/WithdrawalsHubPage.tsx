import { useMemo } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import { Button, StateView } from '../../components';
import { DepositsPage } from './DepositsPage';
import { TransactionsPage } from './TransactionsPage';
import { WithdrawalsPage } from './WithdrawalsPage';

type WithdrawalsTab = 'requests' | 'deposits' | 'transactions';

export function WithdrawalsHubPage() {
  const { can } = useAuth();
  const [searchParams, setSearchParams] = useSearchParams();

  const availableTabs = useMemo(() => {
    const tabs: Array<{ id: WithdrawalsTab; label: string }> = [];
    if (can('manage_withdrawals')) tabs.push({ id: 'requests', label: 'Withdrawal Requests' });
    if (can('view_finance')) tabs.push({ id: 'deposits', label: 'Deposits' });
    if (can('view_finance')) tabs.push({ id: 'transactions', label: 'Transaction Ledger' });
    return tabs;
  }, [can]);

  const requestedTab = searchParams.get('tab') as WithdrawalsTab | null;
  const activeTab: WithdrawalsTab =
    requestedTab && availableTabs.some((t) => t.id === requestedTab)
      ? requestedTab
      : availableTabs[0]?.id ?? 'requests';

  const handleTabChange = (tab: WithdrawalsTab) => {
    setSearchParams({ tab }, { replace: true });
  };

  if (availableTabs.length === 0) {
    return (
      <StateView
        kind="unavailable"
        title="Access Restricted"
        message="You do not have permission to view withdrawals, deposits, or financial ledgers."
      />
    );
  }

  return (
    <div className="form-stack">
      <div className="card toolbar" role="tablist" aria-label="Financial Operations Sections">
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

      {activeTab === 'requests' && <WithdrawalsPage />}
      {activeTab === 'deposits' && <DepositsPage />}
      {activeTab === 'transactions' && <TransactionsPage />}
    </div>
  );
}
