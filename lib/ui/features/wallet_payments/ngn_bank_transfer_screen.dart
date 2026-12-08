import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_view_model.dart';

/// Displays one-time dynamic NGN bank transfer instructions (no BVN required)
/// with exact amount, one-tap account number copy, share, and live verification.
class NgnBankTransferScreen extends StatefulWidget {
  const NgnBankTransferScreen({
    super.key,
    required this.viewModel,
    required this.instructions,
  });

  final WalletViewModel viewModel;
  final BankTransferInstructions instructions;

  @override
  State<NgnBankTransferScreen> createState() => _NgnBankTransferScreenState();
}

class _NgnBankTransferScreenState extends State<NgnBankTransferScreen> {
  bool _copiedRecently = false;
  bool _hasCheckedStatus = false;
  Timer? _copiedResetTimer;

  @override
  void dispose() {
    _copiedResetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyAccountNumber() async {
    await Clipboard.setData(
      ClipboardData(text: widget.instructions.accountNumber),
    );
    if (!mounted) return;
    _copiedResetTimer?.cancel();
    setState(() => _copiedRecently = true);
    _copiedResetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copiedRecently = false);
      }
    });
  }

  Future<void> _verifyTransfer() async {
    setState(() => _hasCheckedStatus = true);
    await widget.viewModel.verifyDeposit(widget.instructions.reference);
  }

  Future<void> _shareTransferDetails() async {
    final ins = widget.instructions;
    final currency = AppCurrency.fromCode(ins.currency);
    final formattedAmount = AppFormatters.formatCurrency(
      ins.amount,
      currency: currency,
    );
    final lines = <String>[
      'XperienceFX NGN Bank Transfer',
      'Exact Amount: $formattedAmount',
      'Bank Name: ${ins.bankName}',
      'Account Name: ${ins.accountName}',
      'Account Number: ${ins.accountNumber}',
      'Reference: ${ins.reference}',
      if (ins.expiresAt != null)
        'Expires: ${AppFormatters.formatDateTime(ins.expiresAt)}',
    ];
    await SharePlus.instance.share(ShareParams(text: lines.join('\n')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final ins = widget.instructions;
    final currency = AppCurrency.fromCode(ins.currency);
    final formattedAmount = AppFormatters.formatCurrency(
      ins.amount,
      currency: currency,
    );

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final stepState = vm.depositStepState;
        final isSucceeded = stepState == DepositStepState.succeeded;
        final isFailed = stepState == DepositStepState.failed;

        final (statusLabel, statusTone) = switch (stepState) {
          DepositStepState.succeeded => ('Successful', XfxBadgeTone.success),
          DepositStepState.failed => ('Failed', XfxBadgeTone.error),
          _ => ('Pending', XfxBadgeTone.warning),
        };

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(title: 'Bank transfer'),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BankTransferHeroCard(
                  formattedAmount: formattedAmount,
                  accountNumber: ins.accountNumber,
                  statusLabel: statusLabel,
                  statusTone: statusTone,
                  copiedRecently: _copiedRecently,
                  onCopyTap: _copyAccountNumber,
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Transfer details', style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xs),
                      XfxKeyValueRow(
                        label: 'Bank name',
                        value: ins.bankName,
                      ),
                      XfxKeyValueRow(
                        label: 'Account name',
                        value: ins.accountName,
                      ),
                      XfxKeyValueRow(
                        label: 'Account number',
                        value: ins.accountNumber,
                        subtitle: _copiedRecently
                            ? 'Copied to clipboard'
                            : 'Tap to copy',
                        valueColor: colors.primary,
                        onTap: _copyAccountNumber,
                      ),
                      XfxKeyValueRow(
                        label: 'Exact amount',
                        value: formattedAmount,
                      ),
                      XfxKeyValueRow(
                        label: 'Reference',
                        value: ins.reference,
                        showDivider: ins.expiresAt != null,
                      ),
                      if (ins.expiresAt != null)
                        XfxKeyValueRow(
                          label: 'Expires',
                          value: AppFormatters.formatDateTime(ins.expiresAt),
                          showDivider: false,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isSucceeded) ...[
                  const XfxBanner(
                    variant: XfxBannerVariant.success,
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Deposit confirmed',
                    message:
                        'Your transfer has been confirmed and your NGN wallet has been credited.',
                  ),
                ] else ...[
                  const XfxBanner(
                    variant: XfxBannerVariant.warning,
                    icon: Icons.schedule_rounded,
                    message:
                        'Transfer the exact amount to this one-time account before it expires. Your NGN wallet credits automatically once confirmed.',
                  ),
                ],
                if (vm.depositError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    icon: Icons.error_outline_rounded,
                    message: vm.depositError!.message,
                  ),
                ] else if (_hasCheckedStatus &&
                    !isSucceeded &&
                    !isFailed &&
                    !vm.isVerifyingDeposit) ...[
                  const SizedBox(height: AppSpacing.md),
                  const XfxBanner(
                    variant: XfxBannerVariant.info,
                    icon: Icons.info_outline_rounded,
                    message:
                        'Payment is still pending confirmation. If you have already transferred, please wait a moment and tap again.',
                  ),
                ] else if (isFailed) ...[
                  const SizedBox(height: AppSpacing.md),
                  const XfxBanner(
                    variant: XfxBannerVariant.error,
                    icon: Icons.error_outline_rounded,
                    message:
                        'This transfer could not be confirmed. Please verify with your bank or contact support with the reference above.',
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                if (isSucceeded)
                  XfxButton(
                    label: 'Done',
                    variant: XfxButtonVariant.primary,
                    onPressed: () => Navigator.of(context).pop(),
                  )
                else ...[
                  XfxButton(
                    label: 'I have made the transfer',
                    variant: XfxButtonVariant.primary,
                    isLoading: vm.isVerifyingDeposit,
                    onPressed: vm.isVerifyingDeposit ? null : _verifyTransfer,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxButton(
                    label: 'Share transfer details',
                    icon: Icons.share_outlined,
                    variant: XfxButtonVariant.outline,
                    onPressed: _shareTransferDetails,
                  ),
                ],
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BankTransferHeroCard extends StatelessWidget {
  const _BankTransferHeroCard({
    required this.formattedAmount,
    required this.accountNumber,
    required this.statusLabel,
    required this.statusTone,
    required this.copiedRecently,
    required this.onCopyTap,
  });

  final String formattedAmount;
  final String accountNumber;
  final String statusLabel;
  final XfxBadgeTone statusTone;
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
                          'Exact amount to transfer',
                          style: typography.bodyMuted.copyWith(
                            color: colors.heroTextMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      XfxStatusBadge(
                        label: statusLabel,
                        tone: statusTone,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formattedAmount,
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'One-time account number',
                    style: typography.caption.copyWith(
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
                            style: typography.sectionTitle.copyWith(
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
