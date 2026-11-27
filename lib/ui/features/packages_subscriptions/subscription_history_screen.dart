import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'active_subscription_screen.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';

/// Displays past and current subscription payment records (`Subscription history`).
class SubscriptionHistoryScreen extends StatelessWidget {
  const SubscriptionHistoryScreen({
    super.key,
    required this.viewModel,
    this.onReturnHome,
    this.onCreateInvestment,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final VoidCallback? onReturnHome;
  final VoidCallback? onCreateInvestment;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final history = viewModel.history;

        return XfxScaffold(
          appBar: const XfxAppBar(title: 'Subscription history'),
          body: viewModel.isLoadingHistory && history.isEmpty
              ? const XfxStateView(
                  kind: XfxStateKind.loading,
                  message: 'Loading subscription history...',
                )
              : history.isEmpty
                  ? XfxStateView(
                      kind: XfxStateKind.empty,
                      title: 'No subscription history',
                      message:
                          'Your completed and pending subscription records will appear here.',
                      actionLabel: 'Current subscription',
                      onAction: () => _openCurrentSubscription(context),
                    )
                  : ListView(
                      padding: AppSpacing.screenPadding,
                      children: [
                        ...List.generate(history.length, (index) {
                          final record = history[index];
                          final refSuffix = record.paymentReference != null &&
                                  record.paymentReference!.isNotEmpty
                              ? ' · ${record.paymentReference}'
                              : '';
                          final subtitle =
                              '${record.packageName} · ${PackageDisplayFormatters.statusLabel(record.status)}$refSuffix';

                          return XfxKeyValueRow(
                            label: AppFormatters.formatDate(record.startDate),
                            subtitle: subtitle,
                            value: AppFormatters.formatCurrency(
                              record.pricePaid,
                              currency: record.currency,
                              decimalDigits: 0,
                            ),
                            showDivider: index < history.length - 1,
                          );
                        }),
                        const SizedBox(height: AppSpacing.lg),
                        XfxButton(
                          label: 'Current subscription',
                          variant: XfxButtonVariant.secondary,
                          onPressed: () => _openCurrentSubscription(context),
                        ),
                      ],
                    ),
        );
      },
    );
  }

  void _openCurrentSubscription(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ActiveSubscriptionScreen(
          viewModel: viewModel,
          onReturnHome: onReturnHome,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }
}
