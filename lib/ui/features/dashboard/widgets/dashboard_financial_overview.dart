import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/models.dart';

/// Subscription status summary + financial equity/capital/wallet overview
/// matching `Home.png` and `Home · investment allocated.png`.
class DashboardFinancialOverview extends StatelessWidget {
  const DashboardFinancialOverview({
    super.key,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
    required this.activeSubscription,
    required this.hasActiveSubscription,
    required this.isSubscriptionExpired,
    required this.currentEquity,
    required this.reportedProfitLoss,
    required this.investmentCapital,
    required this.availableWallet,
    this.onRenewTap,
    this.onExplorePackagesTap,
    this.onDepositTap,
    this.onInvestTap,
    this.onWithdrawTap,
  });

  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final SubscriptionRecord? activeSubscription;
  final bool hasActiveSubscription;
  final bool isSubscriptionExpired;
  final double? currentEquity;
  final double? reportedProfitLoss;
  final double? investmentCapital;
  final double? availableWallet;
  final VoidCallback? onRenewTap;
  final VoidCallback? onExplorePackagesTap;
  final VoidCallback? onDepositTap;
  final VoidCallback? onInvestTap;
  final VoidCallback? onWithdrawTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SubscriptionSummaryRow(
          activeSubscription: activeSubscription,
          hasActiveSubscription: hasActiveSubscription,
          isSubscriptionExpired: isSubscriptionExpired,
          onRenewTap: onRenewTap,
          onExplorePackagesTap: onExplorePackagesTap,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Current investment equity',
              style: typography.bodyMuted,
            ),
            SizedBox(
              width: AppSpacing.huge * 2 + AppSpacing.md,
              child: XfxSegmentedTabs<AppCurrency>(
                items: AppCurrency.values,
                selected: selectedCurrency,
                labelBuilder: (c) => c.code,
                onChanged: onCurrencyChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppFormatters.formatCurrency(
            currentEquity,
            currency: selectedCurrency,
          ),
          style: typography.financialHero,
        ),
        const SizedBox(height: AppSpacing.xs),
        _ReportedProfitLossLine(
          reportedProfitLoss: reportedProfitLoss,
          currency: selectedCurrency,
        ),
        const SizedBox(height: AppSpacing.md),
        Divider(color: colors.border, height: AppSpacing.borderHairline),
        XfxKeyValueRow(
          label: 'Investment capital',
          value: AppFormatters.formatCurrency(
            investmentCapital,
            currency: selectedCurrency,
          ),
        ),
        XfxKeyValueRow(
          label: 'Available wallet',
          subtitle: 'Not invested',
          value: AppFormatters.formatCurrency(
            availableWallet,
            currency: selectedCurrency,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: XfxButton(
                label: 'Deposit',
                onPressed: onDepositTap,
                compact: true,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: XfxButton(
                label: 'Invest',
                onPressed: onInvestTap,
                compact: true,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: XfxButton(
                label: 'Withdraw',
                onPressed: onWithdrawTap,
                variant: XfxButtonVariant.secondary,
                compact: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SubscriptionSummaryRow extends StatelessWidget {
  const _SubscriptionSummaryRow({
    required this.activeSubscription,
    required this.hasActiveSubscription,
    required this.isSubscriptionExpired,
    this.onRenewTap,
    this.onExplorePackagesTap,
  });

  final SubscriptionRecord? activeSubscription;
  final bool hasActiveSubscription;
  final bool isSubscriptionExpired;
  final VoidCallback? onRenewTap;
  final VoidCallback? onExplorePackagesTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (activeSubscription == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'No active subscription',
                style: typography.cardTitle.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              XfxLinkAction(
                label: 'Subscribe',
                onTap: onExplorePackagesTap,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Choose a package to unlock new investment allocations.',
            style: typography.bodyMuted,
          ),
        ],
      );
    }

    final sub = activeSubscription!;
    final statusLabel = hasActiveSubscription
        ? (sub.status == SubscriptionStatus.expiringSoon
            ? 'Expiring soon'
            : 'Active')
        : isSubscriptionExpired
            ? 'Expired'
            : 'Pending';

    final statusColor = hasActiveSubscription
        ? colors.primary
        : isSubscriptionExpired
            ? colors.error
            : colors.warning;

    final months = sub.remainingFullMonths;
    final remainingLabel = !hasActiveSubscription
        ? 'Expired on ${AppFormatters.formatDate(sub.expiryDate)}'
        : months > 0
            ? 'Expires ${AppFormatters.formatDate(sub.expiryDate)} · '
                '$months ${months == 1 ? 'month' : 'months'} remaining'
            : 'Expires ${AppFormatters.formatDate(sub.expiryDate)} · '
                '${sub.remainingDays} ${sub.remainingDays == 1 ? 'day' : 'days'} remaining';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${sub.packageName} · $statusLabel',
                style: typography.cardTitle.copyWith(color: statusColor),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            XfxLinkAction(
              label: 'Renew',
              onTap: onRenewTap,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(remainingLabel, style: typography.bodyMuted),
      ],
    );
  }
}

class _ReportedProfitLossLine extends StatelessWidget {
  const _ReportedProfitLossLine({
    required this.reportedProfitLoss,
    required this.currency,
  });

  final double? reportedProfitLoss;
  final AppCurrency currency;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (reportedProfitLoss == null) {
      return Text(
        'Reported P&L unavailable · Not guaranteed',
        style: typography.bodyMuted,
      );
    }

    final value = reportedProfitLoss!;
    final color = value > 0
        ? colors.success
        : value < 0
            ? colors.error
            : colors.textSecondary;

    final formatted = AppFormatters.formatCurrency(
      value,
      currency: currency,
      showPlusSign: true,
    );

    return Text(
      '$formatted reported P&L · Not guaranteed',
      style: typography.bodyMuted.copyWith(color: color),
    );
  }
}
