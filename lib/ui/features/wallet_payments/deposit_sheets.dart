import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';
import 'wallet_view_model.dart';

enum NgnDepositOption {
  virtualAccount,
  bankTransfer,
}

/// Bottom sheet allowing the user to choose between a permanent personal NGN
/// virtual account (requires BVN once) and a one-time dynamic bank transfer
/// account (no BVN required). Card is intentionally excluded for NGN.
Future<NgnDepositOption?> showNgnDepositMethodSheet(
  BuildContext context, {
  required bool hasVirtualAccount,
}) {
  return showXfxBottomSheet<NgnDepositOption>(
    context: context,
    title: 'Choose NGN deposit method',
    subtitle: 'Select how you would like to fund your NGN wallet',
    child: _NgnDepositMethodSheetBody(hasVirtualAccount: hasVirtualAccount),
  );
}

class _NgnDepositMethodSheetBody extends StatelessWidget {
  const _NgnDepositMethodSheetBody({required this.hasVirtualAccount});

  final bool hasVirtualAccount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _NgnDepositOptionTile(
          icon: Icons.account_balance_outlined,
          title: 'Virtual Account',
          subtitle: hasVirtualAccount
              ? 'Transfer to your personal permanent NGN account anytime'
              : 'Generate a permanent personal NGN account (requires BVN)',
          onTap: () => Navigator.of(context).pop(NgnDepositOption.virtualAccount),
        ),
        Divider(color: colors.border, height: AppSpacing.borderHairline),
        _NgnDepositOptionTile(
          icon: Icons.swap_horiz_rounded,
          title: 'Bank Transfer',
          subtitle:
              'Get a one-time bank account for this deposit (no BVN required)',
          onTap: () => Navigator.of(context).pop(NgnDepositOption.bankTransfer),
        ),
        const SizedBox(height: AppSpacing.md),
        const XfxBanner(
          variant: XfxBannerVariant.neutral,
          message:
              'NGN wallet deposits are funded via bank transfer only. Your balance updates automatically once confirmed.',
        ),
      ],
    );
  }
}

class _NgnDepositOptionTile extends StatelessWidget {
  const _NgnDepositOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: AppSpacing.listItemPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                icon,
                size: AppSpacing.iconSm,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(subtitle, style: typography.caption),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.iconSm,
              color: colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet for selecting which currency wallet to fund.
/// Handles `USD deposit · unavailable` when USD funding is disabled
/// and `paymentProviderConfigured == false`.
Future<AppCurrency?> showDepositCurrencySheet({
  required BuildContext context,
  required WalletViewModel viewModel,
}) {
  return showXfxBottomSheet<AppCurrency>(
    context: context,
    title: 'Select currency',
    subtitle: 'Which wallet are you funding?',
    child: _DepositCurrencySheetBody(viewModel: viewModel),
  );
}

class _DepositCurrencySheetBody extends StatefulWidget {
  const _DepositCurrencySheetBody({required this.viewModel});

  final WalletViewModel viewModel;

  @override
  State<_DepositCurrencySheetBody> createState() =>
      _DepositCurrencySheetBodyState();
}

class _DepositCurrencySheetBodyState extends State<_DepositCurrencySheetBody> {
  late AppCurrency _selected = widget.viewModel.depositCurrency;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final colors = context.colors;
    final typography = context.typography;
    final summary = vm.summary;

    final ngnEnabled = vm.isCurrencyEnabled(AppCurrency.ngn);
    final usdEnabled = vm.isCurrencyEnabled(AppCurrency.usd);
    final providerConfigured = vm.isPaymentProviderConfigured;

