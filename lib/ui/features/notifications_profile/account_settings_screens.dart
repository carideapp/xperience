import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'notifications_profile_view_model.dart';
import 'support_and_closure_screens.dart';

String _languageLabel(String code) {
  return switch (code.toLowerCase()) {
    'en' => 'English',
    _ => code.toUpperCase(),
  };
}

class AccountSettingsScreen extends StatelessWidget {
  const AccountSettingsScreen({
    super.key,
    required this.viewModel,
    this.onSignedOut,
  });

  final NotificationsProfileViewModel viewModel;
  final VoidCallback? onSignedOut;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final profile = viewModel.profile;
        final langLabel = _languageLabel(profile?.preferredLanguage ?? 'en');
        final isClosurePending = profile?.accountStatus == 'closure_pending';

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text('Account settings', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Your preferences, legal information and support.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxNavRow(
                title: 'Notification preferences',
                subtitle: 'Choose how you hear from us',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        NotificationPreferencesScreen(viewModel: viewModel),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Language',
                subtitle: langLabel,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        LanguagePreferencesScreen(viewModel: viewModel),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Privacy settings',
                subtitle: 'Manage optional data preferences',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PrivacySettingsScreen(viewModel: viewModel),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Terms and conditions',
                subtitle: 'Read the current terms',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LegalDocumentScreen.terms(),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Privacy policy',
                subtitle: 'How your information is handled',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LegalDocumentScreen.privacy(),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Risk disclosure',
                subtitle: 'Understand investment risks',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LegalDocumentScreen.risk(),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Help and support',
                subtitle: 'Find answers or contact the team',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HelpAndSupportScreen(viewModel: viewModel),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Account closure',
                subtitle: isClosurePending
                    ? 'Closure request pending review'
                    : 'Request closure securely',
                showDivider: false,
                destructive: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => isClosurePending
                        ? const ClosurePendingScreen()
                        : ClosureRequestScreen(viewModel: viewModel),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Sign out',
                onPressed: () => showLogoutConfirmationSheet(
                  context: context,
                  viewModel: viewModel,
                  onSignedOut: onSignedOut,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        );
      },
    );
  }
}

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  late bool _pushEnabled;
  late bool _emailEnabled;
  late bool _performanceAlerts;
  late bool _marketingEnabled;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final prefs = widget.viewModel.profile?.notificationPreferences ??
        const NotificationPreferences();
    _pushEnabled = prefs.pushEnabled;
    _emailEnabled = prefs.emailEnabled;
    _performanceAlerts = prefs.performanceAlerts;
    _marketingEnabled = prefs.marketingEnabled;
  }

  Future<void> _save() async {
    final ok = await widget.viewModel.updateNotificationPreferences(
      NotificationPreferences(
        pushEnabled: _pushEnabled,
        emailEnabled: _emailEnabled,
        performanceAlerts: _performanceAlerts,
        marketingEnabled: _marketingEnabled,
      ),
    );
    if (ok && mounted) {
      setState(() => _saved = true);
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
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text('Notification preferences', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Security and essential financial notices remain enabled.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Essential account notices',
                      style: typography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Always on · Financial and security updates',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _PreferenceToggleRow(
                title: 'Push notifications',
                value: _pushEnabled,
                onChanged: (v) => setState(() {
                  _pushEnabled = v;
                  _saved = false;
                }),
              ),
              _PreferenceToggleRow(
                title: 'Email updates',
                value: _emailEnabled,
                onChanged: (v) => setState(() {
                  _emailEnabled = v;
                  _saved = false;
                }),
              ),
              _PreferenceToggleRow(
                title: 'Performance alerts',
                value: _performanceAlerts,
                onChanged: (v) => setState(() {
                  _performanceAlerts = v;
                  _saved = false;
                }),
              ),
              _PreferenceToggleRow(
                title: 'Product announcements',
                value: _marketingEnabled,
                showDivider: false,
                onChanged: (v) => setState(() {
                  _marketingEnabled = v;
                  _saved = false;
                }),
              ),
              if (_saved) ...[
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  variant: XfxBannerVariant.success,
                  message: 'Notification preferences saved.',
                ),
              ],
              if (vm.actionError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  variant: XfxBannerVariant.error,
                  message: vm.actionError!.message,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Save preferences',
                isLoading: vm.isSubmitting,
                onPressed: _save,
              ),
            ],
          ),
        );
      },
    );
  }
}

