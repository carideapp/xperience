import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../auth_security_setup_view_model.dart';
import '../onboarding_auth_view_model.dart';
import '../widgets/auth_shared_widgets.dart';

/// Sign in screen matching `Sign in.png` and `Sign-in error.png`.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.viewModel,
    required this.onSignedIn,
    required this.onForgotPassword,
    required this.onContinueWithPasskey,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onSignedIn;
  final VoidCallback onForgotPassword;
  final VoidCallback onContinueWithPasskey;
  final VoidCallback? onBack;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _rememberDevice = true;

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    widget.viewModel.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await widget.viewModel.signIn(
      identifier: _identifierCtrl.text,
      password: _passwordCtrl.text,
      rememberDevice: _rememberDevice,
    );
    if (ok && mounted) {
      widget.onSignedIn();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final hasError = vm.error != null;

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
                  Text(
                    hasError ? 'Unable to sign in' : 'Welcome back',
                    style: typography.pageTitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    hasError
                        ? 'Check your details and try again.'
                        : 'Access your investment account.',
                    style: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  XfxTextField(
                    label: 'Email or phone number',
                    hint: 'Enter your email or phone number',
                    controller: _identifierCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) => AppValidators.requiredField(
                      v,
                      label: 'Email or phone number',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxTextField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: _passwordCtrl,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    validator: (v) =>
                        AppValidators.requiredField(v, label: 'Password'),
                  ),
                  if (hasError) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      vm.error!.message,
                      style: typography.caption.copyWith(color: colors.error),
                    ),
                  ] else ...[
                    const SizedBox(height: AppSpacing.md),
                    AuthCheckboxRow(
                      value: _rememberDevice,
                      onChanged: (val) => setState(() => _rememberDevice = val),
                      label: 'Remember this device',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  XfxNavRow(
                    title: hasError ? 'Reset password' : 'Forgot password?',
                    subtitle: hasError
                        ? 'Recover access securely'
                        : 'Reset your account password',
                    showDivider: false,
                    onTap: vm.isLoading ? null : widget.onForgotPassword,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  XfxButton(
                    label: hasError ? 'Try again' : 'Sign In',
                    isLoading: vm.isLoading,
                    onPressed: _submit,
                  ),
                  if (!hasError) ...[
                    const SizedBox(height: AppSpacing.md),
                    XfxButton(
                      label: 'Continue with passkey',
                      variant: XfxButtonVariant.secondary,
                      onPressed:
                          vm.isLoading ? null : widget.onContinueWithPasskey,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Biometric unlock prompt screen matching `Biometric unlock.png`.
class BiometricUnlockScreen extends StatelessWidget {
  const BiometricUnlockScreen({
    super.key,
    required this.securityViewModel,
    required this.onEnabled,
    required this.onSkip,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final VoidCallback onEnabled;
  final VoidCallback onSkip;
  final VoidCallback? onBack;

  Future<void> _enableBiometric(BuildContext context) async {
    securityViewModel.clearError();
    final ok = await securityViewModel.authenticateWithBiometrics(
      reason: 'Confirm your device biometric to enable quick unlock',
    );
    if (ok && context.mounted) {
      onEnabled();
    }
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return AnimatedBuilder(
      animation: securityViewModel,
      builder: (context, _) {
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
                Text('Unlock with your device', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Only enable biometric unlock on a device you control.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (securityViewModel.error != null)
                  AuthErrorBanner(error: securityViewModel.error!),
                XfxCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Use device authentication',
                        style: typography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Unlock with Face ID, Touch ID or your screen lock.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Financial actions may still require additional verification.',
                  style: typography.caption,
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Enable biometric unlock',
                  isLoading: securityViewModel.isLoading,
                  onPressed: () => _enableBiometric(context),
                ),
                const SizedBox(height: AppSpacing.md),
                XfxButton(
                  label: 'Not now',
                  variant: XfxButtonVariant.secondary,
                  onPressed: securityViewModel.isLoading ? null : onSkip,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
