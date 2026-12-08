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
    final colors = context.colors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final profile = viewModel.profile;
        final langLabel = _languageLabel(profile?.preferredLanguage ?? 'en');
        final isClosurePending = profile?.accountStatus == 'closure_pending';

        final preferenceItems = <_SettingsMenuItemData>[
          _SettingsMenuItemData(
            icon: Icons.notifications_outlined,
            title: 'Notification preferences',
            subtitle: 'Choose how you hear from us',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    NotificationPreferencesScreen(viewModel: viewModel),
              ),
            ),
          ),
          _SettingsMenuItemData(
            icon: Icons.language_rounded,
            title: 'Language',
            subtitle: langLabel,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    LanguagePreferencesScreen(viewModel: viewModel),
              ),
            ),
          ),
          _SettingsMenuItemData(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy settings',
            subtitle: 'Manage optional data preferences',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PrivacySettingsScreen(viewModel: viewModel),
              ),
            ),
          ),
        ];

        final legalItems = <_SettingsMenuItemData>[
          _SettingsMenuItemData(
            icon: Icons.description_outlined,
            title: 'Terms and conditions',
            subtitle: 'Read the current terms',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LegalDocumentScreen.terms(),
              ),
            ),
          ),
          _SettingsMenuItemData(
            icon: Icons.policy_outlined,
            title: 'Privacy policy',
            subtitle: 'How your information is handled',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LegalDocumentScreen.privacy(),
              ),
            ),
          ),
          _SettingsMenuItemData(
            icon: Icons.warning_amber_rounded,
            title: 'Risk disclosure',
            subtitle: 'Understand investment risks',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LegalDocumentScreen.risk(),
              ),
            ),
          ),
        ];

        final supportAccountItems = <_SettingsMenuItemData>[
          _SettingsMenuItemData(
            icon: Icons.help_outline_rounded,
            title: 'Help and support',
            subtitle: 'Find answers or contact the team',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HelpAndSupportScreen(viewModel: viewModel),
              ),
            ),
          ),
          _SettingsMenuItemData(
            icon: Icons.no_accounts_outlined,
            title: 'Account closure',
            subtitle: isClosurePending
                ? 'Closure request pending review'
                : 'Request closure securely',
            destructive: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => isClosurePending
                    ? const ClosurePendingScreen()
                    : ClosureRequestScreen(viewModel: viewModel),
              ),
            ),
          ),
        ];

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _SettingsHeroCard(
                title: 'Account settings',
                subtitle: 'Your preferences, legal information and support.',
                pillIcon: Icons.tune_rounded,
                pillLabel: 'Language · $langLabel',
              ),
              const SizedBox(height: AppSpacing.lg),
              _SettingsSectionGroup(
                title: 'Preferences',
                items: preferenceItems,
              ),
              const SizedBox(height: AppSpacing.lg),
              _SettingsSectionGroup(
                title: 'Legal & disclosures',
                items: legalItems,
              ),
              const SizedBox(height: AppSpacing.lg),
              _SettingsSectionGroup(
                title: 'Support & account',
                items: supportAccountItems,
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Sign out',
                variant: XfxButtonVariant.outline,
                icon: Icons.logout_rounded,
                onPressed: () => showLogoutConfirmationSheet(
                  context: context,
                  viewModel: viewModel,
                  onSignedOut: onSignedOut,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key, required this.viewModel});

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
    final prefs =
        widget.viewModel.profile?.notificationPreferences ??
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
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const _SettingsHeroCard(
                title: 'Notification preferences',
                subtitle:
                    'Security and essential financial notices remain enabled.',
                pillIcon: Icons.notifications_active_outlined,
                pillLabel: 'Alert channels',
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
                        color: colors.successSurface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.shield_outlined,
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
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PreferenceToggleRow(
                      icon: Icons.notifications_outlined,
                      title: 'Push notifications',
                      value: _pushEnabled,
                      onChanged: (v) => setState(() {
                        _pushEnabled = v;
                        _saved = false;
                      }),
                    ),
                    _PreferenceToggleRow(
                      icon: Icons.email_outlined,
                      title: 'Email updates',
                      value: _emailEnabled,
                      onChanged: (v) => setState(() {
                        _emailEnabled = v;
                        _saved = false;
                      }),
                    ),
                    _PreferenceToggleRow(
                      icon: Icons.insights_rounded,
                      title: 'Performance alerts',
                      value: _performanceAlerts,
                      onChanged: (v) => setState(() {
                        _performanceAlerts = v;
                        _saved = false;
                      }),
                    ),
                    _PreferenceToggleRow(
                      icon: Icons.campaign_outlined,
                      title: 'Product announcements',
                      value: _marketingEnabled,
                      showDivider: false,
                      onChanged: (v) => setState(() {
                        _marketingEnabled = v;
                        _saved = false;
                      }),
                    ),
                  ],
                ),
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
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

