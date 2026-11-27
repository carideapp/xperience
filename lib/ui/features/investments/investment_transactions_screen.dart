import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'investments_view_model.dart';

class InvestmentTransactionsScreen extends StatelessWidget {
  const InvestmentTransactionsScreen({
    super.key,
    required this.investment,
  });

  final InvestmentRecord investment;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Investment transactions'),
      body: StreamBuilder<List<WalletTransaction>>(
        stream: vm.watchTransactionsForInvestment(investment.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading investment transactions...',
            );
          }

          if (snapshot.hasError) {
            return XfxStateView.fromException(
              AppException.from(snapshot.error!),
              onRetry: () => vm.refresh(),
            );
          }

          final txs = (snapshot.data ?? const <WalletTransaction>[]).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              if (txs.isEmpty)
                const XfxStateView(
                  kind: XfxStateKind.empty,
                  title: 'No transactions recorded',
                  message:
                      'Ledger entries linked to this investment will appear here.',
                )
              else
                ...txs.map((tx) {
                  final amountText = AppFormatters.formatCurrency(
                    tx.amount,
                    currency: tx.currency,
                    decimalDigits: 0,
                    showPlusSign: tx.isCredit,
                  );
                  return XfxKeyValueRow(
                    label: tx.description,
                    subtitle:
                        '${AppFormatters.formatDate(tx.createdAt)} · ${_statusLabel(tx.status)}',
                    value: amountText,
                    valueColor:
                        tx.isCredit ? colors.success : colors.textPrimary,
                  );
                }),
              const SizedBox(height: AppSpacing.lg),
              const XfxBanner(
                variant: XfxBannerVariant.neutral,
                message:
                    'Daily performance records and wallet ledger transactions have distinct references. Only settled amounts appear as available wallet funds.',
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: 'Back to investment',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          );
        },
      ),
    );
  }

  String _statusLabel(TransactionStatus status) {
    return switch (status) {
      TransactionStatus.initiated => 'Initiated',
      TransactionStatus.pending => 'Pending',
      TransactionStatus.successful => 'Completed',
      TransactionStatus.failed => 'Failed',
      TransactionStatus.cancelled => 'Cancelled',
      TransactionStatus.reversed => 'Reversed',
    };
  }
}
