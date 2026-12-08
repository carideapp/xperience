import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import '../../../domain/repositories/repositories.dart';
import 'notifications_profile_view_model.dart';

class HelpAndSupportScreen extends StatefulWidget {
  const HelpAndSupportScreen({
    super.key,
    required this.viewModel,
    this.supportRepository,
    this.onOpenConversations,
  });

  final NotificationsProfileViewModel viewModel;
  final SupportRepository? supportRepository;
  final VoidCallback? onOpenConversations;

  @override
  State<HelpAndSupportScreen> createState() => _HelpAndSupportScreenState();
}

class _HelpAndSupportScreenState extends State<HelpAndSupportScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  static const _topics = [
    (
      icon: Icons.workspace_premium_outlined,
      title: 'Subscriptions and packages',
      subtitle: 'Validity, renewal and expiry',
      category: 'Subscription',
      answer:
          'A subscription grants access to your selected package for its configured validity period. Investment duration cannot exceed your remaining subscription validity.',
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Deposits and payments',
      subtitle: 'Track a payment or get a receipt',
      category: 'Deposits',
      answer:
          'All deposits are verified server-side before crediting your NGN or USD wallet. Check your Wallet transaction history for payment references.',
    ),
    (
      icon: Icons.pie_chart_outline_rounded,
      title: 'Investments and performance',
      subtitle: 'Maturity, capital and reported results',
      category: 'Investments',
      answer:
          'Daily performance is recorded as reported P&L per package and is not guaranteed. Capital remains locked until investment maturity.',
    ),
    (
      icon: Icons.arrow_upward_rounded,
      title: 'Withdrawals',
      subtitle: 'Eligibility, Saturday window and statuses',
      category: 'Withdrawal',
      answer:
          'Profit withdrawals follow the configured Saturday withdrawal window. Capital withdrawals become eligible once an investment reaches maturity.',
    ),
    (
      icon: Icons.shield_outlined,
      title: 'Security and account',
      subtitle: 'Protect or recover your account',
      category: 'Security',
      answer:
          'Manage your password, authenticator MFA, passkeys, Transaction PIN, and active sessions in Security Centre.',
    ),
  ];

  SupportRepository? _resolveSupportRepository(BuildContext context) {
    if (widget.supportRepository != null) return widget.supportRepository;
    if (widget.viewModel.supportRepository != null) {
      return widget.viewModel.supportRepository;
    }
    try {
      return context.read<SupportRepository>();
    } catch (_) {
      return null;
    }
  }

  void _openConversations(BuildContext context) {
    if (widget.onOpenConversations != null) {
      widget.onOpenConversations!();
      return;
    }
    final repo = _resolveSupportRepository(context);
    if (repo == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SupportConversationsScreen(
          supportRepository: repo,
          viewModel: widget.viewModel,
        ),
      ),
    );
  }

  void _openContactSupport(
    BuildContext context, {
    String? initialCategory,
  }) {
    final repo = _resolveSupportRepository(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContactSupportScreen(
          viewModel: widget.viewModel,
          supportRepository: repo,
          initialCategory: initialCategory,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _topics
        : _topics
            .where(
              (t) =>
                  t.title.toLowerCase().contains(q) ||
                  t.subtitle.toLowerCase().contains(q),
            )
            .toList();

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final unreadCount = widget.viewModel.unreadSupportCount;
        final platformConfig = widget.viewModel.platformConfig;
        final supportEmail = platformConfig?.supportEmail;
        final supportPhone = platformConfig?.supportPhone;
        final hasDirectChannels =
            (supportEmail != null && supportEmail.isNotEmpty) ||
                (supportPhone != null && supportPhone.isNotEmpty);

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const _SupportHeroCard(
                title: 'How can I help?',
                subtitle: 'Find clear answers or contact the support team.',
                pillIcon: Icons.support_agent_rounded,
                pillLabel: 'Help & support centre',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                  child: Material(
                    color: colors.transparent,
                    child: InkWell(
                      onTap: () => _openConversations(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: AppSpacing.iconBadgeSize,
                              height: AppSpacing.iconBadgeSize,
                              decoration: BoxDecoration(
                                color: colors.accentTintSurface,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.forum_outlined,
                                size: AppSpacing.iconSm,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'My support conversations',
                                    style: typography.cardTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    'View open tickets and support replies',
                                    style: typography.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            if (unreadCount > 0) ...[
                              const SizedBox(width: AppSpacing.sm),
                              XfxStatusBadge(
                                label: '$unreadCount unread',
                                tone: XfxBadgeTone.primary,
                              ),
                            ],
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: AppSpacing.iconSm,
                              color: colors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (hasDirectChannels) ...[
                const SizedBox(height: AppSpacing.md),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: AppSpacing.iconBadgeSize,
                            height: AppSpacing.iconBadgeSize,
                            decoration: BoxDecoration(
                              color: colors.infoSurface,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusMd),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.contact_support_outlined,
                              size: AppSpacing.iconSm,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Direct support channels',
                              style: typography.cardTitle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (supportEmail != null && supportEmail.isNotEmpty)
                        XfxKeyValueRow(
                          label: 'Email',
                          value: supportEmail,
                          showDivider:
                              supportPhone != null && supportPhone.isNotEmpty,
                        ),
                      if (supportPhone != null && supportPhone.isNotEmpty)
                        XfxKeyValueRow(
                          label: 'Phone',
                          value: supportPhone,
                          showDivider: false,
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              XfxTextField(
                label: 'Search help',
                hint: 'Search subscriptions, wallet or security',
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: AppSpacing.md),
              if (filtered.isEmpty)
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: XfxStateView(
                    kind: XfxStateKind.noResults,
                    title: 'No matching help topics',
                    message: 'Try another keyword or contact our support team.',
                    actionLabel: 'Clear search',
                    onAction: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.xs,
                    bottom: AppSpacing.sm,
                  ),
                  child: Text(
                    'Help topics',
                    style: typography.captionStrong.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                XfxCard(
                  elevated: true,
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < filtered.length; i++)
                          _SupportTopicRow(
                            icon: filtered[i].icon,
                            title: filtered[i].title,
                            subtitle: filtered[i].subtitle,
                            showDivider: i < filtered.length - 1,
                            onTap: () => showXfxBottomSheet<void>(
                              context: context,
                              title: filtered[i].title,
                              subtitle: filtered[i].subtitle,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    filtered[i].answer,
                                    style: typography.body,
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  XfxButton(
                                    label: 'Contact support about this',
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      _openContactSupport(
                                        context,
                                        initialCategory: filtered[i].category,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Contact support',
                onPressed: () => _openContactSupport(context),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

class SupportConversationsScreen extends StatefulWidget {
  const SupportConversationsScreen({
    super.key,
    required this.supportRepository,
    this.viewModel,
    this.onOpenConversation,
    this.onNewConversation,
  });

  final SupportRepository supportRepository;
  final NotificationsProfileViewModel? viewModel;
  final ValueChanged<SupportConversation>? onOpenConversation;
  final VoidCallback? onNewConversation;

  @override
  State<SupportConversationsScreen> createState() =>
      _SupportConversationsScreenState();
}

class _SupportConversationsScreenState
    extends State<SupportConversationsScreen> {
  late Stream<List<SupportConversation>> _conversationsStream;

  @override
  void initState() {
    super.initState();
    _conversationsStream = widget.supportRepository.watchConversations();
  }

  @override
  void didUpdateWidget(covariant SupportConversationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.supportRepository != widget.supportRepository) {
      _conversationsStream = widget.supportRepository.watchConversations();
    }
  }

  void _retry() {
    setState(() {
      _conversationsStream = widget.supportRepository.watchConversations();
    });
  }

  void _openConversation(SupportConversation conversation) {
    if (widget.onOpenConversation != null) {
      widget.onOpenConversation!(conversation);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SupportChatScreen(
          conversationId: conversation.id,
          initialConversation: conversation,
          supportRepository: widget.supportRepository,
        ),
      ),
    );
  }

  void _openNewConversation() {
    if (widget.onNewConversation != null) {
      widget.onNewConversation!();
      return;
    }
    final vm = widget.viewModel;
    if (vm == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContactSupportScreen(
          viewModel: vm,
          supportRepository: widget.supportRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: StreamBuilder<List<SupportConversation>>(
        stream: _conversationsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return ListView(
              padding: AppSpacing.screenPadding,
              children: const [
                XfxCard(
                  elevated: true,
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: XfxStateView(
                    kind: XfxStateKind.loading,
                    message: 'Loading support conversations...',
                  ),
                ),
              ],
            );
          }

          if (snapshot.hasError) {
            return ListView(
              padding: AppSpacing.screenPadding,
              children: [
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: XfxStateView.fromException(
                    AppException.from(snapshot.error!),
                    onRetry: _retry,
                  ),
                ),
              ],
            );
          }

          final conversations = snapshot.data ?? const <SupportConversation>[];
          final canStartNew =
              widget.onNewConversation != null || widget.viewModel != null;

          if (conversations.isEmpty) {
            return ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const _SupportHeroCard(
                  title: 'Support conversations',
                  subtitle:
                      'Track your requests and reply directly to our support team.',
                  pillIcon: Icons.forum_outlined,
                  pillLabel: 'Direct support inbox',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: XfxStateView(
                    kind: XfxStateKind.empty,
                    title: 'No support conversations yet',
                    message:
                        'Start a new conversation whenever you need help with your account.',
                    actionLabel: canStartNew ? 'New conversation' : null,
                    onAction: canStartNew ? _openNewConversation : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            );
          }

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _SupportHeroCard(
                title: 'Support conversations',
                subtitle:
                    'Track your requests and reply directly to our support team.',
                pillIcon: Icons.forum_outlined,
                pillLabel:
                    '${conversations.length} ${conversations.length == 1 ? 'conversation' : 'conversations'}',
              ),
              if (canStartNew) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxButton(
                  label: 'New conversation',
                  icon: Icons.add_comment_outlined,
                  onPressed: _openNewConversation,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              ...conversations.map(
                (conv) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: XfxCard(
                    elevated: true,
                    borderRadius: AppSpacing.radiusLg,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    onTap: () => _openConversation(conv),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: AppSpacing.iconBadgeSize,
                          height: AppSpacing.iconBadgeSize,
                          decoration: BoxDecoration(
                            color: conv.isResolved
                                ? colors.successSurface
                                : colors.accentTintSurface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            conv.isResolved
                                ? Icons.check_circle_outline_rounded
                                : Icons.chat_bubble_outline_rounded,
                            size: AppSpacing.iconSm,
                            color: conv.isResolved
                                ? colors.success
                                : colors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      conv.subject.isEmpty
                                          ? 'Support request'
                                          : conv.subject,
                                      style: typography.cardTitle,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  XfxStatusBadge(
                                    label: conv.isResolved
                                        ? 'Resolved'
                                        : 'Open',
                                    tone: conv.isResolved
                                        ? XfxBadgeTone.success
                                        : XfxBadgeTone.primary,
                                  ),
                                ],
                              ),
                              if (conv.lastMessagePreview.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  conv.lastMessagePreview,
                                  style: typography.bodyMuted,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      [
                                        if (conv.category != null)
                                          conv.category!,
                                        AppFormatters.formatDateTime(
                                          conv.lastMessageAt,
                                        ),
                                      ].join(' · '),
                                      style: typography.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (conv.unreadByUserCount > 0) ...[
                                    const SizedBox(width: AppSpacing.sm),
                                    XfxStatusBadge(
                                      label:
                                          '${conv.unreadByUserCount} unread',
                                      tone: XfxBadgeTone.warning,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          );
        },
      ),
    );
  }
}

class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({
    super.key,
    required this.conversationId,
    required this.supportRepository,
    this.initialConversation,
  });

  final String conversationId;
  final SupportRepository supportRepository;
  final SupportConversation? initialConversation;

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  late Stream<List<SupportMessage>> _messagesStream;
  bool _isSending = false;
  AppException? _sendError;
  String? _lastMarkedAdminMessageId;

  @override
  void initState() {
    super.initState();
    _messagesStream =
        widget.supportRepository.watchMessages(widget.conversationId);
    _markReadQuietly();
  }

  @override
  void didUpdateWidget(covariant SupportChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId != widget.conversationId ||
        oldWidget.supportRepository != widget.supportRepository) {
      _messagesStream =
          widget.supportRepository.watchMessages(widget.conversationId);
      _lastMarkedAdminMessageId = null;
      _markReadQuietly();
    }
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _markReadQuietly() async {
    try {
      await widget.supportRepository.markConversationRead(
        widget.conversationId,
      );
    } catch (_) {
      // Non-blocking read acknowledgement; chat remains usable.
    }
  }

  void _retry() {
    setState(() {
      _messagesStream =
          widget.supportRepository.watchMessages(widget.conversationId);
    });
  }

  Future<void> _sendReply() async {
    final body = _messageCtrl.text.trim();
    if (body.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
      _sendError = null;
    });

    try {
      await widget.supportRepository.sendMessage(
        conversationId: widget.conversationId,
        message: body,
      );
      if (!mounted) return;
      _messageCtrl.clear();
      setState(() {
        _isSending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _sendError = AppException.from(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final headerTitle =
        (widget.initialConversation?.subject.isNotEmpty ?? false)
            ? widget.initialConversation!.subject
            : 'Support chat';

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        title: headerTitle,
        actions: [
          if (widget.initialConversation != null)
            Center(
              child: XfxStatusBadge(
                label: widget.initialConversation!.isResolved
                    ? 'Resolved'
                    : 'Open',
                tone: widget.initialConversation!.isResolved
                    ? XfxBadgeTone.success
                    : XfxBadgeTone.primary,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<SupportMessage>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: AppSpacing.screenPadding,
                      child: XfxCard(
                        elevated: true,
                        padding: EdgeInsets.all(AppSpacing.xl),
                        child: XfxStateView(
                          kind: XfxStateKind.loading,
                          message: 'Loading messages...',
                        ),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: AppSpacing.screenPadding,
                      child: XfxCard(
                        elevated: true,
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: XfxStateView.fromException(
                          AppException.from(snapshot.error!),
                          onRetry: _retry,
                        ),
                      ),
                    ),
                  );
                }

                final messages = snapshot.data ?? const <SupportMessage>[];
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: AppSpacing.screenPadding,
                      child: XfxCard(
                        elevated: true,
                        padding: EdgeInsets.all(AppSpacing.xl),
                        child: XfxStateView(
                          kind: XfxStateKind.empty,
                          title: 'No messages yet',
                          message:
                              'Send a reply below to continue this conversation.',
                        ),
                      ),
                    ),
                  );
                }

                final lastAdmin = messages.lastWhere(
                  (m) => m.isAdmin,
                  orElse: () => messages.first,
                );
                if (lastAdmin.isAdmin &&
                    lastAdmin.id != _lastMarkedAdminMessageId) {
                  _lastMarkedAdminMessageId = lastAdmin.id;
                  _markReadQuietly();
                }

                return ListView.separated(
                  controller: _scrollCtrl,
                  padding: AppSpacing.screenPadding,
                  itemCount: messages.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    return _SupportMessageBubble(message: msg);
                  },
                );
              },
            ),
          ),
          if (_sendError != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
                vertical: AppSpacing.xs,
              ),
              child: XfxBanner(
                variant: XfxBannerVariant.error,
                message: _sendError!.message,
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              border: Border(
                top: BorderSide(
                  color: colors.border,
                  width: AppSpacing.borderHairline,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: AppSpacing.cardShadowBlur,
                  offset: const Offset(0, -AppSpacing.xs),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageCtrl,
                        minLines: 1,
                        maxLines: 4,
                        enabled: !_isSending,
                        style: typography.inputValue,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendReply(),
                        decoration: const InputDecoration(
                          hintText: 'Write a reply...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    SizedBox(
                      height: AppSpacing.buttonHeightCompact,
                      width: AppSpacing.buttonHeightCompact,
                      child: Material(
                        color: colors.primary,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        child: InkWell(
                          onTap: _isSending ? null : _sendReply,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          child: Center(
                            child: _isSending
                                ? SizedBox(
                                    width: AppSpacing.iconSm,
                                    height: AppSpacing.iconSm,
                                    child: CircularProgressIndicator(
                                      strokeWidth:
                                          AppSpacing.spinnerStrokeWidthCompact,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        colors.onPrimary,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.send_rounded,
                                    size: AppSpacing.iconSm,
                                    color: colors.onPrimary,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportMessageBubble extends StatelessWidget {
  const _SupportMessageBubble({required this.message});

  final SupportMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isUser = message.isUser;

    final bubbleColor = isUser ? colors.primary : colors.surfaceElevated;
    final bodyStyle = isUser
        ? typography.body.copyWith(color: colors.onPrimary)
        : typography.body;
    final timeStyle = isUser
        ? typography.caption.copyWith(color: colors.heroTextMuted)
        : typography.caption;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppSpacing.radiusLg),
              topRight: const Radius.circular(AppSpacing.radiusLg),
              bottomLeft: Radius.circular(
                isUser ? AppSpacing.radiusLg : AppSpacing.xs,
              ),
              bottomRight: Radius.circular(
                isUser ? AppSpacing.xs : AppSpacing.radiusLg,
              ),
            ),
            border: isUser
                ? null
                : Border.all(
                    color: colors.border,
                    width: AppSpacing.borderHairline,
                  ),
            boxShadow: [
              BoxShadow(
                color: colors.cardShadow,
                blurRadius: AppSpacing.md,
                offset: const Offset(0, AppSpacing.xs),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                Text(
                  message.senderName.isEmpty
                      ? 'Support team'
                      : message.senderName,
                  style: typography.captionStrong.copyWith(
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(message.body, style: bodyStyle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppFormatters.formatDateTime(message.createdAt),
                style: timeStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({
    super.key,
    required this.viewModel,
    this.supportRepository,
    this.initialCategory,
    this.initialReference,
  });

  final NotificationsProfileViewModel viewModel;
  final SupportRepository? supportRepository;
  final String? initialCategory;
  final String? initialReference;

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  static const _categories = [
    'Withdrawal',
    'Deposits',
    'Subscription',
    'Investments',
    'Security',
    'Privacy & data',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  late String _category;
  late final TextEditingController _referenceCtrl;
  final _subjectCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _category = (widget.initialCategory != null &&
            _categories.contains(widget.initialCategory))
        ? widget.initialCategory!
        : _categories.first;
    _referenceCtrl =
        TextEditingController(text: widget.initialReference ?? '');
  }

  @override
  void dispose() {
    _referenceCtrl.dispose();
    _subjectCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  SupportRepository? _resolveSupportRepository(BuildContext context) {
    if (widget.supportRepository != null) return widget.supportRepository;
    if (widget.viewModel.supportRepository != null) {
      return widget.viewModel.supportRepository;
    }
    try {
      return context.read<SupportRepository>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ref = _referenceCtrl.text.trim();
    final subject = _subjectCtrl.text.trim();
    final message = _messageCtrl.text.trim();
    final repo = _resolveSupportRepository(context);

    final conversationId = await widget.viewModel.createSupportConversation(
      subject: subject,
      message: message,
      category: _category,
      reference: ref.isEmpty ? null : ref,
      repositoryOverride: repo,
    );

    if (conversationId != null && repo != null && mounted) {
      final now = DateTime.now();
      final createdConversation = SupportConversation(
        id: conversationId,
        userId: widget.viewModel.profile?.uid ?? '',
        subject: subject,
        category: _category,
        reference: ref.isEmpty ? null : ref,
        status: 'open',
        unreadByUserCount: 0,
        lastMessagePreview: message,
        lastMessageAt: now,
        lastMessageSenderRole: 'user',
        createdAt: now,
        updatedAt: now,
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => SupportChatScreen(
            conversationId: conversationId,
            initialConversation: createdConversation,
            supportRepository: repo,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const _SupportHeroCard(
                  title: 'Contact support',
                  subtitle:
                      'Share only the details needed to resolve your issue.',
                  pillIcon: Icons.mark_chat_unread_outlined,
                  pillLabel: 'Start a support conversation',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        style: typography.inputValue,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'Related reference (optional)',
                        controller: _referenceCtrl,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'Subject',
                        controller: _subjectCtrl,
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          final requiredErr =
                              AppValidators.requiredField(v, label: 'Subject');
                          if (requiredErr != null) return requiredErr;
                          if (v!.trim().length < 3) {
                            return 'Subject must be at least 3 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'Message',
                        controller: _messageCtrl,
                        maxLines: 4,
                        textInputAction: TextInputAction.newline,
                        validator: (v) {
                          final requiredErr =
                              AppValidators.requiredField(v, label: 'Message');
                          if (requiredErr != null) return requiredErr;
                          if (v!.trim().length < 3) {
                            return 'Message must be at least 3 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Never include passwords, PINs, verification codes or recovery codes.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Send message',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SupportConfirmationScreen extends StatelessWidget {
  const SupportConfirmationScreen({
    super.key,
    this.relatedReference,
  });

  final String? relatedReference;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const _SupportHeroCard(
            title: 'Message received',
            subtitle: 'Your support request is in the queue.',
            pillIcon: Icons.check_circle_outline_rounded,
            pillLabel: 'Request submitted',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: AppSpacing.iconBadgeSize,
                      height: AppSpacing.iconBadgeSize,
                      decoration: BoxDecoration(
                        color: colors.successSurface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.success,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Support request submitted',
                            style: typography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'We’ll reply through your registered contact channel.',
                            style: typography.bodyMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (relatedReference != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxKeyValueRow(
                    label: 'Related reference',
                    value: relatedReference!,
                    showDivider: false,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              'Do not send a duplicate request while you wait.',
              style: typography.bodyMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Back to support',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

class ClosureRequestScreen extends StatefulWidget {
  const ClosureRequestScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<ClosureRequestScreen> createState() => _ClosureRequestScreenState();
}

class _ClosureRequestScreenState extends State<ClosureRequestScreen> {
  static const _reasons = [
    'No longer using the platform',
    'Switching to another service',
    'Privacy or data preferences',
    'Other',
  ];

  String? _selectedReason;
  String? _reasonError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final activeInv = vm.activeInvestmentsCount;
        final pendingWd = vm.pendingWithdrawalsCount;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const _SupportHeroCard(
                title: 'Request account closure',
                subtitle: 'Review your account before requesting closure.',
                pillIcon: Icons.no_accounts_outlined,
                pillLabel: 'Account closure review',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: AppSpacing.iconBadgeSize,
                      height: AppSpacing.iconBadgeSize,
                      decoration: BoxDecoration(
                        color: colors.infoSurface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your funds remain accessible',
                            style: typography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Resolve outstanding investments, balances and requests before closure can be completed.',
                            style: typography.bodyMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XfxKeyValueRow(
                      label: 'Active investments',
                      subtitle: 'Review maturity and eligibility',
                      value: activeInv != null
                          ? '$activeInv'
                          : 'Check Investments',
                    ),
                    XfxKeyValueRow(
                      label: 'Pending withdrawals',
                      subtitle: 'Await final status',
                      value: pendingWd != null
                          ? '$pendingWd'
                          : 'Check Withdrawals',
                    ),
                    const XfxKeyValueRow(
                      label: 'Financial records',
                      subtitle: 'Retained as required by law',
                      value: 'Retained',
                      showDivider: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedReason,
                  style: typography.inputValue,
                  hint: Text('Select a reason', style: typography.bodyMuted),
                  decoration: InputDecoration(
                    labelText: 'Reason for closure',
                    errorText: _reasonError,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                  items: _reasons
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setState(() {
                    _selectedReason = v;
                    _reasonError = null;
                  }),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Review closure request',
                onPressed: () {
                  if (_selectedReason == null) {
                    setState(() => _reasonError = 'Select a reason.');
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ClosureReviewScreen(
                        viewModel: vm,
                        reason: _selectedReason!,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              XfxButton(
                label: 'Keep my account',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

class ClosureReviewScreen extends StatefulWidget {
  const ClosureReviewScreen({
    super.key,
    required this.viewModel,
    required this.reason,
  });

  final NotificationsProfileViewModel viewModel;
  final String reason;

  @override
  State<ClosureReviewScreen> createState() => _ClosureReviewScreenState();
}

class _ClosureReviewScreenState extends State<ClosureReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.viewModel.requestAccountClosure(widget.reason);
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const ClosurePendingScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final hasOutstanding = (vm.activeInvestmentsCount ?? 0) > 0 ||
            (vm.pendingWithdrawalsCount ?? 0) > 0;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const _SupportHeroCard(
                  title: 'Review closure request',
                  subtitle:
                      'This request does not immediately delete financial records.',
                  pillIcon: Icons.verified_user_outlined,
                  pillLabel: 'Security confirmation',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (hasOutstanding) ...[
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: AppSpacing.iconBadgeSize,
                          height: AppSpacing.iconBadgeSize,
                          decoration: BoxDecoration(
                            color: colors.warningSurface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.warning_amber_rounded,
                            size: AppSpacing.iconSm,
                            color: colors.warning,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Outstanding items need resolution',
                                style: typography.cardTitle,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Your active investment and pending withdrawal must be settled first.',
                                style: typography.bodyMuted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'You can submit a request for review. The team will explain the steps needed before final closure.',
                        style: typography.bodyMuted,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      XfxPinInput(
                        controller: _codeCtrl,
                        length: 6,
                        label: 'Authenticator code',
                        validator: (v) => AppValidators.otp(v, length: 6),
                      ),
                    ],
                  ),
                ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Submit closure request',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.sm),
                XfxButton(
                  label: 'Cancel',
                  variant: XfxButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ClosurePendingScreen extends StatelessWidget {
  const ClosurePendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const _SupportHeroCard(
            title: 'Closure request received',
            subtitle:
                'Your account remains available while the request is reviewed.',
            pillIcon: Icons.hourglass_top_rounded,
            pillLabel: 'Pending review',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppSpacing.iconBadgeSize,
                  height: AppSpacing.iconBadgeSize,
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.hourglass_top_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.warning,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pending review', style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'You retain access to financial records and eligible withdrawals.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              'Support will contact you about remaining obligations and next steps.',
              style: typography.bodyMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Back to profile',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

class _SupportHeroCard extends StatelessWidget {
  const _SupportHeroCard({
    required this.title,
    required this.subtitle,
    required this.pillIcon,
    required this.pillLabel,
  });

  final String title;
  final String subtitle;
  final IconData pillIcon;
  final String pillLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: AppSpacing.cardShadowBlur,
            offset: const Offset(0, AppSpacing.cardShadowOffsetY),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        child: Stack(
          children: [
            Positioned(
              right: -AppSpacing.xxxl,
              top: -AppSpacing.xxxl,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 2.8,
                  height: AppSpacing.huge * 2.8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Positioned(
              left: -AppSpacing.huge,
              bottom: -AppSpacing.huge,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 2.1,
                  height: AppSpacing.huge * 2.1,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: typography.pageTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle,
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      border: Border.all(
                        color: colors.heroBorder,
                        width: AppSpacing.borderHairline,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          pillIcon,
                          size: AppSpacing.iconXs,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            pillLabel,
                            style: typography.captionStrong.copyWith(
                              color: colors.onPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportTopicRow extends StatelessWidget {
  const _SupportTopicRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.showDivider,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSpacing.iconBadgeSize,
                    height: AppSpacing.iconBadgeSize,
                    decoration: BoxDecoration(
                      color: colors.accentTintSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: AppSpacing.iconSm,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: typography.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle,
                          style: typography.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            color: colors.border,
            height: AppSpacing.borderHairline,
            indent: AppSpacing.lg + AppSpacing.iconBadgeSize + AppSpacing.md,
            endIndent: AppSpacing.lg,
          ),
      ],
    );
  }
}

Future<void> showLogoutConfirmationSheet({
  required BuildContext context,
  required NotificationsProfileViewModel viewModel,
  VoidCallback? onSignedOut,
}) {
  return showXfxBottomSheet<void>(
    context: context,
    title: 'Sign out of XperienceFx?',
    subtitle:
        'You will need to sign in again to access your wallet, investments, and account settings.',
    child: ListenableBuilder(
      listenable: viewModel,
      builder: (sheetContext, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (viewModel.actionError != null) ...[
              XfxBanner(
                variant: XfxBannerVariant.error,
                message: viewModel.actionError!.message,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            XfxButton(
              label: 'Sign out',
              variant: XfxButtonVariant.destructive,
              isLoading: viewModel.isSubmitting,
              onPressed: () async {
                final ok = await viewModel.signOut();
                if (ok && sheetContext.mounted) {
                  Navigator.of(sheetContext).pop();
                  onSignedOut?.call();
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            XfxButton(
              label: 'Cancel',
              variant: XfxButtonVariant.secondary,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    ),
  );
}
