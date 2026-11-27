import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';

/// Authenticator MFA management & enrollment screen.
class MfaManagementScreen extends StatefulWidget {
  const MfaManagementScreen({super.key});

  @override
  State<MfaManagementScreen> createState() => _MfaManagementScreenState();
}

class _MfaManagementScreenState extends State<MfaManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  bool _copiedSecret = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final overview = vm.overview;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: overview == null
            ? const XfxStateView(
                kind: XfxStateKind.unavailable,
                title: 'MFA status unavailable',
                message: 'Unable to load authenticator settings.',
              )
            : overview.mfaEnabled
                ? _buildEnabledView(context, vm, overview, typography)
                : _buildEnrollmentView(context, vm, typography, colors),
      ),
    );
  }

  Widget _buildEnabledView(
    BuildContext context,
    SecurityAccountViewModel vm,
    dynamic overview,
    AppTypographyExtension typography,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Authenticator MFA', style: typography.pageTitle),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Your account has an additional sign-in protection layer.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Authenticator enabled', style: typography.cardTitle),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Time-based six-digit verification is active',
                style: typography.bodyMuted,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const XfxNavRow(
          title: 'Verify with an authenticator',
          subtitle: 'Time-based six-digit codes',
        ),
        XfxNavRow(
          title: 'Recovery codes',
          subtitle:
              '${overview.unusedRecoveryCodesCount} unused backup credentials',
          showDivider: false,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChangeNotifierProvider.value(
                value: vm,
                child: const RecoveryCodeManagementScreen(),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Disabling MFA makes your account less protected.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(
          label: 'Disable authenticator',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChangeNotifierProvider.value(
                value: vm,
                child: const DisableMfaScreen(),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        XfxButton(
          label: 'Keep enabled',
          variant: XfxButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildEnrollmentView(
    BuildContext context,
    SecurityAccountViewModel vm,
    AppTypographyExtension typography,
    AppSemanticColors colors,
  ) {
    final secret = vm.totpSecretKey;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Set up authenticator', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Protect sign-ins and sensitive account changes with a six-digit authenticator code.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (secret == null) ...[
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Authenticator not enabled', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Generate a setup key to link an authenticator app such as Google Authenticator or 1Password.',
                    style: typography.bodyMuted,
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
              label: 'Begin authenticator setup',
              isLoading: vm.isSubmitting,
              onPressed: vm.beginTotpEnrollment,
            ),
          ] else ...[
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Setup key', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  SelectableText(secret, style: typography.financialRow),
                  const SizedBox(height: AppSpacing.sm),
                  XfxLinkAction(
                    label: _copiedSecret ? 'Copied to clipboard' : 'Copy setup key',
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: secret));
                      setState(() => _copiedSecret = true);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxPinInput(
              controller: _codeCtrl,
              length: 6,
              label: 'Authenticator code',
              validator: (v) => AppValidators.otp(v, length: 6),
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
              label: 'Verify and enable',
              isLoading: vm.isSubmitting,
              onPressed: () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                final ok = await vm.confirmTotpEnrollment(_codeCtrl.text.trim());
                if (ok && context.mounted) {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: const GeneratedRecoveryCodesScreen(),
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Confirm MFA disablement screen.
class DisableMfaScreen extends StatefulWidget {
  const DisableMfaScreen({super.key});

  @override
  State<DisableMfaScreen> createState() => _DisableMfaScreenState();
}

class _DisableMfaScreenState extends State<DisableMfaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    _passwordCtrl.dispose();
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
              Text('Confirm MFA change', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Verify before disabling your authenticator.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reduced account protection',
                      style: typography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'You\'ll no longer be asked for an authenticator code at sign-in. Sensitive financial actions may still require verification.',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxPinInput(
                controller: _codeCtrl,
                length: 6,
                label: 'Current authenticator code',
                validator: (v) => AppValidators.otp(v, length: 6),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxTextField(
                label: 'Account password',
                controller: _passwordCtrl,
                obscureText: true,
                validator: (v) =>
                    AppValidators.requiredField(v, label: 'Account password'),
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
                label: 'Verify and disable',
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final ok = await vm.disableTotp(_codeCtrl.text.trim());
                  if (ok && context.mounted) {
                    await Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const MfaDisabledScreen(),
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'Cancel',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// MFA disabled confirmation screen.
class MfaDisabledScreen extends StatelessWidget {
  const MfaDisabledScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SecurityAccountViewModel>();
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true, showBack: false),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Authenticator disabled', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'You can enable protection again at any time.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account protection changed', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'A security notification has been sent to your registered email.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Set up authenticator',
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const MfaManagementScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Back to Security Centre',
              variant: XfxButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Recovery code management screen.
class RecoveryCodeManagementScreen extends StatelessWidget {
  const RecoveryCodeManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final count = vm.overview?.unusedRecoveryCodesCount ?? 0;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recovery codes', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'One-time backup credentials for account recovery.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count ${count == 1 ? 'code' : 'codes'} remaining',
                    style: typography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    count > 0
                        ? 'Each code can only be used once'
                        : 'Generate a new set of backup codes',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Use a code only if you cannot access your authenticator. Store codes privately and offline.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxNavRow(
              title: 'View recovery codes',
              subtitle: 'Additional authentication required',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const RecoveryAuthenticationScreen(),
                  ),
                ),
              ),
            ),
            XfxNavRow(
              title: 'Generate a new set',
              subtitle: 'Invalidates all previous unused codes',
              showDivider: false,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const RegenerateCodesScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Verify to view codes',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const RecoveryAuthenticationScreen(),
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

/// Step-up verification before viewing/managing recovery codes.
class RecoveryAuthenticationScreen extends StatefulWidget {
  const RecoveryAuthenticationScreen({super.key});

  @override
  State<RecoveryAuthenticationScreen> createState() =>
      _RecoveryAuthenticationScreenState();
}

class _RecoveryAuthenticationScreenState
    extends State<RecoveryAuthenticationScreen> {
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
              Text('Verify your identity', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Recovery credentials are sensitive.',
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
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'View recovery codes',
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: const GeneratedRecoveryCodesScreen(),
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

/// Regenerate recovery codes screen.
class RegenerateCodesScreen extends StatefulWidget {
  const RegenerateCodesScreen({super.key});

  @override
  State<RegenerateCodesScreen> createState() => _RegenerateCodesScreenState();
}

class _RegenerateCodesScreenState extends State<RegenerateCodesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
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
              Text('Generate new recovery codes?', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'This replaces your current set of backup credentials.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Previous codes will stop working',
                      style: typography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Save the new codes securely. Each new code can only be used once.',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxPinInput(
                controller: _codeCtrl,
                length: 6,
                label: 'Authenticator code',
                validator: (v) => AppValidators.otp(v, length: 6),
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
                label: 'Generate new codes',
                isLoading: vm.isSubmitting,
                onPressed: () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final ok = await vm.regenerateRecoveryCodes();
                  if (ok && context.mounted) {
                    await Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const GeneratedRecoveryCodesScreen(),
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'Cancel',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Displays newly generated recovery codes returned by the server, or an honest
/// message if previously generated codes are not retrievable.
class GeneratedRecoveryCodesScreen extends StatelessWidget {
  const GeneratedRecoveryCodesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final codes = vm.latestRecoveryCodes;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recovery codes', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Store these one-time codes in a safe, offline location.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (codes == null || codes.isEmpty) ...[
              const XfxBanner(
                title: 'Codes are only shown once',
                message:
                    'For your security, existing recovery codes cannot be viewed after creation. Generate a new set if you no longer have them.',
                variant: XfxBannerVariant.neutral,
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Generate a new set',
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: vm,
                      child: const RegenerateCodesScreen(),
                    ),
                  ),
                ),
              ),
            ] else ...[
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final code in codes) ...[
                      SelectableText(code, style: typography.financialRow),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'Copy all codes',
                variant: XfxButtonVariant.secondary,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: codes.join('\n')));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Recovery codes copied.')),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'Done',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
