import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'investments_view_model.dart';

class InvestmentPerformanceHistoryScreen extends StatelessWidget {
  const InvestmentPerformanceHistoryScreen({
    super.key,
    required this.investment,
  });

  final InvestmentRecord investment;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final colors = context.colors;

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Daily performance'),
      body: StreamBuilder<List<PerformanceRecord>>(
        stream: vm.watchPerformanceForInvestment(investment.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const XfxStateView(
              kind: XfxStateKind.loading,
              message: 'Loading daily performance records...',
            );
          }

          if (snapshot.hasError) {
            return XfxStateView.fromException(
              AppException.from(snapshot.error!),
              onRetry: () => vm.refresh(),
            );
          }

          final records = (snapshot.data ?? const <PerformanceRecord>[])
              .toList()
            ..sort((a, b) => b.tradingDate.compareTo(a.tradingDate));

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const XfxBanner(
                variant: XfxBannerVariant.neutral,
                message:
                    'Platform-reported · Approved records only. Not live MT5 data.',
              ),
              const SizedBox(height: AppSpacing.md),
              if (records.isEmpty)
                const XfxStateView(
                  kind: XfxStateKind.empty,
                  title: 'No performance records yet',
                  message:
                      'Approved daily performance records for this investment will appear here once published.',
                )
              else
                ...records.map((rec) {
                  final impact = rec.investmentImpactAmount;
                  final impactText = impact == null
                      ? ''
                      : '${AppFormatters.formatCurrency(impact, currency: rec.currency ?? investment.currency, decimalDigits: 0, showPlusSign: true)} impact · ';
                  final statusLabel = rec.status.isEmpty
                      ? 'Approved'
                      : '${rec.status[0].toUpperCase()}${rec.status.substring(1)}';
                  final pctColor = rec.dailyPercentage >= 0
                      ? colors.success
                      : colors.error;

                  return XfxKeyValueRow(
                    label: AppFormatters.formatDate(rec.tradingDate),
                    subtitle: '$impactText$statusLabel',
                    value: AppFormatters.formatPercentage(rec.dailyPercentage),
                    valueColor: pctColor,
                  );
                }),
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: 'Investment details',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          );
        },
      ),
    );
  }
}
