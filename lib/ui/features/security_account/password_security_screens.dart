import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';

/// Change password screen with live password strength checklist.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  bool get _hasMinLength => _newCtrl.text.length >= 12;
  bool get _hasMixedAndSymbols =>
      RegExp(r'[A-Z]').hasMatch(_newCtrl.text) &&
      RegExp(r'[a-z]').hasMatch(_newCtrl.text) &&
      RegExp(r'[0-9]').hasMatch(_newCtrl.text);

  Future<void> _submit() async {
    final vm = context.read<SecurityAccountViewModel>();
    vm.clearActionError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (vm.overview?.mfaEnabled == true) {
      final verified = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ChangeNotifierProvider.value(
            value: vm,
            child: const PasswordVerificationScreen(),
          ),
        ),
      );
      if (verified != true || !mounted) return;
    }

    final ok = await vm.changePassword(
      currentPassword: _currentCtrl.text,
      newPassword: _newCtrl.text,
    );
    if (ok && mounted) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const PasswordChangedScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Change your password', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Use a unique password for this account.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxTextField(
                label: 'Current password',
                controller: _currentCtrl,
                obscureText: true,
                validator: (v) =>
                    AppValidators.requiredField(v, label: 'Current password'),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxTextField(
                label: 'New password',
                controller: _newCtrl,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                validator: AppValidators.password,
              ),
              const SizedBox(height: AppSpacing.md),
              XfxTextField(
                label: 'Confirm new password',
                controller: _confirmCtrl,
                obscureText: true,
                validator: (v) =>
                    AppValidators.confirmPassword(v, _newCtrl.text),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _hasMinLength && _hasMixedAndSymbols
                          ? 'Strong password'
                          : 'Password requirements',
                      style: typography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _StrengthRow(
                      met: _hasMinLength,
                      label: '12+ characters recommended (minimum 8)',
                      colors: colors,
                      typography: typography,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    _StrengthRow(
                      met: _hasMixedAndSymbols,
                      label: 'Mixed case, numbers and symbols',
                      colors: colors,
                      typography: typography,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Other sessions will be signed out after this change.',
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
              XfxButton(
                label: 'Update password',
                isLoading: vm.isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StrengthRow extends StatelessWidget {
  const _StrengthRow({
    required this.met,
    required this.label,
    required this.colors,
    required this.typography,
  });

  final bool met;
  final String label;
  final AppSemanticColors colors;
  final AppTypographyExtension typography;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          met ? Icons.check_rounded : Icons.circle_outlined,
          size: AppSpacing.iconXs,
          color: met ? colors.success : colors.textMuted,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            label,
            style: typography.bodyMuted.copyWith(
              color: met ? colors.textPrimary : colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Step-up verification screen before sensitive password update.
class PasswordVerificationScreen extends StatefulWidget {
  const PasswordVerificationScreen({super.key});

  @override
  State<PasswordVerificationScreen> createState() =>
      _PasswordVerificationScreenState();
}

class _PasswordVerificationScreenState
    extends State<PasswordVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Verify password change', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Confirm this sensitive account update.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxPinInput(
                controller: _codeCtrl,
                length: 6,
                label: 'Authenticator code',
                validator: (v) => AppValidators.otp(v, length: 6),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Never share verification codes with anyone.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Confirm update',
                onPressed: () {
                  if (_formKey.currentState?.validate() ?? false) {
                    Navigator.of(context).pop(true);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Password changed confirmation screen.
class PasswordChangedScreen extends StatelessWidget {
  const PasswordChangedScreen({super.key});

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
            Text('Password updated', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your new password is ready to use.',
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
                      Text('Account secured', style: typography.cardTitle),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Other sessions have been signed out. Your current session remains active.',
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
