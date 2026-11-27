import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/app_error.dart';
import '../../../../core/widgets/widgets.dart';

/// Masks an email address for display (e.g. `a***@example.com`).
String maskEmailAddress(String email) {
  final parts = email.split('@');
  if (parts.length != 2 || parts[0].isEmpty) return email;
  final local = parts[0];
  final visible = local.substring(0, 1);
  return '$visible***@${parts[1]}';
}

/// Masks a phone number for display (e.g. `+234 *** *** 5678`).
String maskPhoneNumber(String phone) {
  final trimmed = phone.trim();
  if (trimmed.length <= 4) return trimmed;
  final tail = trimmed.substring(trimmed.length - 4);
  final prefix = trimmed.startsWith('+')
      ? trimmed.substring(0, trimmed.length >= 4 ? 4 : 1)
      : '';
  return '$prefix *** *** $tail'.trim();
}

/// Formats remaining seconds as `MM:SS`.
String formatCountdownMmSs(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final minutes = (clamped ~/ 60).toString().padLeft(2, '0');
  final seconds = (clamped % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// Reusable checkbox row styled strictly with centralised theme tokens.
class AuthCheckboxRow extends StatelessWidget {
  const AuthCheckboxRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.onLabelTap,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final VoidCallback? onLabelTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: AppSpacing.iconLg,
          height: AppSpacing.iconLg,
          child: Checkbox(
            value: value,
            onChanged: (checked) => onChanged(checked ?? false),
            activeColor: colors.primary,
            checkColor: colors.onPrimary,
            side: BorderSide(
              color: colors.border,
              width: AppSpacing.borderFocused,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.xs),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: GestureDetector(
            onTap: onLabelTap ?? () => onChanged(!value),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(label, style: typography.bodyMuted),
            ),
          ),
        ),
      ],
    );
  }
}

/// Inline error banner shown when an auth operation fails.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({
    super.key,
    required this.error,
  });

  final AppException error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: XfxBanner(
        message: error.message,
        variant: error.kind == AppErrorKind.network ||
                error.kind == AppErrorKind.timeout
            ? XfxBannerVariant.warning
            : XfxBannerVariant.error,
        icon: error.kind == AppErrorKind.network ||
                error.kind == AppErrorKind.timeout
            ? Icons.wifi_off_rounded
            : Icons.error_outline_rounded,
      ),
    );
  }
}

/// Shows a neutral confirmation snackbar using centralised theme tokens.
void showAuthSnackBar(BuildContext context, String message) {
  final colors = context.colors;
  final typography = context.typography;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: typography.body.copyWith(color: colors.onPrimary),
      ),
      backgroundColor: colors.textPrimary,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
