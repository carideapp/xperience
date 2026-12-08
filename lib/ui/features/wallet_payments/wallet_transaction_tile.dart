import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';

/// Transaction ledger row with category-tinted icon badge, signed amount,
/// and status indicator matching the elevated fintech wallet design.
class WalletTransactionTile extends StatelessWidget {
  const WalletTransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
    this.showDivider = true,
    this.showCurrencyInSubtitle = false,
  });

  final WalletTransaction transaction;
  final VoidCallback onTap;
  final bool showDivider;
  final bool showCurrencyInSubtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final subtitleParts = <String>[
      AppFormatters.formatShortDate(transaction.createdAt),
      if (showCurrencyInSubtitle) transaction.currency.code,
      if (transaction.relatedEntityLabel != null &&
          transaction.relatedEntityLabel!.isNotEmpty)
        transaction.relatedEntityLabel!
      else
        WalletTransactionLabels.statusLabel(transaction.status),
    ];

    final amountColor = transaction.isCredit &&
            transaction.status == TransactionStatus.successful
        ? colors.success
        : colors.textPrimary;

    final badgeStyle = _resolveBadgeStyle(colors, transaction);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Padding(
              padding: AppSpacing.listItemPadding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: AppSpacing.iconBadgeSize,
                    height: AppSpacing.iconBadgeSize,
                    decoration: BoxDecoration(
                      color: badgeStyle.background,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
                          WalletTransactionLabels.typeLabel(transaction.type),
                          style: typography.bannerTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitleParts.join(' · '),
                          style: typography.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        WalletTransactionLabels.signedAmount(transaction),
                        style: typography.financialRow.copyWith(
                          color: amountColor,
                        ),
                        textAlign: TextAlign.end,
                      ),
                      if (transaction.status !=
                          TransactionStatus.successful) ...[
                        const SizedBox(height: AppSpacing.xs),
                        XfxStatusBadge(
                          label: WalletTransactionLabels.statusLabel(
                            transaction.status,
                          ),
                          tone: WalletTransactionLabels.statusTone(
                            transaction.status,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(color: colors.border, height: AppSpacing.borderHairline),
      ],
    );
  }

  _TransactionBadgeStyle _resolveBadgeStyle(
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
      return _TransactionBadgeStyle(
        icon: icon,
        background: colors.errorSurface,
        foreground: colors.error,
      );
    }

    if (tx.status == TransactionStatus.pending ||
        tx.status == TransactionStatus.initiated ||
        tx.status == TransactionStatus.reversed) {
      return _TransactionBadgeStyle(
        icon: icon,
        background: colors.warningSurface,
        foreground: colors.warning,
      );
    }

    return switch (tx.type) {
      TransactionType.deposit ||
      TransactionType.investmentReturn ||
      TransactionType.withdrawalReversal => _TransactionBadgeStyle(
          icon: icon,
          background: colors.successSurface,
          foreground: colors.success,
        ),
      TransactionType.investmentLoss ||
      TransactionType.depositReversal => _TransactionBadgeStyle(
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
      TransactionType.manualAdjustment => _TransactionBadgeStyle(
          icon: icon,
          background: colors.accentTintSurface,
          foreground: colors.primary,
        ),
    };
  }
}

class _TransactionBadgeStyle {
  const _TransactionBadgeStyle({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
}