class LanguagePreferencesScreen extends StatefulWidget {
  const LanguagePreferencesScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<LanguagePreferencesScreen> createState() =>
      _LanguagePreferencesScreenState();
}

class _LanguagePreferencesScreenState extends State<LanguagePreferencesScreen> {
  late String _selectedCode;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.viewModel.profile?.preferredLanguage ?? 'en';
  }

  Future<void> _save() async {
    final ok = await widget.viewModel.updatePreferredLanguage(_selectedCode);
    if (ok && mounted) {
      setState(() => _saved = true);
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
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text('Language', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose from supported interface languages.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                bordered: true,
                onTap: () => setState(() {
                  _selectedCode = 'en';
                  _saved = false;
                }),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('English', style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Selected · Currently supported',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Additional languages appear here only when supported by the platform.',
                style: typography.bodyMuted,
              ),
              if (_saved) ...[
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  variant: XfxBannerVariant.success,
                  message: 'Language preference saved.',
                ),
              ],
              if (vm.actionError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  variant: XfxBannerVariant.error,
                  message: vm.actionError!.message,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Save language',
                isLoading: vm.isSubmitting,
                onPressed: _save,
              ),
            ],
          ),
        );
      },
    );
  }
}

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  late bool _marketingEnabled;
  bool _usageAnalytics = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _marketingEnabled =
        widget.viewModel.profile?.notificationPreferences.marketingEnabled ??
            false;
  }

  Future<void> _save() async {
    final current = widget.viewModel.profile?.notificationPreferences ??
        const NotificationPreferences();
    final ok = await widget.viewModel.updateNotificationPreferences(
      NotificationPreferences(
        pushEnabled: current.pushEnabled,
        emailEnabled: current.emailEnabled,
        performanceAlerts: current.performanceAlerts,
        marketingEnabled: _marketingEnabled,
      ),
    );
    if (ok && mounted) {
      setState(() => _saved = true);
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
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text('Privacy settings', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Control optional data use.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Required account data', style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Used to operate your account and meet legal obligations.',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _PreferenceToggleRow(
                title: 'Optional usage analytics',
                value: _usageAnalytics,
                onChanged: (v) => setState(() {
                  _usageAnalytics = v;
                  _saved = false;
                }),
              ),
              _PreferenceToggleRow(
                title: 'Marketing preferences',
                value: _marketingEnabled,
                onChanged: (v) => setState(() {
                  _marketingEnabled = v;
                  _saved = false;
                }),
              ),
              XfxNavRow(
                title: 'Privacy policy',
                subtitle: 'Review data handling and your rights',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LegalDocumentScreen.privacy(),
                  ),
                ),
              ),
              XfxNavRow(
                title: 'Request account data',
                subtitle: 'Contact support securely',
                showDivider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ContactSupportScreen(
                      viewModel: vm,
                      initialCategory: 'Privacy & data',
                    ),
                  ),
                ),
              ),
              if (_saved) ...[
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  variant: XfxBannerVariant.success,
                  message: 'Privacy preferences saved.',
                ),
              ],
              if (vm.actionError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  variant: XfxBannerVariant.error,
                  message: vm.actionError!.message,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Save privacy preferences',
                isLoading: vm.isSubmitting,
                onPressed: _save,
              ),
            ],
          ),
        );
      },
    );
  }
}

