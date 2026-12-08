import { useCallback, useEffect, useRef, useState, type FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import {
  Banner,
  Button,
  StatCard,
  StateView,
  StatusBadge,
  formatDateTime,
} from '../../components';
import { adminApi } from '../../services/adminApi';
import type {
  SupportConversationSummary,
  SupportMessageRecord,
  SupportStatus,
} from '../../types/admin';

type SupportFilter = 'all' | 'open' | 'resolved';

const POLL_INTERVAL_MS = 15_000;

function getErrorMessage(err: unknown, fallback: string): string {
  if (err instanceof Error && err.message.trim().length > 0) {
    return err.message;
  }
  return fallback;
}

export function SupportPage() {
  const { can } = useAuth();
  const canManageSupport = can('manage_support');

  const [statusFilter, setStatusFilter] = useState<SupportFilter>('all');
  const [searchInput, setSearchInput] = useState('');
  const [conversations, setConversations] = useState<SupportConversationSummary[]>([]);
  const [openCount, setOpenCount] = useState(0);
  const [totalUnread, setTotalUnread] = useState(0);
  const [listLoading, setListLoading] = useState(true);
  const [listError, setListError] = useState<string | null>(null);

  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [activeConv, setActiveConv] = useState<SupportConversationSummary | null>(null);
  const [messages, setMessages] = useState<SupportMessageRecord[]>([]);
  const [threadLoading, setThreadLoading] = useState(false);
  const [threadError, setThreadError] = useState<string | null>(null);

  const [replyText, setReplyText] = useState('');
  const [sending, setSending] = useState(false);
  const [updatingStatus, setUpdatingStatus] = useState(false);
  const [feedback, setFeedback] = useState<{ tone: 'success' | 'error'; message: string } | null>(
    null
  );

  const selectedIdRef = useRef<string | null>(null);
  selectedIdRef.current = selectedId;

  const loadConversations = useCallback(
    async (silent = false) => {
      if (!silent) {
        setListLoading(true);
        setListError(null);
      }
      try {
        const res = await adminApi.listSupportConversations({
          status: statusFilter === 'all' ? undefined : statusFilter,
          search: searchInput.trim() || undefined,
        });
        setConversations(res.items ?? []);
        setOpenCount(res.openCount ?? 0);
        setTotalUnread(res.totalUnreadByAdmin ?? 0);
      } catch (err) {
        if (!silent) {
          setListError(getErrorMessage(err, 'Unable to load support conversations.'));
        }
      } finally {
        if (!silent) {
          setListLoading(false);
        }
      }
    },
    [statusFilter, searchInput]
  );

  const loadThread = useCallback(async (conversationId: string, silent = false) => {
    if (!silent) {
      setThreadLoading(true);
      setThreadError(null);
    }
    try {
      const res = await adminApi.getSupportConversation(conversationId);
      setActiveConv(res.conversation);
      setMessages(res.messages ?? []);
      if (res.conversation.unreadByAdminCount === 0) {
        setConversations((prev) =>
          prev.map((item) =>
            item.id === conversationId ? { ...item, unreadByAdminCount: 0 } : item
          )
        );
      }
    } catch (err) {
      if (!silent) {
        setThreadError(getErrorMessage(err, 'Unable to load support conversation thread.'));
      }
    } finally {
      if (!silent) {
        setThreadLoading(false);
      }
    }
  }, []);

  useEffect(() => {
    void loadConversations(false);
  }, [loadConversations]);

  useEffect(() => {
    if (!selectedId) {
      setActiveConv(null);
      setMessages([]);
      return;
    }
    void loadThread(selectedId, false);
  }, [selectedId, loadThread]);

  // 15-second auto-poll for inbox and active thread
  useEffect(() => {
    const interval = window.setInterval(() => {
      void loadConversations(true);
      if (selectedIdRef.current) {
        void loadThread(selectedIdRef.current, true);
      }
    }, POLL_INTERVAL_MS);
    return () => window.clearInterval(interval);
  }, [loadConversations, loadThread]);

  const handleRefresh = () => {
    void loadConversations(false);
    if (selectedId) {
      void loadThread(selectedId, false);
    }
  };

  const handleSendReply = async (e: FormEvent) => {
    e.preventDefault();
    if (!canManageSupport || !selectedId || sending) return;
    const trimmed = replyText.trim();
    if (!trimmed) return;

    setSending(true);
    setFeedback(null);
    try {
      await adminApi.replySupportConversation({
        conversationId: selectedId,
        message: trimmed,
      });
      setReplyText('');
      setFeedback({ tone: 'success', message: 'Reply sent to investor.' });
      await Promise.all([loadThread(selectedId, true), loadConversations(true)]);
    } catch (err) {
      setFeedback({
        tone: 'error',
        message: getErrorMessage(err, 'Unable to send support reply.'),
      });
    } finally {
      setSending(false);
    }
  };

  const handleToggleStatus = async (nextStatus: SupportStatus) => {
    if (!canManageSupport || !selectedId || updatingStatus) return;
    setUpdatingStatus(true);
    setFeedback(null);
    try {
      await adminApi.updateSupportStatus({
        conversationId: selectedId,
        status: nextStatus,
      });
      setFeedback({
        tone: 'success',
        message:
          nextStatus === 'resolved'
            ? 'Conversation marked as resolved.'
            : 'Conversation reopened.',
      });
      await Promise.all([loadThread(selectedId, true), loadConversations(true)]);
    } catch (err) {
      setFeedback({
        tone: 'error',
        message: getErrorMessage(err, 'Unable to update conversation status.'),
      });
    } finally {
      setUpdatingStatus(false);
    }
  };

  return (
    <div className="form-stack">
      <div className="page-header">
        <div>
          <h1 className="page-title">Support Inbox</h1>
          <p className="page-subtitle">
            Respond to investor support tickets and track resolution status. Auto-refreshes every 15 seconds.
          </p>
        </div>
        <Button variant="secondary" size="sm" onClick={handleRefresh} loading={listLoading}>
          Refresh
        </Button>
      </div>

      <div className="stats-grid">
        <StatCard label="Open Conversations" value={openCount.toLocaleString()} />
        <StatCard label="Unread Messages" value={totalUnread.toLocaleString()} />
        <StatCard label="Matching Threads" value={conversations.length.toLocaleString()} />
      </div>

      {feedback && (
        <Banner
          tone={feedback.tone}
          message={feedback.message}
          action={
            <Button size="sm" variant="ghost" onClick={() => setFeedback(null)}>
              Dismiss
            </Button>
          }
        />
      )}

      <div className="card toolbar">
        <div className="toolbar-group" role="tablist" aria-label="Support status filter">
          {(['all', 'open', 'resolved'] as const).map((filter) => (
            <Button
              key={filter}
              role="tab"
              aria-selected={statusFilter === filter}
              size="sm"
              variant={statusFilter === filter ? 'primary' : 'secondary'}
              onClick={() => setStatusFilter(filter)}
            >
              {filter === 'all' ? 'All' : filter === 'open' ? 'Open' : 'Resolved'}
            </Button>
          ))}
        </div>

        <input
          type="search"
          aria-label="Search support conversations"
          className="field-input"
          style={{ maxWidth: '300px' }}
          placeholder="Search subject, investor, email, ref..."
          value={searchInput}
          onChange={(e) => setSearchInput(e.target.value)}
        />
      </div>

      <div className="support-split">
        <section className="card form-stack" aria-label="Support conversation list">
          <h2 className="section-title">Conversations</h2>
          {listLoading ? (
            <StateView kind="loading" title="Loading inbox" />
          ) : listError ? (
            <StateView kind="error" message={listError} onRetry={() => void loadConversations()} />
          ) : conversations.length === 0 ? (
            <StateView
              kind="empty"
              title="No support conversations"
              message="No support threads match the selected filter."
            />
          ) : (
            <div className="support-list">
              {conversations.map((conv) => (
                <button
                  key={conv.id}
                  type="button"
                  className={`support-item ${selectedId === conv.id ? 'active' : ''}`}
                  onClick={() => setSelectedId(conv.id)}
                >
                  <div className="toolbar">
                    <strong style={{ fontSize: 'var(--text-sm)' }}>
                      {conv.subject || 'Support Request'}
                    </strong>
                    <div className="toolbar-group">
                      {conv.unreadByAdminCount > 0 && (
                        <StatusBadge
                          label={`${conv.unreadByAdminCount} unread`}
                          tone="error"
                        />
                      )}
                      <StatusBadge
                        label={conv.status}
                        tone={conv.status === 'open' ? 'warning' : 'success'}
                      />
                    </div>
                  </div>
                  <div className="stat-label">
                    {conv.userDisplayName} · {conv.userEmail || conv.userId}
                  </div>
                  <div className="stat-hint" style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                    {conv.lastMessagePreview || 'No messages yet'}
                  </div>
                  <div className="stat-hint tabular-nums">
                    {formatDateTime(conv.lastMessageAt ?? conv.createdAt)}
                  </div>
                </button>
              ))}
            </div>
          )}
        </section>

        <section className="card form-stack" aria-label="Selected support thread">
          {!selectedId ? (
            <StateView
              kind="empty"
              title="Select a conversation"
              message="Choose a support ticket from the inbox to inspect messages and reply."
            />
          ) : threadLoading && !activeConv ? (
            <StateView kind="loading" title="Loading conversation" />
          ) : threadError && !activeConv ? (
            <StateView
              kind="error"
              message={threadError}
              onRetry={() => void loadThread(selectedId)}
            />
          ) : !activeConv ? (
            <StateView kind="empty" title="Conversation not found" />
          ) : (
            <>
              <div className="toolbar">
                <div>
                  <h2 className="section-title">{activeConv.subject || 'Support Request'}</h2>
                  <div className="stat-label">
                    <Link to={`/users/${activeConv.userId}`} style={{ textDecoration: 'underline' }}>
                      {activeConv.userDisplayName}
                    </Link>
                    {activeConv.userEmail ? ` · ${activeConv.userEmail}` : ''}
                    {activeConv.category ? ` · ${activeConv.category}` : ''}
                    {activeConv.reference ? ` · Ref: ${activeConv.reference}` : ''}
                  </div>
                </div>

                <div className="toolbar-group">
                  <StatusBadge
                    label={activeConv.status}
                    tone={activeConv.status === 'open' ? 'warning' : 'success'}
                  />
                  {canManageSupport && (
                    <Button
                      size="sm"
                      variant={activeConv.status === 'open' ? 'secondary' : 'primary'}
                      loading={updatingStatus}
                      onClick={() =>
                        void handleToggleStatus(
                          activeConv.status === 'open' ? 'resolved' : 'open'
                        )
                      }
                    >
                      {activeConv.status === 'open' ? 'Resolve' : 'Reopen'}
                    </Button>
                  )}
                </div>
              </div>

              <div className="support-thread">
                {messages.length === 0 ? (
                  <StateView
                    kind="empty"
                    title="No messages yet"
                    message="Messages in this thread will appear chronologically here."
                  />
                ) : (
                  messages.map((msg) => (
                    <div
                      key={msg.id}
                      className={`support-bubble ${
                        msg.senderRole === 'admin' ? 'support-bubble-admin' : 'support-bubble-user'
                      }`}
                    >
                      <div className="support-bubble-meta">
                        <strong>{msg.senderName || (msg.senderRole === 'admin' ? 'Support' : 'Investor')}</strong>
                        {' · '}
                        <span className="tabular-nums">{formatDateTime(msg.createdAt)}</span>
                      </div>
                      <div style={{ whiteSpace: 'pre-wrap' }}>{msg.body}</div>
                    </div>
                  ))
                )}
              </div>

              {canManageSupport ? (
                <form className="form-stack" onSubmit={handleSendReply}>
                  <textarea
                    aria-label="Support reply message"
                    className="field-textarea"
                    rows={3}
                    maxLength={2000}
                    placeholder="Write a clear response to the investor..."
                    value={replyText}
                    onChange={(e) => setReplyText(e.target.value)}
                    disabled={sending}
                  />
                  <div className="toolbar">
                    <span className="stat-label">{replyText.trim().length} / 2000 characters</span>
                    <Button
                      type="submit"
                      variant="primary"
                      size="sm"
                      loading={sending}
                      disabled={!replyText.trim()}
                    >
                      Send Reply
                    </Button>
                  </div>
                </form>
              ) : (
                <Banner
                  tone="info"
                  message="You have read-only access to support conversations. Replying or resolving tickets requires manage_support permission."
                />
              )}
            </>
          )}
        </section>
      </div>
    </div>
  );
}
