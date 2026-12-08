import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'security_account_viewmodel.dart';
import 'security_centre_screen.dart';

/// Active sessions list screen.
class ActiveSessionsScreen extends StatelessWidget {
  const ActiveSessionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(context, vm, typography, colors),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SecurityAccountViewModel vm,
    AppTypographyExtension typography,
    AppSemanticColors colors,
  ) {
    if (vm.isLoadingSessions && vm.sessions.isEmpty) {
      return const Padding(
        padding: AppSpacing.screenPadding,
        child: Center(
          child: XfxCard(
            elevated: true,
            padding: EdgeInsets.all(AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading active sessions...',
            ),
          ),
        ),
      );
    }

    if (vm.sessionsError != null && vm.sessions.isEmpty) {
      return SecurityErrorScreen(
        error: vm.sessionsError!,
        onRetry: vm.retryAll,
      );
    }

    if (vm.sessions.isEmpty) {
      return const Padding(
        padding: AppSpacing.screenPadding,
        child: Center(
          child: XfxCard(
            elevated: true,
            padding: EdgeInsets.all(AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.empty,
              title: 'No active sessions found',
              message: 'Active sign-in sessions will appear here.',
            ),
          ),
        ),
      );
    }

    final current = vm.currentSession;
    final others = vm.otherSessions;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () async => vm.retryAll(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          SecurityHeroCard(
            icon: Icons.devices_outlined,
            title: 'Active sessions',
            subtitle: 'Review where you are signed in.',
            statusLabel:
                '${vm.sessions.length} ${vm.sessions.length == 1 ? 'session' : 'sessions'}',
            statusTone: XfxBadgeTone.success,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (current != null) ...[
            SecurityInfoCard(
              icon: Icons.smartphone_rounded,
              tone: SecurityBadgeTone.success,
              title: '${current.deviceName} · ${current.platform}',
              body: [
                'This session',
                if (current.location != null) current.location!,
                'Last active ${AppFormatters.formatDateTime(current.lastActiveAt)}',
              ].join(' · '),
              trailing: const XfxStatusBadge(
                label: 'Current',
                tone: XfxBadgeTone.success,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (others.isEmpty)
            const XfxBanner(
              message: 'No other devices are currently signed in.',
              variant: XfxBannerVariant.neutral,
            )
          else
            SecuritySectionGroup(
              title: 'Other active sessions',
              items: [
                for (final session in others)
                  SecurityMenuItem(
                    icon: Icons.devices_other_rounded,
                    title: '${session.deviceName} · ${session.platform}',
                    subtitle: [
                      if (session.location != null) session.location!,
                      'Last active ${AppFormatters.formatDateTime(session.lastActiveAt)}',
                    ].join(' · '),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: SessionDetailsScreen(session: session),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Location is approximate. Sign out any session you don\'t recognise.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Sign out other sessions',
            icon: Icons.logout_rounded,
            onPressed: others.isNotEmpty
                ? () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const SignOutVerificationScreen(),
                        ),
                      ),
                    )
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

/// Individual session details screen.
class SessionDetailsScreen extends StatelessWidget {
  const SessionDetailsScreen({
    super.key,
    required this.session,
  });

  final ActiveSession session;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.devices_other_rounded,
              title: session.deviceName,
              subtitle: 'Review the access details for this session.',
              statusLabel:
                  session.isCurrent ? 'Current session' : session.platform,
              statusTone: session.isCurrent
                  ? XfxBadgeTone.success
                  : XfxBadgeTone.neutral,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Session details',
              items: [
                SecurityMenuItem(
                  icon: Icons.smartphone_rounded,
                  title: 'Device',
                  subtitle: '${session.deviceName} · ${session.platform}',
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.location_on_outlined,
                  title: 'Approximate location',
                  subtitle: session.location ?? 'Unavailable',
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.schedule_rounded,
                  title: 'Last active',
                  subtitle: AppFormatters.formatDateTime(session.lastActiveAt),
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.public_rounded,
                  title: 'IP address',
                  subtitle: session.ipAddressMasked ?? 'Unavailable',
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'If this wasn\'t you, sign out this session and update your password.',
              style: typography.bodyMuted,
            ),
            if (vm.actionError != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                message: vm.actionError!.message,
                variant: XfxBannerVariant.error,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            if (!session.isCurrent)
              XfxButton(
                label: 'Sign out session',
                icon: Icons.logout_rounded,
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  final ok = await vm.revokeSession(session.id);
                  if (ok && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Step-up verification before signing out all other sessions.
class SignOutVerificationScreen extends StatefulWidget {
  const SignOutVerificationScreen({super.key});

  @override
  State<SignOutVerificationScreen> createState() =>
      _SignOutVerificationScreenState();
}

class _SignOutVerificationScreenState extends State<SignOutVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;
    final otherCount = vm.otherSessions.length;
    final requiresMfa = vm.overview?.mfaEnabled == true;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SecurityHeroCard(
                icon: Icons.logout_rounded,
                title: 'Verify session sign-out',
                subtitle: 'Your current session will remain active.',
                statusLabel: 'Verification',
                statusTone: XfxBadgeTone.warning,
              ),
              const SizedBox(height: AppSpacing.lg),
              SecurityInfoCard(
                icon: Icons.devices_other_rounded,
                tone: SecurityBadgeTone.warning,
                title: 'Sign out other devices',
                body: otherCount > 0
                    ? '$otherCount other ${otherCount == 1 ? 'session' : 'sessions'} will end immediately.'
                    : 'All other active sessions will end immediately.',
              ),
              if (requiresMfa) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: XfxPinInput(
                    controller: _codeCtrl,
                    length: 6,
                    label: 'Authenticator code',
                    validator: (v) => AppValidators.otp(v, length: 6),
                  ),
                ),
              ],
              if (vm.actionError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  message: vm.actionError!.message,
                  variant: XfxBannerVariant.error,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Verify and sign out',
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  if (requiresMfa &&
                      !(_formKey.currentState?.validate() ?? false)) {
                    return;
                  }
                  final ok = await vm.signOutOtherDevices();
                  if (ok && context.mounted) {
                    await Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const SessionsEndedScreen(),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'Cancel',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Other sessions signed out confirmation screen.
class SessionsEndedScreen extends StatelessWidget {
  const SessionsEndedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true, showBack: false),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.check_circle_outline_rounded,
              title: 'Other sessions signed out',
              subtitle: 'Only your current session remains active.',
              statusLabel: 'Access updated',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecurityInfoCard(
              icon: Icons.shield_outlined,
              tone: SecurityBadgeTone.success,
              title: 'Access updated',
              body:
                  'Other devices must sign in again to access your account.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Security Centre',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Trusted devices list screen with search, empty state, and no-results state.
class TrustedDevicesScreen extends StatefulWidget {
  const TrustedDevicesScreen({
    super.key,
    this.onContactSupport,
  });

  final VoidCallback? onContactSupport;

  @override
  State<TrustedDevicesScreen> createState() => _TrustedDevicesScreenState();
}

class _TrustedDevicesScreenState extends State<TrustedDevicesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    final trustedCount = vm.overview?.trustedDevicesCount ?? 0;
    final sessions = vm.sessions;

    final filtered = _query.trim().isEmpty
        ? sessions
        : sessions.where((s) {
            final q = _query.toLowerCase();
            return s.deviceName.toLowerCase().contains(q) ||
                s.platform.toLowerCase().contains(q) ||
                (s.location?.toLowerCase().contains(q) ?? false);
          }).toList();

    final currentDevices = filtered.where((s) => s.isCurrent).toList();
    final otherDevices = filtered.where((s) => !s.isCurrent).toList();

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.phonelink_lock_outlined,
              title: 'Trusted devices',
              subtitle: 'Manage devices recognised by your account.',
              statusLabel: trustedCount <= 1
                  ? '1 device'
                  : '$trustedCount devices',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (trustedCount <= 1 && vm.otherSessions.isEmpty)
              NoAdditionalTrustedDevicesView(
                onBack: () => Navigator.of(context).pop(),
                onContactSupport: widget.onContactSupport,
              )
            else ...[
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: XfxTextField(
                  label: 'Search devices',
                  hint: 'Filter by device name or location',
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (filtered.isEmpty && _query.trim().isNotEmpty)
                DeviceNoSearchResultsView(
                  onClearSearch: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                  onContactSupport: widget.onContactSupport,
                )
              else if (filtered.isEmpty)
                NoAdditionalTrustedDevicesView(
                  onBack: () => Navigator.of(context).pop(),
                  onContactSupport: widget.onContactSupport,
                )
              else ...[
                for (final device in currentDevices) ...[
                  SecurityInfoCard(
                    icon: Icons.smartphone_rounded,
                    tone: SecurityBadgeTone.success,
                    title: device.deviceName,
                    body:
                        'This device · Last seen ${AppFormatters.formatDate(device.lastActiveAt)}',
                    trailing: const XfxStatusBadge(
                      label: 'This device',
                      tone: XfxBadgeTone.success,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (otherDevices.isNotEmpty)
                  SecuritySectionGroup(
                    title: 'Other recognised devices',
                    items: [
                      for (final device in otherDevices)
                        SecurityMenuItem(
                          icon: Icons.devices_other_rounded,
                          title: device.deviceName,
                          subtitle:
                              '${device.platform} · Last seen ${AppFormatters.formatDate(device.lastActiveAt)}',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChangeNotifierProvider.value(
                                value: vm,
                                child: DeviceDetailsScreen(device: device),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Removing trust requires verification at the next sign-in.',
                  style: typography.bodyMuted,
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Empty state when only the current device is trusted.
class NoAdditionalTrustedDevicesView extends StatelessWidget {
  const NoAdditionalTrustedDevicesView({
    super.key,
    required this.onBack,
    this.onContactSupport,
  });

  final VoidCallback onBack;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SecurityInfoCard(
          icon: Icons.smartphone_rounded,
          tone: SecurityBadgeTone.success,
          title: 'Only this device is trusted',
          body:
              'Devices you choose to trust after successful verification will appear here.',
        ),
        const SizedBox(height: AppSpacing.md),
        const SecurityInfoCard(
          icon: Icons.info_outline_rounded,
          tone: SecurityBadgeTone.neutral,
          title: 'Account safety',
          body: 'No financial action is performed on this screen.',
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(label: 'Back to security', onPressed: onBack),
        if (onContactSupport != null) ...[
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Help and support',
            variant: XfxButtonVariant.secondary,
            onPressed: onContactSupport,
          ),
        ],
      ],
    );
  }
}

/// Empty search results view for Trusted Devices.
class DeviceNoSearchResultsView extends StatelessWidget {
  const DeviceNoSearchResultsView({
    super.key,
    required this.onClearSearch,
    this.onContactSupport,
  });

  final VoidCallback onClearSearch;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SecurityInfoCard(
          icon: Icons.search_off_rounded,
          tone: SecurityBadgeTone.neutral,
          title: 'No matching devices',
          body: 'Clear your search to see your trusted devices.',
        ),
        const SizedBox(height: AppSpacing.md),
        const SecurityInfoCard(
          icon: Icons.info_outline_rounded,
          tone: SecurityBadgeTone.neutral,
          title: 'Account safety',
          body: 'No financial action is performed on this screen.',
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(label: 'Clear search', onPressed: onClearSearch),
        if (onContactSupport != null) ...[
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Help and support',
            variant: XfxButtonVariant.secondary,
            onPressed: onContactSupport,
          ),
        ],
      ],
    );
  }
}

/// Recognised device details screen.
class DeviceDetailsScreen extends StatelessWidget {
  const DeviceDetailsScreen({
    super.key,
    required this.device,
  });

  final ActiveSession device;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.devices_other_rounded,
              title: device.deviceName,
              subtitle: 'Recognised device details.',
              statusLabel: device.platform,
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Device details',
              items: [
                SecurityMenuItem(
                  icon: Icons.smartphone_rounded,
                  title: 'Device type',
                  subtitle: '${device.deviceName} · ${device.platform}',
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.schedule_rounded,
                  title: 'Last seen',
                  subtitle: AppFormatters.formatDateTime(device.lastActiveAt),
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.location_on_outlined,
                  title: 'Approximate location',
                  subtitle: device.location ?? 'Unavailable',
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Removing trust does not replace signing out active sessions.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Remove trusted device',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: RemoveDeviceScreen(device: device),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Remove device trust confirmation screen.
class RemoveDeviceScreen extends StatefulWidget {
  const RemoveDeviceScreen({
    super.key,
    required this.device,
  });

  final ActiveSession device;

  @override
  State<RemoveDeviceScreen> createState() => _RemoveDeviceScreenState();
}

class _RemoveDeviceScreenState extends State<RemoveDeviceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;
    final requiresMfa = vm.overview?.mfaEnabled == true;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SecurityHeroCard(
                icon: Icons.phonelink_erase_outlined,
                title: 'Remove device trust?',
                subtitle: 'Verify this change before continuing.',
                statusLabel: 'Verification',
                statusTone: XfxBadgeTone.warning,
              ),
              const SizedBox(height: AppSpacing.lg),
              SecurityInfoCard(
                icon: Icons.devices_other_rounded,
                tone: SecurityBadgeTone.warning,
                title: widget.device.deviceName,
                body:
                    'This device must verify its identity at the next sign-in.',
              ),
              if (requiresMfa) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: XfxPinInput(
                    controller: _codeCtrl,
                    length: 6,
                    label: 'Authenticator code',
                    validator: (v) => AppValidators.otp(v, length: 6),
                  ),
                ),
              ],
              if (vm.actionError != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxBanner(
                  message: vm.actionError!.message,
                  variant: XfxBannerVariant.error,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Verify and remove',
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  if (requiresMfa &&
                      !(_formKey.currentState?.validate() ?? false)) {
                    return;
                  }
                  final ok = await vm.revokeSession(widget.device.id);
                  if (ok && context.mounted) {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop();
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'Cancel',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
