import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';
import 'security_centre_screen.dart';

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
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: overview == null
            ? const XfxCard(
                elevated: true,
                padding: EdgeInsets.all(AppSpacing.xl),
                child: XfxStateView(
                  kind: XfxStateKind.unavailable,
                  title: 'MFA status unavailable',
                  message: 'Unable to load authenticator settings.',
                ),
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
        const SecurityHeroCard(
          icon: Icons.verified_user_outlined,
          title: 'Authenticator MFA',
          subtitle:
              'Your account has an additional sign-in protection layer.',
          statusLabel: 'Enabled',
          statusTone: XfxBadgeTone.success,
        ),
        const SizedBox(height: AppSpacing.lg),
        const SecurityInfoCard(
          icon: Icons.check_circle_outline_rounded,
          tone: SecurityBadgeTone.success,
          title: 'Authenticator enabled',
          body: 'Time-based six-digit verification is active',
        ),
        const SizedBox(height: AppSpacing.lg),
        SecuritySectionGroup(
          title: 'Verification options',
          items: [
            const SecurityMenuItem(
              icon: Icons.phonelink_lock_outlined,
              tone: SecurityBadgeTone.success,
              title: 'Verify with an authenticator',
              subtitle: 'Time-based six-digit codes',
              showChevron: false,
            ),
            SecurityMenuItem(
              icon: Icons.key_outlined,
              title: 'Recovery codes',
              subtitle:
                  '${overview.unusedRecoveryCodesCount} unused backup credentials',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const RecoveryCodeManagementScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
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
        const SizedBox(height: AppSpacing.lg),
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
          SecurityHeroCard(
            icon: Icons.verified_user_outlined,
            title: 'Set up authenticator',
            subtitle:
                'Protect sign-ins and sensitive account changes with a six-digit authenticator code.',
            statusLabel: secret == null ? 'Not enabled' : 'Setup in progress',
            statusTone: XfxBadgeTone.warning,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (secret == null) ...[
            const SecurityInfoCard(
              icon: Icons.shield_outlined,
              tone: SecurityBadgeTone.warning,
              title: 'Authenticator not enabled',
              body:
                  'Generate a setup key to link an authenticator app such as Google Authenticator or 1Password.',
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
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SecurityIconBadge(
                    icon: Icons.key_outlined,
                    tone: SecurityBadgeTone.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Setup key', style: typography.cardTitle),
                        const SizedBox(height: AppSpacing.xs),
                        SelectableText(secret, style: typography.financialRow),
                        const SizedBox(height: AppSpacing.sm),
                        XfxLinkAction(
                          label: _copiedSecret
                              ? 'Copied to clipboard'
                              : 'Copy setup key',
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: secret));
                            setState(() => _copiedSecret = true);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: XfxPinInput(
                controller: _codeCtrl,
                length: 6,
                label: 'Authenticator code',
                validator: (v) => AppValidators.otp(v, length: 6),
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
          const SizedBox(height: AppSpacing.lg),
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
                icon: Icons.gpp_maybe_outlined,
                title: 'Confirm MFA change',
                subtitle: 'Verify before disabling your authenticator.',
                statusLabel: 'Verification',
                statusTone: XfxBadgeTone.warning,
              ),
              const SizedBox(height: AppSpacing.lg),
              const SecurityInfoCard(
                icon: Icons.warning_amber_rounded,
                tone: SecurityBadgeTone.warning,
                title: 'Reduced account protection',
                body:
                    'You\'ll no longer be asked for an authenticator code at sign-in. Sensitive financial actions may still require verification.',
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
                      label: 'Current authenticator code',
                      validator: (v) => AppValidators.otp(v, length: 6),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxTextField(
                      label: 'Account password',
                      controller: _passwordCtrl,
                      obscureText: true,
                      validator: (v) => AppValidators.requiredField(
                        v,
                        label: 'Account password',
                      ),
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
              const SizedBox(height: AppSpacing.lg),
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
              icon: Icons.shield_outlined,
              title: 'Authenticator disabled',
              subtitle: 'You can enable protection again at any time.',
              statusLabel: 'Disabled',
              statusTone: XfxBadgeTone.warning,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecurityInfoCard(
              icon: Icons.notifications_active_outlined,
              tone: SecurityBadgeTone.warning,
              title: 'Account protection changed',
              body:
                  'A security notification has been sent to your registered email.',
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
            const SizedBox(height: AppSpacing.lg),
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
    final colors = context.colors;
    final count = vm.overview?.unusedRecoveryCodesCount ?? 0;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.key_outlined,
              title: 'Recovery codes',
              subtitle: 'One-time backup credentials for account recovery.',
              statusLabel: '$count ${count == 1 ? 'code' : 'codes'} left',
              statusTone:
                  count > 0 ? XfxBadgeTone.success : XfxBadgeTone.warning,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecurityInfoCard(
              icon: Icons.vpn_key_outlined,
              tone: count > 0
                  ? SecurityBadgeTone.primary
                  : SecurityBadgeTone.warning,
              title: '$count ${count == 1 ? 'code' : 'codes'} remaining',
              body: count > 0
                  ? 'Each code can only be used once'
                  : 'Generate a new set of backup codes',
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Use a code only if you cannot access your authenticator. Store codes privately and offline.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            SecuritySectionGroup(
              title: 'Manage recovery codes',
              items: [
                SecurityMenuItem(
                  icon: Icons.visibility_outlined,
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
                SecurityMenuItem(
                  icon: Icons.refresh_rounded,
                  tone: SecurityBadgeTone.warning,
                  title: 'Generate a new set',
                  subtitle: 'Invalidates all previous unused codes',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: const RegenerateCodesScreen(),
                      ),
                    ),
                  ),
                ),
              ],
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
            const SizedBox(height: AppSpacing.lg),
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
                icon: Icons.verified_user_outlined,
                title: 'Verify your identity',
                subtitle: 'Recovery credentials are sensitive.',
                statusLabel: 'Step-up auth',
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
              const SizedBox(height: AppSpacing.lg),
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
                icon: Icons.refresh_rounded,
                title: 'Generate new recovery codes?',
                subtitle: 'This replaces your current set of backup credentials.',
                statusLabel: 'Replaces codes',
                statusTone: XfxBadgeTone.warning,
              ),
              const SizedBox(height: AppSpacing.lg),
              const SecurityInfoCard(
                icon: Icons.warning_amber_rounded,
                tone: SecurityBadgeTone.warning,
                title: 'Previous codes will stop working',
                body:
                    'Save the new codes securely. Each new code can only be used once.',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: XfxPinInput(
                  controller: _codeCtrl,
                  length: 6,
                  label: 'Authenticator code',
                  validator: (v) => AppValidators.otp(v, length: 6),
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
              const SizedBox(height: AppSpacing.lg),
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
    final colors = context.colors;
    final codes = vm.latestRecoveryCodes;
    final hasCodes = codes != null && codes.isNotEmpty;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.key_outlined,
              title: 'Recovery codes',
              subtitle:
                  'Store these one-time codes in a safe, offline location.',
              statusLabel:
                  hasCodes ? '${codes.length} codes ready' : 'One-time view',
              statusTone:
                  hasCodes ? XfxBadgeTone.success : XfxBadgeTone.neutral,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (!hasCodes) ...[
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
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SecurityIconBadge(
                          icon: Icons.vpn_key_outlined,
                          tone: SecurityBadgeTone.success,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'One-time backup codes',
                                style: typography.cardTitle,
                              ),
                              Text(
                                'Save offline — each code works once',
                                style: typography.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Divider(
                      color: colors.border,
                      height: AppSpacing.borderHairline,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final code in codes) ...[
                      SelectableText(code, style: typography.financialRow),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: 'Copy all codes',
                icon: Icons.copy_rounded,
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
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
