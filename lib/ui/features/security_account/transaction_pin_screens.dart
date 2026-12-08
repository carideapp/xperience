import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';
import 'security_centre_screen.dart';

/// Transaction PIN settings overview screen.
class TransactionPinSettingsScreen extends StatelessWidget {
  const TransactionPinSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final enabled = vm.overview?.transactionPinEnabled ?? false;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.pin_outlined,
              title: 'Transaction PIN',
              subtitle:
                  'Protect withdrawals and other sensitive financial actions.',
              statusLabel: enabled ? 'Active' : 'Not set',
              statusTone:
                  enabled ? XfxBadgeTone.success : XfxBadgeTone.warning,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecurityInfoCard(
              icon: enabled
                  ? Icons.check_circle_outline_rounded
                  : Icons.warning_amber_rounded,
              tone: enabled
                  ? SecurityBadgeTone.success
                  : SecurityBadgeTone.warning,
              title: enabled
                  ? 'Transaction PIN enabled'
                  : 'Transaction PIN not set',
              body: enabled
                  ? 'Six-digit PIN active for withdrawals'
                  : 'Set a six-digit PIN to authorise withdrawals',
            ),
            if (enabled) ...[
              const SizedBox(height: AppSpacing.lg),
              SecuritySectionGroup(
                title: 'PIN actions',
                items: [
                  SecurityMenuItem(
                    icon: Icons.edit_outlined,
                    title: 'Change transaction PIN',
                    subtitle: 'You\'ll need your current PIN',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const ChangePinScreen(),
                        ),
                      ),
                    ),
                  ),
                  SecurityMenuItem(
                    icon: Icons.lock_reset_rounded,
                    tone: SecurityBadgeTone.warning,
                    title: 'Forgot transaction PIN?',
                    subtitle: 'Recover with additional verification',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const RecoverPinScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Your PIN is separate from your account password.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: enabled ? 'Change PIN' : 'Set transaction PIN',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: enabled
                        ? const ChangePinScreen()
                        : const NewPinScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Set a new 6-digit transaction PIN screen.
class NewPinScreen extends StatefulWidget {
  const NewPinScreen({super.key});

  @override
  State<NewPinScreen> createState() => _NewPinScreenState();
}

class _NewPinScreenState extends State<NewPinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _pinCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SecurityHeroCard(
                icon: Icons.pin_outlined,
                title: 'Set a new PIN',
                subtitle: 'Use a unique six-digit transaction PIN.',
                statusLabel: '6-digit PIN',
                statusTone: XfxBadgeTone.success,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XfxPinInput(
                      controller: _pinCtrl,
                      length: 6,
                      obscureText: true,
                      label: 'New six-digit PIN',
                      validator: (v) => AppValidators.pin(v, length: 6),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxPinInput(
                      controller: _confirmCtrl,
                      length: 6,
                      obscureText: true,
                      label: 'Confirm PIN',
                      validator: (v) {
                        final base = AppValidators.pin(v, length: 6);
                        if (base != null) return base;
                        if (v != _pinCtrl.text) return 'PINs do not match.';
                        return null;
                      },
                    ),
                  ],
                ),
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
                label: 'Save transaction PIN',
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final ok = await vm.setOrChangeTransactionPin(
                    newPin: _pinCtrl.text.trim(),
                  );
                  if (ok && context.mounted) {
                    await Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const PinUpdatedScreen(),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Change existing 6-digit transaction PIN screen.
class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SecurityHeroCard(
                icon: Icons.pin_outlined,
                title: 'Change transaction PIN',
                subtitle: 'Choose a PIN that is difficult to guess.',
                statusLabel: 'Update PIN',
                statusTone: XfxBadgeTone.success,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XfxPinInput(
                      controller: _currentCtrl,
                      length: 6,
                      obscureText: true,
                      label: 'Current PIN',
                      validator: (v) => AppValidators.pin(v, length: 6),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxPinInput(
                      controller: _newCtrl,
                      length: 6,
                      obscureText: true,
                      label: 'New six-digit PIN',
                      validator: (v) => AppValidators.pin(v, length: 6),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxPinInput(
                      controller: _confirmCtrl,
                      length: 6,
                      obscureText: true,
                      label: 'Confirm new PIN',
                      validator: (v) {
                        final base = AppValidators.pin(v, length: 6);
                        if (base != null) return base;
                        if (v != _newCtrl.text) return 'PINs do not match.';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Avoid birthdays, repeated digits and simple sequences.',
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
                label: 'Update PIN',
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final ok = await vm.setOrChangeTransactionPin(
                    currentPin: _currentCtrl.text.trim(),
                    newPin: _newCtrl.text.trim(),
                  );
                  if (ok && context.mounted) {
                    await Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const PinUpdatedScreen(),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Transaction PIN updated confirmation screen.
class PinUpdatedScreen extends StatelessWidget {
  const PinUpdatedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true, showBack: false),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.check_circle_outline_rounded,
              title: 'Transaction PIN updated',
              subtitle: 'Your new PIN is active.',
              statusLabel: 'Active',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecurityInfoCard(
              icon: Icons.verified_user_outlined,
              tone: SecurityBadgeTone.success,
              title: 'PIN changed securely',
              body: 'A security notification has been sent to your account.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to Security Centre',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Recover transaction PIN screen.
class RecoverPinScreen extends StatefulWidget {
  const RecoverPinScreen({super.key});

  @override
  State<RecoverPinScreen> createState() => _RecoverPinScreenState();
}

class _RecoverPinScreenState extends State<RecoverPinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SecurityHeroCard(
                icon: Icons.lock_reset_rounded,
                title: 'Recover transaction PIN',
                subtitle: 'Confirm your identity before choosing a new PIN.',
                statusLabel: 'Verification',
                statusTone: XfxBadgeTone.warning,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XfxTextField(
                      label: 'Account password',
                      controller: _passwordCtrl,
                      obscureText: true,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        label: 'Account password',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxPinInput(
                      controller: _codeCtrl,
                      length: 6,
                      label: 'Authenticator code',
                      validator: (v) => AppValidators.otp(v, length: 6),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Additional account review may be required if verification fails.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Verify identity',
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: const NewPinScreen(),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
