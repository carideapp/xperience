import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'security_account_viewmodel.dart';

/// Passkeys management screen.
class PasskeysScreen extends StatelessWidget {
  const PasskeysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SecurityAccountViewModel>();
    final typography = context.typography;
    final passkeyCount = vm.overview?.passkeyCount ?? 0;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Manage passkeys', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Use device authentication for secure sign-in.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (passkeyCount == 0)
              const XfxStateView(
                kind: XfxStateKind.empty,
                title: 'No passkeys saved',
                message:
                    'Add a passkey to sign in with Face ID, Touch ID, or your device screen lock.',
                compact: true,
              )
            else ...[
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$passkeyCount saved ${passkeyCount == 1 ? 'passkey' : 'passkeys'}',
                      style: typography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Registered for passwordless sign-in on your account',
                      style: typography.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxNavRow(
                title: 'Remove passkey',
                subtitle: 'Requires additional verification',
                showDivider: false,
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
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Your biometric data never leaves your device.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Add passkey',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const AddPasskeyScreen(),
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

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add a passkey', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Save a new passkey with your device or password manager.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Protected by your device', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Confirm with Face ID, Touch ID or your device screen lock.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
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
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true, showBack: false),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Passkey added', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your new passkey is ready for sign-in.',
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
                      Text(
                        'Device authentication enabled',
                        style: typography.cardTitle,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'You can manage or remove this passkey from Security Centre.',
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to passkeys',
              onPressed: () => Navigator.of(context).pop(),
            ),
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
              Text('Remove this passkey?', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Verify this security change.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saved passkey', style: typography.cardTitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Make sure another sign-in method is available before removal.',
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
            ],
          ),
        ),
      ),
    );
  }
}
