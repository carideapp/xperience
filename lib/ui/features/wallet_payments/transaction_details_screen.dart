import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';

/// Displays full details for any [WalletTransaction], including
/// investment allocation transactions with a link to view the investment.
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
    final amountColor =
        isCredit && transaction.status == TransactionStatus.successful
            ? colors.success
            : colors.textPrimary;

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Transaction details'),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              WalletTransactionLabels.typeLabel(transaction.type),
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              WalletTransactionLabels.signedAmount(transaction),
              style: typography.financialHero.copyWith(color: amountColor),
            ),
            const SizedBox(height: AppSpacing.xl),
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
                    label:
                        WalletTransactionLabels.statusLabel(transaction.status),
                    tone: WalletTransactionLabels.statusTone(transaction.status),
                  ),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),
            if (transaction.relatedEntityLabel != null ||
                transaction.relatedEntityId != null)
              XfxKeyValueRow(
                label: isAllocation ? 'Investment' : 'Related record',
                value: transaction.relatedEntityLabel ??
                    transaction.relatedEntityId!,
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
            if (transaction.description.isNotEmpty)
              XfxKeyValueRow(
                label: 'Description',
                value: transaction.description,
                showDivider: false,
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
          ],
        ),
      ),
    );
  }
}
