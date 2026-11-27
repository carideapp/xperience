import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';

/// Displays deposit details and receipt information for a deposit transaction.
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

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Deposit details'),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(statusHeading, style: typography.bodyMuted),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppFormatters.formatCurrency(
                transaction.amount,
                currency: transaction.currency,
              ),
              style: typography.financialHero,
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxKeyValueRow(label: 'Reference', value: transaction.reference),
            XfxKeyValueRow(label: 'Currency', value: transaction.currency.code),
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
                  Expanded(child: Text('Status', style: typography.body)),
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
            Divider(color: colors.border, height: AppSpacing.borderHairline),
            XfxKeyValueRow(
              label: 'Receipt',
              value: transaction.reference,
              showDivider: false,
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
              onPressed:
                  onBackToWallet ??
                  () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
            ),
          ],
        ),
      ),
    );
  }
}