    final selectedEnabled = _selected == AppCurrency.ngn
        ? ngnEnabled
        : usdEnabled;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!providerConfigured) ...[
          const XfxBanner(
            variant: XfxBannerVariant.warning,
            icon: Icons.info_outline_rounded,
            message: 'Payment service is not configured yet',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _CurrencyOptionRow(
          title: 'Nigerian naira',
          code: 'NGN',
          balanceLabel: summary == null
              ? 'Available balance unavailable'
              : 'Available balance ${AppFormatters.formatCurrency(summary.availableNgn, currency: AppCurrency.ngn)}',
          description:
              'Fund via your personal virtual account or one-time bank transfer',
          isSelected: _selected == AppCurrency.ngn,
          isEnabled: ngnEnabled,
          onTap: () => setState(() => _selected = AppCurrency.ngn),
        ),
        Divider(color: colors.border, height: AppSpacing.borderHairline),
        _CurrencyOptionRow(
          title: 'US dollar',
          code: 'USD',
          balanceLabel: summary == null
              ? 'Available balance unavailable'
              : 'Available balance ${AppFormatters.formatCurrency(summary.availableUsd, currency: AppCurrency.usd)}',
          isSelected: _selected == AppCurrency.usd,
          isEnabled: usdEnabled,
          onTap: () => setState(() => _selected = AppCurrency.usd),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_selected == AppCurrency.usd && !usdEnabled) ...[
          XfxBanner(
            variant: XfxBannerVariant.warning,
            icon: Icons.info_outline_rounded,
            title: 'USD funding is not enabled',
            message:
                'Your ${AppFormatters.formatCurrency(summary?.availableUsd, currency: AppCurrency.usd)} USD balance remains accessible. Only payment methods enabled by the provider may be shown.',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (ngnEnabled && providerConfigured)
            XfxButton(
              label: 'Switch to NGN',
              onPressed: () => setState(() => _selected = AppCurrency.ngn),
            )
          else
            XfxButton(
              label: 'Close',
              variant: XfxButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
        ] else ...[
          XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                'Currency balances are kept separate. Only payment methods enabled for your selected currency will appear.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Continue with ${_selected.code}',
            onPressed: providerConfigured && selectedEnabled
                ? () => Navigator.of(context).pop(_selected)
                : null,
          ),
        ],
        SizedBox(height: AppSpacing.xs),
        Text('', style: typography.caption),
      ],
    );
  }
}

class _CurrencyOptionRow extends StatelessWidget {
  const _CurrencyOptionRow({
    required this.title,
    required this.code,
    required this.balanceLabel,
    this.description,
    required this.isSelected,
    required this.isEnabled,
    required this.onTap,
  });

  final String title;
  final String code;
  final String balanceLabel;
  final String? description;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: AppSpacing.listItemPadding,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(balanceLabel, style: typography.caption),
                  if (description != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      description!,
                      style: typography.caption.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (!isEnabled)
              const XfxStatusBadge(
                label: 'Unavailable',
                tone: XfxBadgeTone.neutral,
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    code,
                    style: typography.financialRow.copyWith(
                      color: isSelected ? colors.primary : colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    size: AppSpacing.iconSm,
                    color: isSelected ? colors.primary : colors.textSecondary,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet for choosing an enabled payment method from [PlatformConfig].
Future<String?> showDepositPaymentMethodSheet({
  required BuildContext context,
  required WalletViewModel viewModel,
}) {
  return showXfxBottomSheet<String>(
    context: context,
    title: 'Payment method',
    subtitle: 'Choose how to pay',
    child: _PaymentMethodSheetBody(viewModel: viewModel),
  );
}

class _PaymentMethodSheetBody extends StatefulWidget {
  const _PaymentMethodSheetBody({required this.viewModel});

  final WalletViewModel viewModel;

  @override
  State<_PaymentMethodSheetBody> createState() =>
      _PaymentMethodSheetBodyState();
}

class _PaymentMethodSheetBodyState extends State<_PaymentMethodSheetBody> {
  late String? _selected =
      widget.viewModel.selectedPaymentMethod ??
      (widget.viewModel.enabledPaymentMethods.isNotEmpty
          ? widget.viewModel.enabledPaymentMethods.first
          : null);

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final colors = context.colors;
    final typography = context.typography;

    if (vm.depositCurrency == AppCurrency.ngn) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const XfxBanner(
            variant: XfxBannerVariant.info,
            icon: Icons.account_balance_outlined,
            message:
                'NGN deposits are funded directly via your personal NGN virtual account.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Close',
            variant: XfxButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    final methods = vm.enabledPaymentMethods;
    final configured = vm.isPaymentProviderConfigured && methods.isNotEmpty;

    if (!configured) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const XfxBanner(
            variant: XfxBannerVariant.warning,
            icon: Icons.info_outline_rounded,
            message: 'Payment service is not configured yet',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Close',
            variant: XfxButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < methods.length; i++) ...[
          InkWell(
            onTap: () => setState(() => _selected = methods[i]),
            child: Padding(
              padding: AppSpacing.listItemPadding,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          WalletTransactionLabels.paymentMethodLabel(
                            methods[i],
                          ),
                          style: typography.cardTitle,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Enabled provider method · ${vm.depositCurrency.code}',
                          style: typography.caption,
                        ),
                      ],
                    ),
                  ),
                  if (_selected == methods[i])
                    Text(
                      'Selected',
                      style: typography.buttonCompact.copyWith(
                        color: colors.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (i < methods.length - 1)
            Divider(color: colors.border, height: AppSpacing.borderHairline),
        ],
        const SizedBox(height: AppSpacing.lg),
        const XfxBanner(
          variant: XfxBannerVariant.neutral,
          message:
              'Only payment methods enabled by the payment provider for your selected currency are shown.',
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Review deposit',
          onPressed: _selected != null
              ? () => Navigator.of(context).pop(_selected)
              : null,
        ),
      ],
    );
  }
}