class LanguagePreferencesScreen extends StatefulWidget {
  const LanguagePreferencesScreen({super.key, required this.viewModel});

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
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const _SettingsHeroCard(
                title: 'Language',
                subtitle: 'Choose from supported interface languages.',
                pillIcon: Icons.language_rounded,
                pillLabel: 'Interface language',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                onTap: () => setState(() {
                  _selectedCode = 'en';
                  _saved = false;
                }),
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
                        Icons.language_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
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
                    Icon(
                      Icons.check_circle_rounded,
                      size: AppSpacing.iconMd,
                      color: colors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  'Additional languages appear here only when supported by the platform.',
                  style: typography.bodyMuted,
                ),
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
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key, required this.viewModel});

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
    final current =
        widget.viewModel.profile?.notificationPreferences ??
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
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const _SettingsHeroCard(
                title: 'Privacy settings',
                subtitle: 'Control optional data use.',
                pillIcon: Icons.privacy_tip_outlined,
                pillLabel: 'Data & privacy controls',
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
                        Icons.lock_outline_rounded,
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
                            'Required account data',
                            style: typography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Used to operate your account and meet legal obligations.',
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
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PreferenceToggleRow(
                      icon: Icons.analytics_outlined,
                      title: 'Optional usage analytics',
                      value: _usageAnalytics,
                      onChanged: (v) => setState(() {
                        _usageAnalytics = v;
                        _saved = false;
                      }),
                    ),
                    _PreferenceToggleRow(
                      icon: Icons.campaign_outlined,
                      title: 'Marketing preferences',
                      value: _marketingEnabled,
                      showDivider: false,
                      onChanged: (v) => setState(() {
                        _marketingEnabled = v;
                        _saved = false;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _SettingsSectionGroup(
                title: 'Data & documentation',
                items: [
                  _SettingsMenuItemData(
                    icon: Icons.policy_outlined,
                    title: 'Privacy policy',
                    subtitle: 'Review data handling and your rights',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LegalDocumentScreen.privacy(),
                      ),
                    ),
                  ),
                  _SettingsMenuItemData(
                    icon: Icons.download_outlined,
                    title: 'Request account data',
                    subtitle: 'Contact support securely',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ContactSupportScreen(
                          viewModel: vm,
                          initialCategory: 'Privacy & data',
                        ),
                      ),
                    ),
                  ),
                ],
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
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

enum LegalDocumentKind { terms, privacy, risk }

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen._({required this.kind});

  const LegalDocumentScreen.terms({Key? key})
    : this._(kind: LegalDocumentKind.terms);

  const LegalDocumentScreen.privacy({Key? key})
    : this._(kind: LegalDocumentKind.privacy);

  const LegalDocumentScreen.risk({Key? key})
    : this._(kind: LegalDocumentKind.risk);

  final LegalDocumentKind kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final (
      String title,
      String subtitle,
      String pillLabel,
      IconData pillIcon,
      String cardTitle,
      String cardBody,
      List<({String title, String subtitle, String detail})> sections,
      String ctaLabel,
    ) = switch (kind) {
      LegalDocumentKind.terms => (
        'Terms and conditions',
        'Legal document view · Pending approved copy',
        'Platform terms',
        Icons.description_outlined,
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
        'Data protection',
        Icons.policy_outlined,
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
        'Important disclosure',
        Icons.warning_amber_rounded,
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

    final isRisk = kind == LegalDocumentKind.risk;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _SettingsHeroCard(
            title: title,
            subtitle: subtitle,
            pillIcon: pillIcon,
            pillLabel: pillLabel,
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
                    color: isRisk
                        ? colors.warningSurface
                        : colors.accentTintSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    pillIcon,
                    size: AppSpacing.iconSm,
                    color: isRisk ? colors.warning : colors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cardTitle, style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(cardBody, style: typography.bodyMuted),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxCard(
            elevated: true,
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < sections.length; i++)
                    _SettingsMenuRow(
                      item: _SettingsMenuItemData(
                        icon: Icons.article_outlined,
                        title: sections[i].title,
                        subtitle: sections[i].subtitle,
                        onTap: () => showXfxBottomSheet<void>(
                          context: context,
                          title: sections[i].title,
                          subtitle: sections[i].subtitle,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(sections[i].detail, style: typography.body),
                              const SizedBox(height: AppSpacing.lg),
                              XfxButton(
                                label: 'Close',
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      showDivider: i < sections.length - 1,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: ctaLabel,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

class _SettingsHeroCard extends StatelessWidget {
  const _SettingsHeroCard({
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

class _SettingsMenuItemData {
  const _SettingsMenuItemData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;
}

class _SettingsSectionGroup extends StatelessWidget {
  const _SettingsSectionGroup({
    required this.title,
    required this.items,
  });

  final String title;
  final List<_SettingsMenuItemData> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Text(
            title,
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
                for (var i = 0; i < items.length; i++)
                  _SettingsMenuRow(
                    item: items[i],
                    showDivider: i < items.length - 1,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsMenuRow extends StatelessWidget {
  const _SettingsMenuRow({
    required this.item,
    required this.showDivider,
  });

  final _SettingsMenuItemData item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final badgeBg = item.destructive
        ? colors.errorSurface
        : colors.accentTintSurface;
    final badgeFg = item.destructive ? colors.error : colors.primary;
    final titleStyle = item.destructive
        ? typography.cardTitle.copyWith(color: colors.error)
        : typography.cardTitle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: colors.transparent,
          child: InkWell(
            onTap: item.onTap,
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
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      item.icon,
                      size: AppSpacing.iconSm,
                      color: badgeFg,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.title,
                          style: titleStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          item.subtitle,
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

class _PreferenceToggleRow extends StatelessWidget {
  const _PreferenceToggleRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.showDivider = true,
  });

  final IconData icon;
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
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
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
                  children: [
                    Text(title, style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(value ? 'On' : 'Off', style: typography.caption),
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
        if (showDivider)
          Divider(
            color: colors.border,
            height: AppSpacing.borderHairline,
            indent: AppSpacing.iconBadgeSize + AppSpacing.md,
          ),
      ],
    );
  }
}
