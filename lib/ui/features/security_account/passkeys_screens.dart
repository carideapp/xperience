import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';
import 'security_centre_screen.dart';

/// Passkeys management screen.
class PasskeysScreen extends StatelessWidget {
  const PasskeysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final passkeyCount = vm.overview?.passkeyCount ?? 0;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecurityHeroCard(
              icon: Icons.fingerprint_rounded,
              title: 'Manage passkeys',
              subtitle: 'Use device authentication for secure sign-in.',
              statusLabel: passkeyCount == 0
                  ? 'No passkeys'
                  : '$passkeyCount saved',
              statusTone: passkeyCount > 0
                  ? XfxBadgeTone.success
                  : XfxBadgeTone.neutral,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (passkeyCount == 0)
              const XfxCard(
                elevated: true,
                padding: EdgeInsets.all(AppSpacing.lg),
                child: XfxStateView(
                  kind: XfxStateKind.empty,
                  title: 'No passkeys saved',
                  message:
                      'Add a passkey to sign in with Face ID, Touch ID, or your device screen lock.',
                  compact: true,
                ),
              )
            else ...[
              SecurityInfoCard(
                icon: Icons.verified_user_outlined,
                tone: SecurityBadgeTone.success,
                title:
                    '$passkeyCount saved ${passkeyCount == 1 ? 'passkey' : 'passkeys'}',
                body: 'Registered for passwordless sign-in on your account',
              ),
              const SizedBox(height: AppSpacing.lg),
              SecuritySectionGroup(
                title: 'Passkey actions',
                items: [
                  SecurityMenuItem(
                    icon: Icons.delete_outline_rounded,
                    tone: SecurityBadgeTone.error,
                    title: 'Remove passkey',
                    subtitle: 'Requires additional verification',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: const RemovePasskeyScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Your biometric data never leaves your device.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Add passkey',
              icon: Icons.add_rounded,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const AddPasskeyScreen(),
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

/// Add passkey screen.
class AddPasskeyScreen extends StatefulWidget {
  const AddPasskeyScreen({super.key});

  @override
  State<AddPasskeyScreen> createState() => _AddPasskeyScreenState();
}

class _AddPasskeyScreenState extends State<AddPasskeyScreen> {
  bool _unavailableNotice = false;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SecurityHeroCard(
              icon: Icons.fingerprint_rounded,
              title: 'Add a passkey',
              subtitle:
                  'Save a new passkey with your device or password manager.',
              statusLabel: 'Device auth',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecurityInfoCard(
              icon: Icons.phonelink_lock_outlined,
              tone: SecurityBadgeTone.primary,
              title: 'Protected by your device',
              body:
                  'Confirm with Face ID, Touch ID or your device screen lock.',
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Only save passkeys on devices or accounts you control.',
              style: typography.bodyMuted,
            ),
            if (_unavailableNotice) ...[
              const SizedBox(height: AppSpacing.md),
              const XfxBanner(
                title: 'Passkey registration unavailable',
                message:
                    'Server-side WebAuthn passkey registration is not yet configured for this account.',
                variant: XfxBannerVariant.warning,
              ),
            ],
            if (vm.actionError != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                message: vm.actionError!.message,
                variant: XfxBannerVariant.error,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Continue with device authentication',
              onPressed: () async {
                final ok = await vm.authenticateWithDeviceBiometrics(
                  reason: 'Verify your device to register a passkey.',
                );
                if (ok && mounted) {
                  setState(() => _unavailableNotice = true);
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
    );
  }
}

/// Passkey added confirmation screen.
class PasskeyAddedScreen extends StatelessWidget {
  const PasskeyAddedScreen({super.key});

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
              title: 'Passkey added',
              subtitle: 'Your new passkey is ready for sign-in.',
              statusLabel: 'Active',
              statusTone: XfxBadgeTone.success,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SecurityInfoCard(
              icon: Icons.fingerprint_rounded,
              tone: SecurityBadgeTone.success,
              title: 'Device authentication enabled',
              body:
                  'You can manage or remove this passkey from Security Centre.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to passkeys',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// Remove passkey confirmation screen.
class RemovePasskeyScreen extends StatefulWidget {
  const RemovePasskeyScreen({super.key});

  @override
  State<RemovePasskeyScreen> createState() => _RemovePasskeyScreenState();
}

class _RemovePasskeyScreenState extends State<RemovePasskeyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  bool _unavailableNotice = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                icon: Icons.delete_outline_rounded,
                title: 'Remove this passkey?',
                subtitle: 'Verify this security change.',
                statusLabel: 'Verification',
                statusTone: XfxBadgeTone.warning,
              ),
              const SizedBox(height: AppSpacing.lg),
              const SecurityInfoCard(
                icon: Icons.warning_amber_rounded,
                tone: SecurityBadgeTone.warning,
                title: 'Saved passkey',
                body:
                    'Make sure another sign-in method is available before removal.',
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
              if (_unavailableNotice) ...[
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  message:
                      'Passkey removal is not yet configured on the backend.',
                  variant: XfxBannerVariant.warning,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Verify and remove',
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  setState(() => _unavailableNotice = true);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              XfxButton(
                label: 'Keep passkey',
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
