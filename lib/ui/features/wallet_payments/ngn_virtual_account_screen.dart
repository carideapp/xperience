import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_view_model.dart';

/// Dedicated NGN deposit screen powered by a user's personal static NGN
/// virtual account. Handles unconfigured/disabled, loading, error,
/// BVN-verified generation, and active account display states.
class NgnVirtualAccountScreen extends StatefulWidget {
  const NgnVirtualAccountScreen({
    super.key,
    required this.viewModel,
  });

  final WalletViewModel viewModel;

  @override
  State<NgnVirtualAccountScreen> createState() =>
      _NgnVirtualAccountScreenState();
}

class _NgnVirtualAccountScreenState extends State<NgnVirtualAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bvnController = TextEditingController();
  bool _hasSubmittedForm = false;
  bool _hasAttemptedGeneration = false;
  bool _copiedRecently = false;
  Timer? _copiedResetTimer;

  @override
  void dispose() {
    _copiedResetTimer?.cancel();
    _bvnController.clear();
    _bvnController.dispose();
    super.dispose();
  }

  String? _validateBvn(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Enter your 11-digit BVN to continue.';
    }
    if (!RegExp(r'^\d{11}$').hasMatch(trimmed)) {
      return 'BVN must be exactly 11 digits.';
    }
    return null;
  }

  Future<void> _onGenerate() async {
    setState(() {
      _hasSubmittedForm = true;
      _hasAttemptedGeneration = true;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bvn = _bvnController.text.trim();
    final account = await widget.viewModel.generateVirtualAccount(bvn: bvn);
    if (!mounted) return;
    if (account != null) {
      _bvnController.clear();
    }
  }

  Future<void> _copyAccountNumber(String accountNumber) async {
    await Clipboard.setData(ClipboardData(text: accountNumber));
    if (!mounted) return;
    _copiedResetTimer?.cancel();
    setState(() => _copiedRecently = true);
    _copiedResetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copiedRecently = false);
      }
    });
  }

  Future<void> _shareAccountDetails(VirtualAccount account) async {
    final details = [
      'XperienceFX NGN Virtual Account',
      'Bank Name: ${account.bankName}',
      'Account Name: ${account.accountName}',
      'Account Number: ${account.accountNumber}',
      'Currency: ${account.currency}',
    ].join('\n');

    await SharePlus.instance.share(ShareParams(text: details));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final va = vm.virtualAccount;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(title: 'Deposit NGN'),
          body: _buildBody(context, vm, va),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    WalletViewModel vm,
    VirtualAccount? va,
  ) {
    if (!vm.canUseNgnVirtualAccount) {
      final isUnconfigured = !vm.isPaymentProviderConfigured;
      return XfxStateView(
        kind: XfxStateKind.unavailable,
        title: isUnconfigured
            ? 'Payment service is not configured yet'
            : 'NGN funding unavailable',
        message: isUnconfigured
            ? 'NGN virtual account funding is currently unavailable because the payment service has not been configured yet.'
            : 'NGN virtual account funding is currently unavailable. Your existing NGN balance and transaction history remain accessible.',
      );
    }

    if (vm.isLoadingVirtualAccount && va == null) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        title: 'Loading your virtual account',
        message: 'Loading your virtual account',
      );
    }

    if (vm.virtualAccountError != null &&
        va == null &&
        !_hasAttemptedGeneration) {
      return XfxStateView.fromException(
        vm.virtualAccountError!,
        onRetry: vm.refresh,
      );
    }

    if (va != null && va.isActive) {
      return _buildActiveVirtualAccount(context, va);
    }

    return _buildGenerateForm(context, vm);
  }

  Widget _buildActiveVirtualAccount(
    BuildContext context,
    VirtualAccount account,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _VirtualAccountHeroCard(
            accountNumber: account.accountNumber,
            copiedRecently: _copiedRecently,
            onCopyTap: () => _copyAccountNumber(account.accountNumber),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account details', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                XfxKeyValueRow(
                  label: 'Bank name',
                  value: account.bankName,
                ),
                XfxKeyValueRow(
                  label: 'Account name',
                  value: account.accountName,
                ),
                XfxKeyValueRow(
                  label: 'Account number',
                  value: account.accountNumber,
                  subtitle: _copiedRecently ? 'Copied to clipboard' : 'Tap to copy',
                  valueColor: colors.primary,
                  onTap: () => _copyAccountNumber(account.accountNumber),
                ),
                XfxKeyValueRow(
                  label: 'Currency',
                  value: account.currency,
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const XfxBanner(
            variant: XfxBannerVariant.info,
            icon: Icons.info_outline_rounded,
            message:
                'Transfer any amount in NGN from your bank app to this dedicated account number and your XperienceFX NGN wallet will be credited automatically once confirmed.',
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: _copiedRecently ? 'Account number copied' : 'Copy account number',
            icon: _copiedRecently ? Icons.check_rounded : Icons.copy_rounded,
            variant: XfxButtonVariant.primary,
            onPressed: () => _copyAccountNumber(account.accountNumber),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Share account details',
            icon: Icons.share_outlined,
            variant: XfxButtonVariant.outline,
            onPressed: () => _shareAccountDetails(account),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildGenerateForm(BuildContext context, WalletViewModel vm) {
    final colors = context.colors;
    final typography = context.typography;

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Form(
        key: _formKey,
        autovalidateMode: _hasSubmittedForm
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AppSpacing.iconBadgeSize,
                    height: AppSpacing.iconBadgeSize,
                    decoration: BoxDecoration(
                      color: colors.accentTintSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.account_balance_outlined,
                      size: AppSpacing.iconSm,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Personal NGN Virtual Account',
                          style: typography.cardTitle,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Generate your permanent dedicated NUBAN account number to fund your NGN wallet instantly via bank transfer from any Nigerian bank.',
                          style: typography.bodyMuted,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Identity verification', style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Enter your 11-digit Bank Verification Number (BVN) to issue your dedicated NGN virtual account.',
                    style: typography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxTextField(
                    label: 'Bank Verification Number (BVN)',
                    hint: 'Enter your 11-digit BVN',
                    controller: _bvnController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    enabled: !vm.isGeneratingVirtualAccount,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(11),
                    ],
                    validator: _validateBvn,
                    onChanged: (_) => vm.clearVirtualAccountError(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const XfxBanner(
              variant: XfxBannerVariant.info,
              icon: Icons.verified_user_outlined,
              message:
                  'Your BVN is required by CBN regulations to issue a permanent NGN virtual account. It is verified securely and is never displayed or shared.',
            ),
            if (vm.virtualAccountError != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                variant: XfxBannerVariant.error,
                icon: Icons.error_outline_rounded,
                message: vm.virtualAccountError!.message,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Generate Virtual Account',
              variant: XfxButtonVariant.primary,
              isLoading: vm.isGeneratingVirtualAccount,
              expanded: true,
              onPressed: vm.isGeneratingVirtualAccount ? null : _onGenerate,
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}

class _VirtualAccountHeroCard extends StatelessWidget {
  const _VirtualAccountHeroCard({
    required this.accountNumber,
    required this.copiedRecently,
    required this.onCopyTap,
  });

  final String accountNumber;
  final bool copiedRecently;
  final VoidCallback onCopyTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: AppSpacing.cardShadowBlur,
            offset: const Offset(0, AppSpacing.cardShadowOffsetY),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        child: Stack(
          children: [
            Positioned(
              right: -AppSpacing.xxxl,
              top: -AppSpacing.xxxl,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 3.0,
                  height: AppSpacing.huge * 3.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Personal NGN Virtual Account',
                          style: typography.cardTitle.copyWith(
                            color: colors.onPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const XfxStatusBadge(
                        label: 'Active',
                        tone: XfxBadgeTone.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Account number',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            accountNumber,
                            style: typography.financialHero.copyWith(
                              color: colors.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Material(
                        color: colors.transparent,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        child: InkWell(
                          onTap: onCopyTap,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: colors.heroAccent,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusPill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  copiedRecently
                                      ? Icons.check_rounded
                                      : Icons.copy_rounded,
                                  size: AppSpacing.iconXs,
                                  color: colors.onHeroAccent,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  copiedRecently ? 'Copied' : 'Copy',
                                  style: typography.buttonCompact.copyWith(
                                    color: colors.onHeroAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Text(
                      copiedRecently
                          ? 'Account number copied to clipboard'
                          : 'Permanent dedicated NUBAN · Instant NGN credit',
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
