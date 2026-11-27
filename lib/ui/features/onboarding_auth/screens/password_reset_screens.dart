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
    final typography = context.typography;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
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
                  Text('Reset your password', style: typography.pageTitle),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Enter your registered email to receive reset instructions.',
                    style: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (vm.error != null) AuthErrorBanner(error: vm.error!),
                  XfxTextField(
                    label: 'Registered email',
                    hint: 'Enter your registered email',
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: AppValidators.email,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  XfxButton(
                    label: 'Send reset instructions',
                    isLoading: vm.isLoading,
                    onPressed: _submit,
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
    final typography = context.typography;

    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final email = viewModel.resetEmail ?? '';
        final masked =
            email.isEmpty ? 'your registered email' : maskEmailAddress(email);

        return XfxScaffold(
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Check your email', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'If this email is registered, instructions are on their way.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (viewModel.error != null)
                  AuthErrorBanner(error: viewModel.error!),
                XfxCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sent to $masked', style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Use the reset link or enter the verification code.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxNavRow(
                  title: 'Resend instructions',
                  subtitle: viewModel.resendCooldownSeconds > 0
                      ? 'Available after ${viewModel.resendCooldownSeconds} seconds'
                      : 'Send reset email again',
                  showDivider: false,
                  onTap: viewModel.canResend ? () => _resend(context) : null,
                ),
                XfxNavRow(
                  title: 'Use another email',
                  subtitle: 'Return to password recovery',
                  showDivider: false,
                  onTap: viewModel.isLoading ? null : onUseAnotherEmail,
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
    final typography = context.typography;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        return XfxScaffold(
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
                  Text('Verify it’s you', style: typography.pageTitle),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Enter the six-digit code from your reset email.',
                    style: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  XfxPinInput(
                    controller: _codeCtrl,
                    length: 6,
                    label: 'Verification code',
                    validator: (v) => AppValidators.otp(v, length: 6),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'This code expires in ${formatCountdownMmSs(widget.viewModel.codeExpirySeconds)}.',
                    style: typography.caption,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  XfxButton(
                    label: 'Verify code',
                    onPressed: _verifyCode,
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
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Row(
          children: [
            Icon(
              Icons.check_rounded,
              size: AppSpacing.iconXs,
              color: met ? colors.success : colors.textMuted,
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
              Text('Create a new password', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Choose a unique password you haven’t used before.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxTextField(
                label: 'New password',
                hint: 'Enter a new password',
                controller: _passwordCtrl,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                validator: AppValidators.password,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Password requirements', style: typography.cardTitle),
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
    final typography = context.typography;
    final original = widget.viewModel.newPasswordDraft ?? '';

    return XfxScaffold(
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
              Text('Confirm your password', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Re-enter your new password.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxTextField(
                label: 'Confirm new password',
                hint: 'Re-enter your new password',
                controller: _confirmCtrl,
                obscureText: true,
                validator: (v) => AppValidators.confirmPassword(v, original),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sign-in protection', style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Your other sessions will be signed out after this update.',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Update password',
                isLoading: _submitting,
                onPressed: _submit,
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
    final typography = context.typography;

    return XfxScaffold(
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
            Text('Your password is updated', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your account is ready to access securely.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: AppSpacing.iconMd,
                    color: colors.success,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Password changed', style: typography.cardTitle),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Sign in with your new password. Other sessions have been signed out.',
                          style: typography.bodyMuted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
