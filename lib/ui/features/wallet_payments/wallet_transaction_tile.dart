import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';

/// Hairline-divided transaction row matching the Figma Wallet & History lists.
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.listItemPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        WalletTransactionLabels.typeLabel(transaction.type),
                        style: typography.body,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitleParts.join(' · '),
                        style: typography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  WalletTransactionLabels.signedAmount(transaction),
                  style: typography.financialRow.copyWith(color: amountColor),
                  textAlign: TextAlign.end,
                ),
              ],
            ),
          ),
        ),
        if (showDivider) Divider(color: colors.border, height: AppSpacing.borderHairline),
      ],
    );
  }
}
