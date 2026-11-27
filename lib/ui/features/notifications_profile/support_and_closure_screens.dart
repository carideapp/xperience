import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'notifications_profile_view_model.dart';

class HelpAndSupportScreen extends StatefulWidget {
  const HelpAndSupportScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<HelpAndSupportScreen> createState() => _HelpAndSupportScreenState();
}

class _HelpAndSupportScreenState extends State<HelpAndSupportScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  static const _topics = [
    (
      title: 'Subscriptions and packages',
      subtitle: 'Validity, renewal and expiry',
      category: 'Subscription',
      answer:
          'A subscription grants access to your selected package for its configured validity period. Investment duration cannot exceed your remaining subscription validity.',
    ),
    (
      title: 'Deposits and payments',
      subtitle: 'Track a payment or get a receipt',
      category: 'Deposits',
      answer:
          'All deposits are verified server-side before crediting your NGN or USD wallet. Check your Wallet transaction history for payment references.',
    ),
    (
      title: 'Investments and performance',
      subtitle: 'Maturity, capital and reported results',
      category: 'Investments',
      answer:
          'Daily performance is recorded as reported P&L per package and is not guaranteed. Capital remains locked until investment maturity.',
    ),
    (
      title: 'Withdrawals',
      subtitle: 'Eligibility, Saturday window and statuses',
      category: 'Withdrawal',
      answer:
          'Profit withdrawals follow the configured Saturday withdrawal window. Capital withdrawals become eligible once an investment reaches maturity.',
    ),
    (
      title: 'Security and account',
      subtitle: 'Protect or recover your account',
      category: 'Security',
      answer:
          'Manage your password, authenticator MFA, passkeys, Transaction PIN, and active sessions in Security Centre.',
    ),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('How can I help?', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Find clear answers or contact the support team.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxTextField(
            label: 'Search help',
            hint: 'Search subscriptions, wallet or security',
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: AppSpacing.md),
          if (filtered.isEmpty)
            XfxStateView(
              kind: XfxStateKind.noResults,
              title: 'No matching help topics',
              message: 'Try another keyword or contact our support team.',
              actionLabel: 'Clear search',
              onAction: () {
                _searchCtrl.clear();
                setState(() => _query = '');
              },
            )
          else
            ...filtered.map(
              (t) => XfxNavRow(
                title: t.title,
                subtitle: t.subtitle,
                showDivider: t != filtered.last,
                onTap: () => showXfxBottomSheet<void>(
                  context: context,
                  title: t.title,
                  subtitle: t.subtitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.answer, style: typography.body),
                      const SizedBox(height: AppSpacing.lg),
                      XfxButton(
                        label: 'Contact support about this',
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ContactSupportScreen(
                                viewModel: widget.viewModel,
                                initialCategory: t.category,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Contact support',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ContactSupportScreen(
                  viewModel: widget.viewModel,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({
    super.key,
    required this.viewModel,
    this.initialCategory,
    this.initialReference,
  });

  final NotificationsProfileViewModel viewModel;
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ref = _referenceCtrl.text.trim();
    final subject = '[$_category] ${_subjectCtrl.text.trim()}';
    final message = ref.isEmpty
        ? _messageCtrl.text.trim()
        : 'Reference: $ref\n\n${_messageCtrl.text.trim()}';

    final ok = await widget.viewModel.submitSupportRequest(
      subject: subject,
      message: message,
    );
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => SupportConfirmationScreen(
            relatedReference: ref.isEmpty ? null : ref,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Contact support', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Share only the details needed to resolve your issue.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  style: typography.inputValue,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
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
                  validator: (v) =>
                      AppValidators.requiredField(v, label: 'Subject'),
                ),
                const SizedBox(height: AppSpacing.md),
                XfxTextField(
                  label: 'Message',
                  controller: _messageCtrl,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  validator: (v) =>
                      AppValidators.requiredField(v, label: 'Message'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Never include passwords, PINs, verification codes or recovery codes.',
                  style: typography.bodyMuted,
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
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Message received', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Your support request is in the queue.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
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
          if (relatedReference != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxKeyValueRow(
              label: 'Related reference',
              value: relatedReference!,
              showDivider: false,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'Do not send a duplicate request while you wait.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Back to support',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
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
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final activeInv = vm.activeInvestmentsCount;
        final pendingWd = vm.pendingWithdrawalsCount;

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text('Request account closure', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Review your account before requesting closure.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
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
              const SizedBox(height: AppSpacing.md),
              XfxKeyValueRow(
                label: 'Active investments',
                subtitle: 'Review maturity and eligibility',
                value: activeInv != null ? '$activeInv' : 'Check Investments',
              ),
              XfxKeyValueRow(
                label: 'Pending withdrawals',
                subtitle: 'Await final status',
                value: pendingWd != null ? '$pendingWd' : 'Check Withdrawals',
              ),
              const XfxKeyValueRow(
                label: 'Financial records',
                subtitle: 'Retained as required by law',
                value: 'Retained',
                showDivider: false,
              ),
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<String>(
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
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final hasOutstanding = (vm.activeInvestmentsCount ?? 0) > 0 ||
            (vm.pendingWithdrawalsCount ?? 0) > 0;

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Review closure request', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'This request does not immediately delete financial records.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (hasOutstanding) ...[
                  XfxCard(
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
                  const SizedBox(height: AppSpacing.md),
                ],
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
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Closure request received', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Your account remains available while the request is reviewed.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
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
          const SizedBox(height: AppSpacing.md),
          Text(
            'Support will contact you about remaining obligations and next steps.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Back to profile',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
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