enum LegalDocumentKind { terms, privacy, risk }

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen._({
    required this.kind,
  });

  const LegalDocumentScreen.terms({Key? key})
      : this._(kind: LegalDocumentKind.terms);

  const LegalDocumentScreen.privacy({Key? key})
      : this._(kind: LegalDocumentKind.privacy);

  const LegalDocumentScreen.risk({Key? key})
      : this._(kind: LegalDocumentKind.risk);

  final LegalDocumentKind kind;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    final (
      String title,
      String subtitle,
      String cardTitle,
      String cardBody,
      List<({String title, String subtitle, String detail})> sections,
      String ctaLabel,
    ) = switch (kind) {
      LegalDocumentKind.terms => (
          'Terms and conditions',
          'Legal document view · Pending approved copy',
          'Terms review',
          'The final approved terms must be supplied by the platform’s legal team.',
          const [
            (
              title: 'Account and subscriptions',
              subtitle: 'Eligibility, access and subscription terms',
              detail:
                  'Subscriptions grant access to the selected package for its configured validity period. Eligibility and terms are governed by the approved platform agreement.',
            ),
            (
              title: 'Investment services',
              subtitle: 'Service scope and investor responsibilities',
              detail:
                  'Investments are separate financial operations with configured duration, maturity, and settlement rules.',
            ),
            (
              title: 'Payments and withdrawals',
              subtitle: 'Processing, eligibility and financial records',
              detail:
                  'All deposits and withdrawals are verified server-side and recorded in your financial ledger.',
            ),
          ],
          'Back to settings',
        ),
      LegalDocumentKind.privacy => (
          'Privacy policy',
          'Legal document view · Pending approved copy',
          'Your information',
          'Final policy copy requires legal and compliance approval.',
          const [
            (
              title: 'Data collected',
              subtitle: 'Identity, account, transaction and security data',
              detail:
                  'We process identity verification, contact, transaction, and security telemetry required to operate your account.',
            ),
            (
              title: 'Purpose and retention',
              subtitle: 'Service operation, compliance and account protection',
              detail:
                  'Financial and identity records are retained as required by applicable regulatory and audit obligations.',
            ),
            (
              title: 'Your rights',
              subtitle: 'Access, correction and applicable deletion requests',
              detail:
                  'You can review your personal details in Profile or contact support for formal data requests.',
            ),
          ],
          'Back to settings',
        ),
      LegalDocumentKind.risk => (
          'Understand the risks',
          'Read before subscribing or creating an investment.',
          'Capital is at risk',
          'You may lose part or all of your invested capital. Returns are not guaranteed.',
          const [
            (
              title: 'Indicative performance',
              subtitle: 'Ranges are not promises of future results.',
              detail:
                  'Any indicative return range displayed for a package is informational only and does not guarantee future performance.',
            ),
            (
              title: 'Managed trading',
              subtitle: 'AI-powered strategies remain exposed to market risk.',
              detail:
                  'Foreign exchange and managed trading strategies are subject to market volatility and potential losses.',
            ),
            (
              title: 'Reported performance',
              subtitle: 'Reported P&L · Not guaranteed and not live MT5 data.',
              detail:
                  'Daily performance figures reflect approved reported records rather than real-time brokerage feeds, and returns are not guaranteed.',
            ),
            (
              title: 'Withdrawal eligibility',
              subtitle: 'Profit windows and investment maturity rules apply.',
              detail:
                  'Profit withdrawals follow configured withdrawal windows, and capital withdrawals require investment maturity.',
            ),
          ],
          'I understand',
        ),
    };

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text(title, style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle, style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cardTitle, style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(cardBody, style: typography.bodyMuted),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...sections.map(
            (s) => XfxNavRow(
              title: s.title,
              subtitle: s.subtitle,
              showDivider: s != sections.last,
              onTap: () => showXfxBottomSheet<void>(
                context: context,
                title: s.title,
                subtitle: s.subtitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.detail, style: typography.body),
                    const SizedBox(height: AppSpacing.lg),
                    XfxButton(
                      label: 'Close',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: ctaLabel,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _PreferenceToggleRow extends StatelessWidget {
  const _PreferenceToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.showDivider = true,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(value ? 'On' : 'Off', style: typography.bodyMuted),
                  ],
                ),
              ),
              Switch.adaptive(
                value: value,
                activeThumbColor: colors.primary,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
        if (showDivider) Divider(color: colors.border, height: 1),
      ],
    );
  }
}
