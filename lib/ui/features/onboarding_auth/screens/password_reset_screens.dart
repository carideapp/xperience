import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../onboarding_auth_view_model.dart';
import '../widgets/auth_shared_widgets.dart';

/// Forgot password entry screen matching `Forgot password.png`.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.viewModel,
    required this.onInstructionsSent,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onInstructionsSent;
  final VoidCallback? onBack;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    widget.viewModel.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.viewModel.sendPasswordReset(_emailCtrl.text);
    if (ok && mounted) {
      widget.onInstructionsSent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: widget.onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AuthHeroHeader(
                    icon: Icons.lock_reset_rounded,
                    badgeLabel: 'Account recovery',
                    emphasizedBadge: true,
                    title: 'Reset your password',
                    subtitle:
                        'Enter your registered email to receive reset instructions.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (vm.error != null) AuthErrorBanner(error: vm.error!),
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        XfxTextField(
                          label: 'Registered email',
                          hint: 'Enter your registered email',
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          validator: AppValidators.email,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        XfxButton(
                          label: 'Send reset instructions',
                          isLoading: vm.isLoading,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Reset instructions confirmation screen matching `Reset instructions.png`.
class ResetInstructionsScreen extends StatelessWidget {
  const ResetInstructionsScreen({
    super.key,
    required this.viewModel,
    required this.onEnterCode,
    required this.onUseAnotherEmail,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onEnterCode;
  final VoidCallback onUseAnotherEmail;
  final VoidCallback? onBack;

  Future<void> _resend(BuildContext context) async {
    final email = viewModel.resetEmail;
    if (!viewModel.canResend || email == null || email.isEmpty) return;
    final ok = await viewModel.sendPasswordReset(email);
    if (ok && context.mounted) {
      showAuthSnackBar(context, 'Reset instructions re-sent.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final email = viewModel.resetEmail ?? '';
        final masked =
            email.isEmpty ? 'your registered email' : maskEmailAddress(email);

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AuthHeroHeader(
                  icon: Icons.forward_to_inbox_rounded,
                  badgeLabel: 'Instructions sent',
                  emphasizedBadge: true,
                  title: 'Check your email',
                  subtitle:
                      'If this email is registered, instructions are on their way.',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (viewModel.error != null)
                  AuthErrorBanner(error: viewModel.error!),
                AuthInfoCard(
                  icon: Icons.mark_email_unread_outlined,
                  title: 'Sent to $masked',
                  body: 'Use the reset link or enter the verification code.',
                ),
                const SizedBox(height: AppSpacing.lg),
                AuthActionListCard(
                  items: [
                    AuthActionRowItem(
                      icon: Icons.refresh_rounded,
                      title: 'Resend instructions',
                      subtitle: viewModel.resendCooldownSeconds > 0
                          ? 'Available after ${viewModel.resendCooldownSeconds} seconds'
                          : 'Send reset email again',
                      onTap: viewModel.canResend ? () => _resend(context) : null,
                    ),
                    AuthActionRowItem(
                      icon: Icons.alternate_email_rounded,
                      title: 'Use another email',
                      subtitle: 'Return to password recovery',
                      onTap: viewModel.isLoading ? null : onUseAnotherEmail,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Enter verification code',
                  onPressed: onEnterCode,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Password reset 6-digit code screen matching `Reset code.png`.
class ResetCodeScreen extends StatefulWidget {
  const ResetCodeScreen({
    super.key,
    required this.viewModel,
    required this.onCodeVerified,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onCodeVerified;
  final VoidCallback? onBack;

  @override
  State<ResetCodeScreen> createState() => _ResetCodeScreenState();
}

class _ResetCodeScreenState extends State<ResetCodeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  void _verifyCode() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.viewModel.setResetCode(_codeCtrl.text);
    widget.onCodeVerified();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: widget.onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthHeroHeader(
                    icon: Icons.pin_outlined,
                    badgeLabel: 'Verify reset code',
                    emphasizedBadge: true,
                    title: 'Verify it’s you',
                    subtitle: 'Enter the six-digit code from your reset email.',
                    footer: AuthHeroPill(
                      icon: Icons.schedule_rounded,
                      label:
                          'This code expires in ${formatCountdownMmSs(widget.viewModel.codeExpirySeconds)}.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        XfxPinInput(
                          controller: _codeCtrl,
                          length: 6,
                          label: 'Verification code',
                          validator: (v) => AppValidators.otp(v, length: 6),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        XfxButton(
                          label: 'Verify code',
                          onPressed: _verifyCode,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// New password entry screen matching `New password.png`.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({
    super.key,
    required this.viewModel,
    required this.onContinue,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onContinue;
  final VoidCallback? onBack;

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.viewModel.setNewPasswordDraft(_passwordCtrl.text);
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final value = _passwordCtrl.text;

    final hasLength = value.length >= 12;
    final hasCases =
        RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value);
    final hasNumberAndSpecial = RegExp(r'[0-9]').hasMatch(value) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(value);

    Widget requirementRow(String text, bool met) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Row(
          children: [
            Container(
              width: AppSpacing.iconMd,
              height: AppSpacing.iconMd,
              decoration: BoxDecoration(
                color: met ? colors.successSurface : colors.surface,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.check_rounded,
                size: AppSpacing.iconXs,
                color: met ? colors.success : colors.textMuted,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: typography.bodyMuted.copyWith(
                  color: met ? colors.textPrimary : colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        onBack: widget.onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthHeroHeader(
                icon: Icons.password_rounded,
                badgeLabel: 'New credentials',
                emphasizedBadge: true,
                title: 'Create a new password',
                subtitle: 'Choose a unique password you haven’t used before.',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: XfxTextField(
                  label: 'New password',
                  hint: 'Enter a new password',
                  controller: _passwordCtrl,
                  obscureText: true,
                  onChanged: (_) => setState(() {}),
                  validator: AppValidators.password,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AuthIconBadge(icon: Icons.shield_outlined),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          'Password requirements',
                          style: typography.cardTitle,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    requirementRow('12 or more characters', hasLength),
                    requirementRow('Uppercase and lowercase letters', hasCases),
                    requirementRow(
                      'A number and a special character',
                      hasNumberAndSpecial,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Continue',
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Confirm password screen matching `Confirm password.png`.
class ConfirmPasswordScreen extends StatefulWidget {
  const ConfirmPasswordScreen({
    super.key,
    required this.viewModel,
    required this.onUpdatePassword,
    this.onSuccess,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final Future<bool> Function(String newPassword) onUpdatePassword;
  final VoidCallback? onSuccess;
  final VoidCallback? onBack;

  @override
  State<ConfirmPasswordScreen> createState() => _ConfirmPasswordScreenState();
}

class _ConfirmPasswordScreenState extends State<ConfirmPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _confirmCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final ok = await widget.onUpdatePassword(_confirmCtrl.text);
    if (mounted) {
      setState(() => _submitting = false);
      if (ok) {
        widget.onSuccess?.call();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final original = widget.viewModel.newPasswordDraft ?? '';

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        onBack: widget.onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthHeroHeader(
                icon: Icons.verified_user_outlined,
                badgeLabel: 'Final step',
                emphasizedBadge: true,
                title: 'Confirm your password',
                subtitle: 'Re-enter your new password.',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XfxTextField(
                      label: 'Confirm new password',
                      hint: 'Re-enter your new password',
                      controller: _confirmCtrl,
                      obscureText: true,
                      validator: (v) =>
                          AppValidators.confirmPassword(v, original),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    XfxButton(
                      label: 'Update password',
                      isLoading: _submitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AuthInfoCard(
                icon: Icons.devices_other_rounded,
                title: 'Sign-in protection',
                body:
                    'Your other sessions will be signed out after this update.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Password reset success screen matching `Reset success.png`.
class ResetSuccessScreen extends StatelessWidget {
  const ResetSuccessScreen({
    super.key,
    required this.onBackToSignIn,
    this.onBack,
  });

  final VoidCallback onBackToSignIn;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        showBack: onBack != null,
        onBack: onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthHeroHeader(
              icon: Icons.check_circle_outline_rounded,
              badgeLabel: 'Password updated',
              emphasizedBadge: true,
              title: 'Your password is updated',
              subtitle: 'Your account is ready to access securely.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthInfoCard(
              icon: Icons.check_rounded,
              badgeBackground: colors.successSurface,
              badgeIconColor: colors.success,
              title: 'Password changed',
              body:
                  'Sign in with your new password. Other sessions have been signed out.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Sign In',
              onPressed: onBackToSignIn,
            ),
          ],
        ),
      ),
    );
  }
}
