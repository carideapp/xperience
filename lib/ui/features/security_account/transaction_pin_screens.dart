import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';

/// Transaction PIN settings overview screen.
class TransactionPinSettingsScreen extends StatelessWidget {
  const TransactionPinSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final enabled = vm.overview?.transactionPinEnabled ?? false;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Transaction PIN', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Protect withdrawals and other sensitive financial actions.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    enabled
                        ? 'Transaction PIN enabled'
                        : 'Transaction PIN not set',
                    style: typography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    enabled
                        ? 'Six-digit PIN active for withdrawals'
                        : 'Set a six-digit PIN to authorise withdrawals',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (enabled) ...[
              XfxNavRow(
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
              XfxNavRow(
                title: 'Forgot transaction PIN?',
                subtitle: 'Recover with additional verification',
                showDivider: false,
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
            const SizedBox(height: AppSpacing.lg),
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
              Text('Set a new PIN', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Use a unique six-digit transaction PIN.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Change transaction PIN', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose a PIN that is difficult to guess.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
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
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true, showBack: false),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Transaction PIN updated', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text('Your new PIN is active.', style: typography.bodyMuted),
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
                      Text('PIN changed securely', style: typography.cardTitle),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'A security notification has been sent to your account.',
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Recover transaction PIN', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Confirm your identity before choosing a new PIN.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxTextField(
                label: 'Account password',
                controller: _passwordCtrl,
                obscureText: true,
                validator: (v) =>
                    AppValidators.requiredField(v, label: 'Account password'),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxPinInput(
                controller: _codeCtrl,
                length: 6,
                label: 'Authenticator code',
                validator: (v) => AppValidators.otp(v, length: 6),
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
            ],
          ),
        ),
      ),
    );
  }
}
