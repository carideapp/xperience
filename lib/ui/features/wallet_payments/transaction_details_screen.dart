import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';

/// Displays full details for any [WalletTransaction] with an emerald receipt
/// hero card, elevated breakdown card, and investment deep-link where applicable.
class TransactionDetailsScreen extends StatelessWidget {
  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
    this.onViewInvestment,
  });

  final WalletTransaction transaction;
  final ValueChanged<String>? onViewInvestment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isAllocation =
        transaction.type == TransactionType.investmentAllocation;
    final isCredit = transaction.isCredit;
    final isSuccessfulCredit =
        isCredit && transaction.status == TransactionStatus.successful;

    final badgeStyle = _resolveBadgeStyle(colors, transaction);

    final hasRelated = transaction.relatedEntityLabel != null ||
        transaction.relatedEntityId != null;
    final hasProvider = transaction.paymentProvider != null;
    final hasMethod = transaction.paymentMethod != null;
    final hasDescription = transaction.description.isNotEmpty;
    final hasTrailingRows =
        hasRelated || hasProvider || hasMethod || hasDescription;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Transaction details'),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TransactionReceiptHero(
              icon: badgeStyle.icon,
              typeLabel: WalletTransactionLabels.typeLabel(transaction.type),
              signedAmount: WalletTransactionLabels.signedAmount(transaction),
              currencyCode: transaction.currency.code,
              highlightAmount: isSuccessfulCredit,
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
                          color: badgeStyle.background,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          badgeStyle.icon,
                          size: AppSpacing.iconSm,
                          color: badgeStyle.foreground,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Transaction breakdown',
                              style: typography.cardTitle,
                            ),
                            Text(
                              '${transaction.currency.code} ledger entry',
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
                    label: 'Type',
                    value: WalletTransactionLabels.typeLabel(transaction.type),
                  ),
                  XfxKeyValueRow(
                    label: 'Currency',
                    value: transaction.currency.code,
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
                  if (hasTrailingRows)
                    Divider(
                      color: colors.border,
                      height: AppSpacing.borderHairline,
                    ),
                  if (hasRelated)
                    XfxKeyValueRow(
                      label: isAllocation ? 'Investment' : 'Related record',
                      value: transaction.relatedEntityLabel ??
                          transaction.relatedEntityId!,
                      showDivider: hasProvider || hasMethod || hasDescription,
                    ),
                  if (hasProvider)
                    XfxKeyValueRow(
                      label: 'Payment provider',
                      value: transaction.paymentProvider!,
                      showDivider: hasMethod || hasDescription,
                    ),
                  if (hasMethod)
                    XfxKeyValueRow(
                      label: 'Method',
                      value: WalletTransactionLabels.paymentMethodLabel(
                        transaction.paymentMethod!,
                      ),
                      showDivider: hasDescription,
                    ),
                  if (hasDescription)
                    XfxKeyValueRow(
                      label: 'Description',
                      value: transaction.description,
                      showDivider: false,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (isAllocation) ...[
              XfxBanner(
                variant: XfxBannerVariant.neutral,
                message:
                    'Capital moved from available ${transaction.currency.code} '
                    'wallet balance to an active investment. This is not a '
                    'payment to a trading terminal.',
              ),
              if (transaction.relatedEntityId != null &&
                  onViewInvestment != null) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxButton(
                  label: 'View investment',
                  onPressed: () =>
                      onViewInvestment!(transaction.relatedEntityId!),
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  _TransactionDetailBadge _resolveBadgeStyle(
    AppSemanticColors colors,
    WalletTransaction tx,
  ) {
    final icon = switch (tx.type) {
      TransactionType.deposit => Icons.arrow_downward_rounded,
      TransactionType.profitWithdrawal ||
      TransactionType.capitalWithdrawal ||
      TransactionType.directReferralWithdrawal ||
      TransactionType.profitShareWithdrawal => Icons.arrow_upward_rounded,
      TransactionType.investmentAllocation => Icons.trending_up_rounded,
      TransactionType.investmentReturn => Icons.show_chart_rounded,
      TransactionType.investmentLoss => Icons.trending_down_rounded,
      TransactionType.subscriptionPayment => Icons.workspace_premium_outlined,
      TransactionType.depositReversal ||
      TransactionType.withdrawalReversal => Icons.replay_rounded,
      TransactionType.manualAdjustment => Icons.tune_rounded,
    };

    if (tx.status == TransactionStatus.failed ||
        tx.status == TransactionStatus.cancelled) {
      return _TransactionDetailBadge(
        icon: icon,
        background: colors.errorSurface,
        foreground: colors.error,
      );
    }

    if (tx.status == TransactionStatus.pending ||
        tx.status == TransactionStatus.initiated ||
        tx.status == TransactionStatus.reversed) {
      return _TransactionDetailBadge(
        icon: icon,
        background: colors.warningSurface,
        foreground: colors.warning,
      );
    }

    return switch (tx.type) {
      TransactionType.deposit ||
      TransactionType.investmentReturn ||
      TransactionType.withdrawalReversal => _TransactionDetailBadge(
          icon: icon,
          background: colors.successSurface,
          foreground: colors.success,
        ),
      TransactionType.investmentLoss ||
      TransactionType.depositReversal => _TransactionDetailBadge(
          icon: icon,
          background: colors.errorSurface,
          foreground: colors.error,
        ),
      TransactionType.profitWithdrawal ||
      TransactionType.capitalWithdrawal ||
      TransactionType.directReferralWithdrawal ||
      TransactionType.profitShareWithdrawal ||
      TransactionType.investmentAllocation ||
      TransactionType.subscriptionPayment ||
      TransactionType.manualAdjustment => _TransactionDetailBadge(
          icon: icon,
          background: colors.accentTintSurface,
          foreground: colors.primary,
        ),
    };
  }
}

class _TransactionDetailBadge {
  const _TransactionDetailBadge({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
}

class _TransactionReceiptHero extends StatelessWidget {
  const _TransactionReceiptHero({
    required this.icon,
    required this.typeLabel,
    required this.signedAmount,
    required this.currencyCode,
    required this.highlightAmount,
    required this.dateText,
  });

  final IconData icon;
  final String typeLabel;
  final String signedAmount;
  final String currencyCode;
  final bool highlightAmount;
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
                                icon,
                                size: AppSpacing.iconSm,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: Text(
                                typeLabel,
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
                          color: colors.heroAccent,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Text(
                          currencyCode,
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Transaction amount',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      signedAmount,
                      style: typography.financialHero.copyWith(
                        color: highlightAmount
                            ? colors.heroAccent
                            : colors.onPrimary,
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
