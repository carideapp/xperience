import 'package:flutter/material.dart';

import '../theme/theme.dart';
import '../utils/app_error.dart';
import 'xfx_button.dart';

enum XfxStateKind {
  loading,
  empty,
  noResults,
  networkError,
  serverError,
  permissionDenied,
  unavailable,
}

/// Reusable state view for loading, empty, error, and unconfigured states.
/// Uses simple clean icons (no cartoon illustrations) per `figma_prompt.md`.
class XfxStateView extends StatelessWidget {
  const XfxStateView({
    super.key,
    required this.kind,
    this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.compact = false,
  });

  factory XfxStateView.fromException(
    AppException error, {
    VoidCallback? onRetry,
    bool compact = false,
  }) {
    final kind = switch (error.kind) {
      AppErrorKind.network || AppErrorKind.timeout => XfxStateKind.networkError,
      AppErrorKind.permissionDenied => XfxStateKind.permissionDenied,
      AppErrorKind.unconfigured => XfxStateKind.unavailable,
      _ => XfxStateKind.serverError,
    };
    return XfxStateView(
      kind: kind,
      message: error.message,
      actionLabel: onRetry != null ? 'Try again' : null,
      onAction: onRetry,
      compact: compact,
    );
  }

  final XfxStateKind kind;
  final String? title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (kind == XfxStateKind.loading) {
      return Padding(
        padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xxxl),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              ),
              if (message != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  message!,
                  style: typography.bodyMuted,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final (icon, defaultTitle, defaultMessage, iconColor) = switch (kind) {
      XfxStateKind.loading => (
          Icons.hourglass_empty_rounded,
          'Loading',
          '',
          colors.primary,
        ),
      XfxStateKind.empty => (
          Icons.inbox_outlined,
          'Nothing here yet',
          'Records will appear here once available.',
          colors.textSecondary,
        ),
      XfxStateKind.noResults => (
          Icons.search_off_rounded,
          'No matching results',
          'Try adjusting your search or filters.',
          colors.textSecondary,
        ),
      XfxStateKind.networkError => (
          Icons.wifi_off_rounded,
          'Connection unavailable',
          'Check your internet connection and try again.',
          colors.warning,
        ),
      XfxStateKind.serverError => (
          Icons.error_outline_rounded,
          'Unable to load data',
          'Something went wrong while reaching the server. Please try again.',
          colors.error,
        ),
      XfxStateKind.permissionDenied => (
          Icons.lock_outline_rounded,
          'Access restricted',
          'You do not have permission to view this information.',
          colors.error,
        ),
      XfxStateKind.unavailable => (
          Icons.info_outline_rounded,
          'Not configured yet',
          'This feature is currently unavailable.',
          colors.textSecondary,
        ),
    };

    return Padding(
      padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xxl),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? AppSpacing.avatarMd : AppSpacing.huge,
              height: compact ? AppSpacing.avatarMd : AppSpacing.huge,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: compact ? AppSpacing.iconMd : AppSpacing.iconLg,
                color: iconColor,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title ?? defaultTitle,
              style: typography.cardTitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message ?? defaultMessage,
              style: typography.bodyMuted,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: actionLabel!,
                onPressed: onAction,
                compact: compact,
                expanded: !compact,
              ),
            ],
            if (secondaryActionLabel != null && onSecondaryAction != null) ...[
              const SizedBox(height: AppSpacing.sm),
              XfxButton(
                label: secondaryActionLabel!,
                onPressed: onSecondaryAction,
                variant: XfxButtonVariant.secondary,
                compact: compact,
                expanded: !compact,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
