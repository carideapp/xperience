import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'password_security_screens.dart';
import 'security_account_viewmodel.dart';
import 'security_centre_screen.dart';

/// Recent security activity list screen.
class SecurityActivityScreen extends StatelessWidget {
  const SecurityActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(context, vm, colors),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SecurityAccountViewModel vm,
    AppSemanticColors colors,
  ) {
    if (vm.isLoadingEvents && vm.events.isEmpty) {
      return const Padding(
        padding: AppSpacing.screenPadding,
        child: Center(
          child: XfxCard(
            elevated: true,
            padding: EdgeInsets.all(AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading security activity...',
            ),
          ),
        ),
      );
    }

    if (vm.eventsError != null && vm.events.isEmpty) {
      return SecurityErrorScreen(
        error: vm.eventsError!,
        onRetry: vm.retryAll,
      );
    }

    if (vm.events.isEmpty) {
      return const Padding(
        padding: AppSpacing.screenPadding,
        child: Center(
          child: XfxCard(
            elevated: true,
            padding: EdgeInsets.all(AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.empty,
              title: 'No security activity yet',
              message: 'Sign-ins and account protection changes will appear here.',
            ),
          ),
        ),
      );
    }

    final events = vm.events;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () async => vm.retryAll(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          SecurityHeroCard(
            icon: Icons.history_rounded,
            title: 'Security activity',
            subtitle: 'Recent account access and protection changes.',
            statusLabel:
                '${events.length} ${events.length == 1 ? 'event' : 'events'}',
            statusTone: XfxBadgeTone.success,
          ),
          const SizedBox(height: AppSpacing.lg),
          SecuritySectionGroup(
            title: 'Recent events',
            items: [
              for (final event in events)
                SecurityMenuItem(
                  icon: _iconForEvent(event.eventType),
                  tone: _toneForEvent(event.eventType),
                  title: event.eventType,
                  subtitle: [
                    AppFormatters.formatDateTime(event.createdAt),
                    if (event.deviceName != null) event.deviceName!,
                    if (event.location != null) event.location!,
                  ].join(' · '),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: SecurityEventDetailsScreen(event: event),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Review latest event',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChangeNotifierProvider.value(
                  value: vm,
                  child: SecurityEventDetailsScreen(event: events.first),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  IconData _iconForEvent(String eventType) {
    final lower = eventType.toLowerCase();
    if (lower.contains('password')) return Icons.lock_outline_rounded;
    if (lower.contains('pin')) return Icons.pin_outlined;
    if (lower.contains('mfa') || lower.contains('authenticator')) {
      return Icons.verified_user_outlined;
    }
    if (lower.contains('sign') || lower.contains('login')) {
      return Icons.login_rounded;
    }
    if (lower.contains('device') || lower.contains('session')) {
      return Icons.devices_outlined;
    }
    return Icons.shield_outlined;
  }

  SecurityBadgeTone _toneForEvent(String eventType) {
    final lower = eventType.toLowerCase();
    if (lower.contains('fail') ||
        lower.contains('block') ||
        lower.contains('revok') ||
        lower.contains('disable')) {
      return SecurityBadgeTone.warning;
    }
    return SecurityBadgeTone.primary;
  }
}

/// Security event details screen.
class SecurityEventDetailsScreen extends StatelessWidget {
  const SecurityEventDetailsScreen({
    super.key,
    required this.event,
  });

  final SecurityEvent event;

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
              icon: Icons.shield_outlined,
              title: event.eventType,
              subtitle: AppFormatters.formatDateTime(event.createdAt),
              statusLabel: 'Security log',
              statusTone: XfxBadgeTone.neutral,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecurityInfoCard(
              icon: Icons.devices_outlined,
              tone: SecurityBadgeTone.primary,
              title: 'Device',
              body: event.deviceName ?? 'Device details unavailable',
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Event details',
              items: [
                SecurityMenuItem(
                  icon: Icons.description_outlined,
                  title: 'Details',
                  subtitle: event.description,
                  showChevron: false,
                ),
                SecurityMenuItem(
                  icon: Icons.location_on_outlined,
                  title: 'Location',
                  subtitle: event.location != null
                      ? '${event.location!} · Approximate'
                      : 'Unavailable',
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'If you don\'t recognise this event, secure your account immediately.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'This wasn\'t me',
              icon: Icons.gpp_maybe_outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const ChangePasswordScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Back to activity',
              variant: XfxButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
