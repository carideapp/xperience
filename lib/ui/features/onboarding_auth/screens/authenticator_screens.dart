import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../auth_security_setup_view_model.dart';
import '../widgets/auth_shared_widgets.dart';

/// Authenticator setup intro screen matching `Authenticator setup.png`.
class AuthenticatorSetupScreen extends StatelessWidget {
  const AuthenticatorSetupScreen({
    super.key,
    required this.securityViewModel,
    required this.onBeginSetup,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final VoidCallback onBeginSetup;
  final VoidCallback? onBack;

  Future<void> _startSetup(BuildContext context) async {
    securityViewModel.clearError();
    final ok = await securityViewModel.beginTotpEnrollment();
    if (ok && context.mounted) {
      onBeginSetup();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: securityViewModel,
      builder: (context, _) {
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
                  icon: Icons.security_rounded,
                  badgeLabel: 'Two-factor security',
                  emphasizedBadge: true,
                  title: 'Protect your account',
                  subtitle:
                      'Add a second layer of protection with time-based verification codes.',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (securityViewModel.error != null)
                  AuthErrorBanner(error: securityViewModel.error!),
                AuthActionListCard(
                  items: [
                    AuthActionRowItem(
                      icon: Icons.phonelink_lock_rounded,
                      title: '1. Open an authenticator app',
                      subtitle: 'Use a trusted app on your device',
                      showChevron: false,
                      onTap: () {},
                    ),
                    AuthActionRowItem(
                      icon: Icons.qr_code_scanner_rounded,
                      title: '2. Connect XperienceFx',
                      subtitle: 'Scan the code or enter a setup key',
                      showChevron: false,
                      onTap: () {},
                    ),
                    AuthActionRowItem(
                      icon: Icons.shield_outlined,
                      title: '3. Save recovery codes',
                      subtitle: 'One-time backup credentials',
                      showChevron: false,
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Set up authenticator',
                  isLoading: securityViewModel.isLoading,
                  onPressed: () => _startSetup(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Scan QR / connect authenticator screen matching `Scan QR code.png`.
class ScanQrCodeScreen extends StatelessWidget {
  const ScanQrCodeScreen({
    super.key,
    required this.securityViewModel,
    required this.onEnterKeyManually,
    required this.onAddedAccount,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final VoidCallback onEnterKeyManually;
  final VoidCallback onAddedAccount;
  final VoidCallback? onBack;

  Future<void> _openAuthenticatorApp(BuildContext context, String uri) async {
    final parsed = Uri.tryParse(uri);
    if (parsed == null) return;
    final launched = await launchUrl(parsed);
    if (!launched && context.mounted) {
      showAuthSnackBar(
        context,
        'No authenticator app detected. Use the manual setup key instead.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AnimatedBuilder(
      animation: securityViewModel,
      builder: (context, _) {
        final otpAuthUri = securityViewModel.totpOtpAuthUri;
        final secretKey = securityViewModel.totpSecretKey;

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
                  icon: Icons.qr_code_scanner_rounded,
                  badgeLabel: 'Authenticator app',
                  emphasizedBadge: true,
                  title: 'Connect your authenticator',
                  subtitle:
                      'Open your authenticator app, choose Add account and connect XperienceFx.',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (otpAuthUri == null || otpAuthUri.isEmpty)
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: XfxStateView(
                      kind: XfxStateKind.unavailable,
                      title: 'Setup credentials unavailable',
                      message:
                          'Unable to load authenticator enrollment details. Try again.',
                      actionLabel: 'Retry',
                      onAction: () => securityViewModel.beginTotpEnrollment(),
                      compact: true,
                    ),
                  )
                else
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const AuthIconBadge(icon: Icons.qr_code_2_rounded),
                            const SizedBox(width: AppSpacing.md),
                            Text('Setup QR code', style: typography.cardTitle),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusLg,
                              ),
                              border: Border.all(
                                color: colors.border,
                                width: AppSpacing.borderHairline,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.qr_code_2_rounded,
                                  size: AppSpacing.huge,
                                  color: colors.textPrimary,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                XfxButton(
                                  label: 'Open in authenticator app',
                                  variant: XfxButtonVariant.outline,
                                  compact: true,
                                  expanded: false,
                                  onPressed: () => _openAuthenticatorApp(
                                    context,
                                    otpAuthUri,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (secretKey != null && secretKey.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Account setup URI generated for your profile.',
                            style: typography.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                AuthActionListCard(
                  items: [
                    AuthActionRowItem(
                      icon: Icons.key_rounded,
                      title: 'Enter setup key manually',
                      subtitle: 'Use this if scanning isn’t available',
                      onTap: onEnterKeyManually,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'I’ve added the account',
                  onPressed: otpAuthUri != null && otpAuthUri.isNotEmpty
                      ? onAddedAccount
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Manual TOTP setup key screen matching `Manual setup key.png`.
class ManualSetupKeyScreen extends StatelessWidget {
  const ManualSetupKeyScreen({
    super.key,
    required this.securityViewModel,
    required this.accountEmail,
    required this.onContinueToVerification,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final String accountEmail;
  final VoidCallback onContinueToVerification;
  final VoidCallback? onBack;

  Future<void> _copyKey(BuildContext context, String key) async {
    await Clipboard.setData(ClipboardData(text: key));
    if (context.mounted) {
      showAuthSnackBar(context, 'Setup key copied to clipboard.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AnimatedBuilder(
      animation: securityViewModel,
      builder: (context, _) {
        final secretKey = securityViewModel.totpSecretKey;
        final accountLabel = accountEmail.trim().isEmpty
            ? 'XperienceFx'
            : 'XperienceFx · ${accountEmail.trim()}';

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
                  icon: Icons.key_rounded,
                  badgeLabel: 'Manual setup',
                  emphasizedBadge: true,
                  title: 'Enter a setup key',
                  subtitle: 'In your authenticator, add a time-based account.',
                ),
                const SizedBox(height: AppSpacing.lg),
                AuthInfoCard(
                  icon: Icons.person_outline_rounded,
                  title: 'Account',
                  body: accountLabel,
                ),
                const SizedBox(height: AppSpacing.md),
                if (secretKey == null || secretKey.isEmpty)
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: XfxStateView(
                      kind: XfxStateKind.unavailable,
                      title: 'Setup key unavailable',
                      message: 'Request a setup key to continue.',
                      actionLabel: 'Generate key',
                      onAction: () => securityViewModel.beginTotpEnrollment(),
                      compact: true,
                    ),
                  )
                else
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    onTap: () => _copyKey(context, secretKey),
                    child: Row(
                      children: [
                        const AuthIconBadge(icon: Icons.vpn_key_outlined),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Setup key', style: typography.cardTitle),
                              const SizedBox(height: AppSpacing.xs),
                              Text(secretKey, style: typography.financialRow),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          width: AppSpacing.iconBadgeSize,
                          height: AppSpacing.iconBadgeSize,
                          decoration: BoxDecoration(
                            color: colors.accentTintSurface,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.copy_rounded,
                            size: AppSpacing.iconSm,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: AppSpacing.iconXs,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Keep your setup key private and do not share it with anyone.',
                        style: typography.caption,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Continue to verification',
                  onPressed: secretKey != null && secretKey.isNotEmpty
                      ? onContinueToVerification
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Authenticator 6-digit confirmation screen matching `Authenticator code.png`.
class AuthenticatorCodeScreen extends StatefulWidget {
  const AuthenticatorCodeScreen({
    super.key,
    required this.securityViewModel,
    required this.onVerified,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final VoidCallback onVerified;
  final VoidCallback? onBack;

  @override
  State<AuthenticatorCodeScreen> createState() =>
      _AuthenticatorCodeScreenState();
}

class _AuthenticatorCodeScreenState extends State<AuthenticatorCodeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    widget.securityViewModel.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.securityViewModel.confirmTotpEnrollment(
      _codeCtrl.text,
    );
    if (ok && mounted) {
      widget.onVerified();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: widget.securityViewModel,
      builder: (context, _) {
        final vm = widget.securityViewModel;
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
                    icon: Icons.dialpad_rounded,
                    badgeLabel: 'Verify authenticator',
                    emphasizedBadge: true,
                    title: 'Confirm your authenticator',
                    subtitle: 'Enter the current six-digit code from your app.',
                    footer: AuthHeroPill(
                      icon: Icons.schedule_rounded,
                      label: 'Codes refresh every 30 seconds.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (vm.error != null) AuthErrorBanner(error: vm.error!),
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        XfxPinInput(
                          controller: _codeCtrl,
                          length: 6,
                          label: 'Authenticator code',
                          validator: (v) => AppValidators.otp(v, length: 6),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        XfxButton(
                          label: 'Verify authenticator',
                          isLoading: vm.isLoading,
                          onPressed: _verify,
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

/// Recovery codes display screen matching `Recovery codes.png`.
class RecoveryCodesScreen extends StatelessWidget {
  const RecoveryCodesScreen({
    super.key,
    required this.securityViewModel,
    required this.onCodesSaved,
    this.onDownloadCodes,
    this.onBack,
  });

  final AuthSecuritySetupViewModel securityViewModel;
  final VoidCallback onCodesSaved;
  final ValueChanged<List<String>>? onDownloadCodes;
  final VoidCallback? onBack;

  Future<void> _copyCodes(BuildContext context, List<String> codes) async {
    await Clipboard.setData(ClipboardData(text: codes.join('\n')));
    if (context.mounted) {
      showAuthSnackBar(context, 'Recovery codes copied to clipboard.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AnimatedBuilder(
      animation: securityViewModel,
      builder: (context, _) {
        final codes = securityViewModel.recoveryCodes;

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
                  icon: Icons.shield_outlined,
                  badgeLabel: 'Backup credentials',
                  emphasizedBadge: true,
                  title: 'Save your recovery codes',
                  subtitle:
                      'Each code can be used once if you lose access to your authenticator. Store them privately and offline.',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (codes.isEmpty)
                  const XfxCard(
                    elevated: true,
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: XfxStateView(
                      kind: XfxStateKind.empty,
                      title: 'No recovery codes available',
                      message:
                          'Complete authenticator verification to generate one-time backup codes.',
                      compact: true,
                    ),
                  )
                else ...[
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const AuthIconBadge(icon: Icons.key_rounded),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                'One-time backup credentials',
                                style: typography.cardTitle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: codes
                              .map(
                                (code) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd,
                                    ),
                                    border: Border.all(
                                      color: colors.border,
                                      width: AppSpacing.borderHairline,
                                    ),
                                  ),
                                  child: Text(
                                    code,
                                    style: typography.financialRow,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AuthActionListCard(
                    items: [
                      AuthActionRowItem(
                        icon: Icons.copy_rounded,
                        title: 'Copy codes',
                        subtitle: 'Keep them somewhere safe',
                        onTap: () => _copyCodes(context, codes),
                      ),
                      AuthActionRowItem(
                        icon: Icons.download_outlined,
                        title: 'Download codes',
                        subtitle: 'Store securely offline',
                        onTap: () {
                          if (onDownloadCodes != null) {
                            onDownloadCodes!(codes);
                          } else {
                            _copyCodes(context, codes);
                          }
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'I’ve saved my codes',
                  onPressed: codes.isEmpty ? null : onCodesSaved,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Recovery backup confirmation screen matching `Recovery confirmation.png`.
class RecoveryConfirmationScreen extends StatefulWidget {
  const RecoveryConfirmationScreen({
    super.key,
    required this.onFinishSetup,
    this.onBack,
  });

  final VoidCallback onFinishSetup;
  final VoidCallback? onBack;

  @override
  State<RecoveryConfirmationScreen> createState() =>
      _RecoveryConfirmationScreenState();
}

class _RecoveryConfirmationScreenState
    extends State<RecoveryConfirmationScreen> {
  bool _savedInSecurePlace = false;
  bool _understoodSingleUse = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final canFinish = _savedInSecurePlace && _understoodSingleUse;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        onBack: widget.onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthHeroHeader(
              icon: Icons.task_alt_rounded,
              badgeLabel: 'Final confirmation',
              emphasizedBadge: true,
              title: 'Confirm your backup',
              subtitle: 'Make sure you can safely recover your account.',
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthCheckboxRow(
                    value: _savedInSecurePlace,
                    onChanged: (v) => setState(() => _savedInSecurePlace = v),
                    label: 'I saved my one-time codes in a secure place.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Divider(
                    color: colors.border,
                    height: AppSpacing.borderHairline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AuthCheckboxRow(
                    value: _understoodSingleUse,
                    onChanged: (v) => setState(() => _understoodSingleUse = v),
                    label: 'I understand that each code works only once.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthInfoCard(
              icon: Icons.gpp_maybe_outlined,
              badgeBackground: colors.warningSurface,
              badgeIconColor: colors.warning,
              title: 'Never share a code',
              body:
                  'Support will never ask for your password, PIN or recovery codes.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Finish security setup',
              onPressed: canFinish ? widget.onFinishSetup : null,
            ),
          ],
        ),
      ),
    );
  }
}
