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
    if (vm.isLoadingEvents && vm.events.isEmpty) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        message: 'Loading security activity...',
      );
    }

    if (vm.eventsError != null && vm.events.isEmpty) {
      return SecurityErrorScreen(
        error: vm.eventsError!,
        onRetry: vm.retryAll,
      );
    }

    if (vm.events.isEmpty) {
      return const XfxStateView(
        kind: XfxStateKind.empty,
        title: 'No security activity yet',
        message: 'Sign-ins and account protection changes will appear here.',
      );
    }

    final events = vm.events;

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Security activity', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Recent account access and protection changes.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < events.length; i++)
            XfxNavRow(
              title: events[i].eventType,
              subtitle: [
                AppFormatters.formatDateTime(events[i].createdAt),
                if (events[i].deviceName != null) events[i].deviceName!,
                if (events[i].location != null) events[i].location!,
              ].join(' · '),
              showDivider: i < events.length - 1,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: SecurityEventDetailsScreen(event: events[i]),
                  ),
                ),
              ),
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
        ],
      ),
    );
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(event.eventType, style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppFormatters.formatDateTime(event.createdAt),
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Device', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    event.deviceName ?? 'Device details unavailable',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'Details',
              subtitle: event.description,
            ),
            XfxNavRow(
              title: 'Location',
              subtitle: event.location != null
                  ? '${event.location!} · Approximate'
                  : 'Unavailable',
              showDivider: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'If you don\'t recognise this event, secure your account immediately.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'This wasn\'t me',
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
          ],
        ),
      ),
    );
  }
}
