import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';

/// Displays deposit details and receipt information with an emerald receipt
/// hero card and elevated breakdown card.
class DepositDetailsScreen extends StatelessWidget {
  const DepositDetailsScreen({
    super.key,
    required this.transaction,
    this.onBackToWallet,
  });

  final WalletTransaction transaction;
  final VoidCallback? onBackToWallet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final statusHeading = switch (transaction.status) {
      TransactionStatus.successful => 'Completed deposit',
      TransactionStatus.pending ||
      TransactionStatus.initiated => 'Pending deposit',
      TransactionStatus.failed => 'Failed deposit',
      TransactionStatus.cancelled => 'Cancelled deposit',
      TransactionStatus.reversed => 'Reversed deposit',
    };

    final (badgeBg, badgeFg) = switch (transaction.status) {
      TransactionStatus.successful => (colors.successSurface, colors.success),
      TransactionStatus.pending ||
      TransactionStatus.initiated ||
      TransactionStatus.reversed => (colors.warningSurface, colors.warning),
      TransactionStatus.failed ||
      TransactionStatus.cancelled => (colors.errorSurface, colors.error),
    };

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Deposit details'),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DepositReceiptHero(
              statusHeading: statusHeading,
              formattedAmount: AppFormatters.formatCurrency(
                transaction.amount,
                currency: transaction.currency,
              ),
              currencyCode: transaction.currency.code,
              statusLabel: WalletTransactionLabels.statusLabel(
                transaction.status,
              ),
              emphasizedStatus:
                  transaction.status == TransactionStatus.successful,
              dateText: AppFormatters.formatDateTime(transaction.createdAt),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: AppSpacing.iconBadgeSize,
                        height: AppSpacing.iconBadgeSize,
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: AppSpacing.iconSm,
                          color: badgeFg,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Receipt breakdown',
                              style: typography.cardTitle,
                            ),
                            Text(
                              '${transaction.currency.code} deposit record',
                              style: typography.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxKeyValueRow(
                    label: 'Reference',
                    value: transaction.reference,
                  ),
                  XfxKeyValueRow(
                    label: 'Currency',
                    value: transaction.currency.code,
                  ),
                  if (transaction.paymentProvider != null)
                    XfxKeyValueRow(
                      label: 'Payment provider',
                      value: transaction.paymentProvider!,
                    ),
                  if (transaction.paymentMethod != null)
                    XfxKeyValueRow(
                      label: 'Method',
                      value: WalletTransactionLabels.paymentMethodLabel(
                        transaction.paymentMethod!,
                      ),
                    ),
                  XfxKeyValueRow(
                    label: 'Date and time',
                    value: AppFormatters.formatDateTime(transaction.createdAt),
                  ),
                  Padding(
                    padding: AppSpacing.listItemPadding,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Status', style: typography.body),
                        ),
                        XfxStatusBadge(
                          label: WalletTransactionLabels.statusLabel(
                            transaction.status,
                          ),
                          tone: WalletTransactionLabels.statusTone(
                            transaction.status,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    color: colors.border,
                    height: AppSpacing.borderHairline,
                  ),
                  XfxKeyValueRow(
                    label: 'Receipt',
                    value: transaction.reference,
                    showDivider: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const XfxBanner(
              variant: XfxBannerVariant.neutral,
              message:
                  'Funds are credited only after payment provider confirmation.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Back to wallet',
              onPressed: onBackToWallet ??
                  () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}

class _DepositReceiptHero extends StatelessWidget {
  const _DepositReceiptHero({
    required this.statusHeading,
    required this.formattedAmount,
    required this.currencyCode,
    required this.statusLabel,
    required this.emphasizedStatus,
    required this.dateText,
  });

  final String statusHeading;
  final String formattedAmount;
  final String currencyCode;
  final String statusLabel;
  final bool emphasizedStatus;
  final String dateText;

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
            Positioned(
              left: -AppSpacing.huge,
              bottom: -AppSpacing.huge,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 2.2,
                  height: AppSpacing.huge * 2.2,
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
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: AppSpacing.iconBadgeSize,
                              height: AppSpacing.iconBadgeSize,
                              decoration: BoxDecoration(
                                color: colors.heroSurface,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                border: Border.all(
                                  color: colors.heroBorder,
                                  width: AppSpacing.borderHairline,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.arrow_downward_rounded,
                                size: AppSpacing.iconSm,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: Text(
                                statusHeading,
                                style: typography.cardTitle.copyWith(
                                  color: colors.onPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: emphasizedStatus
                              ? colors.heroAccent
                              : colors.heroSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: emphasizedStatus
                              ? null
                              : Border.all(
                                  color: colors.heroBorder,
                                  width: AppSpacing.borderHairline,
                                ),
                        ),
                        child: Text(
                          statusLabel,
                          style: typography.captionStrong.copyWith(
                            color: emphasizedStatus
                                ? colors.onHeroAccent
                                : colors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Deposit amount ($currencyCode)',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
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
                      dateText,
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
