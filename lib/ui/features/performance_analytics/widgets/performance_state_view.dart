import 'package:flutter/material.dart';

import '../../../../core/utils/app_error.dart';
import '../../../../core/widgets/widgets.dart';

/// Maps Performance & Analytics states (loading, no data, no filter results,
/// network error, permission denied, server error) to [XfxStateView] with the
/// exact copy and actions defined in the design specification.
class PerformanceStateView extends StatelessWidget {
  const PerformanceStateView({
    super.key,
    required this.kind,
    required this.onPrimaryAction,
    this.onSecondaryAction,
    this.primaryLabel,
    this.secondaryLabel,
    this.title,
    this.message,
  });

  factory PerformanceStateView.fromException(
    AppException error, {
    required VoidCallback onRetry,
    VoidCallback? onViewInvestments,
    VoidCallback? onReturnHome,
  }) {
    switch (error.kind) {
      case AppErrorKind.network:
      case AppErrorKind.timeout:
        return PerformanceStateView(
          kind: XfxStateKind.networkError,
          title: 'You’re offline',
          message:
              'Reconnect to retrieve the latest approved records. Previously reported values are not a live trading feed.',
          primaryLabel: 'Retry',
          onPrimaryAction: onRetry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondaryAction: onReturnHome,
        );
      case AppErrorKind.permissionDenied:
      case AppErrorKind.unauthenticated:
        return PerformanceStateView(
          kind: XfxStateKind.permissionDenied,
          title: 'Record access unavailable',
          message:
              'You do not have access to this performance record. Only records applicable to your account may be viewed.',
          primaryLabel: onViewInvestments != null
              ? 'View my investments'
              : 'Retry',
          onPrimaryAction: onViewInvestments ?? onRetry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondaryAction: onReturnHome,
        );
      case AppErrorKind.unconfigured:
        return PerformanceStateView(
          kind: XfxStateKind.unavailable,
          title: 'Performance unavailable',
          message: error.message,
          primaryLabel: 'Retry',
          onPrimaryAction: onRetry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondaryAction: onReturnHome,
        );
      case AppErrorKind.notFound:
      case AppErrorKind.validation:
      case AppErrorKind.server:
      case AppErrorKind.unknown:
        return PerformanceStateView(
          kind: XfxStateKind.serverError,
          title: 'Performance unavailable',
          message:
              'We couldn’t retrieve approved records. Your investments and financial history are unchanged.',
          primaryLabel: 'Retry',
          onPrimaryAction: onRetry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondaryAction: onReturnHome,
        );
    }
  }

  final XfxStateKind kind;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onSecondaryAction;
  final String? primaryLabel;
  final String? secondaryLabel;
  final String? title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return XfxStateView(
      kind: kind,
      title: title,
      message: message,
      actionLabel: primaryLabel,
      onAction: onPrimaryAction,
      secondaryActionLabel: secondaryLabel,
      onSecondaryAction: onSecondaryAction,
    );
  }
}
