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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(context, vm, typography),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SecurityAccountViewModel vm,
    AppTypographyExtension typography,
  ) {
    if (vm.isLoadingSessions && vm.sessions.isEmpty) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        message: 'Loading active sessions...',
      );
    }

    if (vm.sessionsError != null && vm.sessions.isEmpty) {
      return SecurityErrorScreen(
        error: vm.sessionsError!,
        onRetry: vm.retryAll,
      );
    }

    if (vm.sessions.isEmpty) {
      return const XfxStateView(
        kind: XfxStateKind.empty,
        title: 'No active sessions found',
        message: 'Active sign-in sessions will appear here.',
      );
    }

    final current = vm.currentSession;
    final others = vm.otherSessions;

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Active sessions', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Review where you are signed in.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (current != null) ...[
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${current.deviceName} · ${current.platform}',
                    style: typography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    [
                      'This session',
                      if (current.location != null) current.location!,
                    ].join(' · '),
                    style: typography.bodyMuted,
                  ),
                  Text(
                    'Last active ${AppFormatters.formatDateTime(current.lastActiveAt)}',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (others.isEmpty)
            const XfxBanner(
              message: 'No other devices are currently signed in.',
              variant: XfxBannerVariant.neutral,
            )
          else ...[
            for (var i = 0; i < others.length; i++)
              XfxNavRow(
                title: '${others[i].deviceName} · ${others[i].platform}',
                subtitle: [
                  if (others[i].location != null) others[i].location!,
                  'Last active ${AppFormatters.formatDateTime(others[i].lastActiveAt)}',
                ].join(' · '),
                showDivider: i < others.length - 1,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: vm,
                      child: SessionDetailsScreen(session: others[i]),
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Location is approximate. Sign out any session you don\'t recognise.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Sign out other sessions',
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.deviceName, style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Review the access details for this session.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'Device',
              subtitle: '${session.deviceName} · ${session.platform}',
            ),
            XfxNavRow(
              title: 'Approximate location',
              subtitle: session.location ?? 'Unavailable',
            ),
            XfxNavRow(
              title: 'Last active',
              subtitle: AppFormatters.formatDateTime(session.lastActiveAt),
            ),
            XfxNavRow(
              title: 'IP address',
              subtitle: session.ipAddressMasked ?? 'Unavailable',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.lg),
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
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  final ok = await vm.revokeSession(session.id);
                  if (ok && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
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
    final typography = context.typography;
    final otherCount = vm.otherSessions.length;
    final requiresMfa = vm.overview?.mfaEnabled == true;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Verify session sign-out', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Your current session will remain active.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sign out other devices',
                      style: typography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      otherCount > 0
                          ? '$otherCount other ${otherCount == 1 ? 'session' : 'sessions'} will end immediately.'
                          : 'All other active sessions will end immediately.',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              if (requiresMfa) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxPinInput(
                  controller: _codeCtrl,
                  length: 6,
                  label: 'Authenticator code',
                  validator: (v) => AppValidators.otp(v, length: 6),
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
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true, showBack: false),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Other sessions signed out', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Only your current session remains active.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.success,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text('Access updated', style: typography.cardTitle),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Other devices must sign in again to access your account.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Security Centre',
              onPressed: () => Navigator.of(context).pop(),
            ),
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Trusted devices', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Manage devices recognised by your account.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (trustedCount <= 1 && vm.otherSessions.isEmpty)
              NoAdditionalTrustedDevicesView(
                onBack: () => Navigator.of(context).pop(),
                onContactSupport: widget.onContactSupport,
              )
            else ...[
              XfxTextField(
                label: 'Search devices',
                hint: 'Filter by device name or location',
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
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
                for (var i = 0; i < filtered.length; i++)
                  if (filtered[i].isCurrent) ...[
                    XfxCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            filtered[i].deviceName,
                            style: typography.cardTitle,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'This device · Last seen ${AppFormatters.formatDate(filtered[i].lastActiveAt)}',
                            style: typography.bodyMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ] else
                    XfxNavRow(
                      title: filtered[i].deviceName,
                      subtitle:
                          '${filtered[i].platform} · Last seen ${AppFormatters.formatDate(filtered[i].lastActiveAt)}',
                      showDivider: i < filtered.length - 1,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: vm,
                            child: DeviceDetailsScreen(device: filtered[i]),
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Removing trust requires verification at the next sign-in.',
                  style: typography.bodyMuted,
                ),
              ],
            ],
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
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Only this device is trusted', style: typography.sectionTitle),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Devices you choose to trust after successful verification will appear here.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxCard(
          child: Text(
            'No financial action is performed on this screen.',
            style: typography.bodyMuted,
          ),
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
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('No matching devices', style: typography.sectionTitle),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Clear your search to see your trusted devices.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxCard(
          child: Text(
            'No financial action is performed on this screen.',
            style: typography.bodyMuted,
          ),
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(device.deviceName, style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Recognised device details.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'Device type',
              subtitle: '${device.deviceName} · ${device.platform}',
            ),
            XfxNavRow(
              title: 'Last seen',
              subtitle: AppFormatters.formatDateTime(device.lastActiveAt),
            ),
            XfxNavRow(
              title: 'Approximate location',
              subtitle: device.location ?? 'Unavailable',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.lg),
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
    final typography = context.typography;
    final requiresMfa = vm.overview?.mfaEnabled == true;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Remove device trust?', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Verify this change before continuing.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.device.deviceName, style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'This device must verify its identity at the next sign-in.',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              if (requiresMfa) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxPinInput(
                  controller: _codeCtrl,
                  length: 6,
                  label: 'Authenticator code',
                  validator: (v) => AppValidators.otp(v, length: 6),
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
            ],
          ),
        ),
      ),
    );
  }
}
