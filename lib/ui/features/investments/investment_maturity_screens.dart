import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'create_investment_flow.dart';
import 'investments_view_model.dart';

class UpcomingMaturityScreen extends StatelessWidget {
  const UpcomingMaturityScreen({
    super.key,
    required this.investment,
  });

  final InvestmentRecord investment;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final formattedCapital = AppFormatters.formatCurrency(
      investment.initialCapital,
      currency: investment.currency,
      decimalDigits: 0,
    );

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Upcoming maturity'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Your capital matures soon', style: typography.sectionTitle),
          const SizedBox(height: AppSpacing.md),
          XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                '${investment.reference} · $formattedCapital initial capital. Maturity date: ${AppFormatters.formatDate(investment.maturityDate)}. Capital settlement and withdrawal eligibility will be shown after maturity.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'View investment',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'View investments',
            variant: XfxButtonVariant.secondary,
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      ),
    );
  }
}

class MaturityReachedScreen extends StatelessWidget {
  const MaturityReachedScreen({
    super.key,
    required this.investment,
    this.onWithdrawCapital,
    this.onNavigateToSubscription,
    this.onNavigateToWalletDeposit,
  });

  final InvestmentRecord investment;
  final VoidCallback? onWithdrawCapital;
  final VoidCallback? onNavigateToSubscription;
  final VoidCallback? onNavigateToWalletDeposit;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<InvestmentsViewModel>();
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Maturity reached'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Your investment has matured', style: typography.sectionTitle),
          const SizedBox(height: AppSpacing.md),
          XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                '${investment.reference} matured on ${AppFormatters.formatDate(investment.maturityDate)}. Review the capital settlement to see the eligible remaining amount before withdrawing or reinvesting.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Review settlement',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: CapitalSettlementScreen(
                      investment: investment,
                      onWithdrawCapital: onWithdrawCapital,
                      onNavigateToSubscription: onNavigateToSubscription,
                      onNavigateToWalletDeposit: onNavigateToWalletDeposit,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'View investments',
            variant: XfxButtonVariant.secondary,
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      ),
    );
  }
}

class CapitalSettlementScreen extends StatelessWidget {
  const CapitalSettlementScreen({
    super.key,
    required this.investment,
    this.onWithdrawCapital,
    this.onNavigateToSubscription,
    this.onNavigateToWalletDeposit,
  });

  final InvestmentRecord investment;
  final VoidCallback? onWithdrawCapital;
  final VoidCallback? onNavigateToSubscription;
  final VoidCallback? onNavigateToWalletDeposit;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final typography = context.typography;
    final alreadyWithdrawn =
        (investment.initialCapital - investment.eligibleCapitalRemaining)
            .clamp(0.0, investment.initialCapital);

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Capital settlement'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Eligible remaining capital', style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppFormatters.formatCurrency(
              investment.eligibleCapitalRemaining,
              currency: investment.currency,
              decimalDigits: 0,
            ),
            style: typography.financialHero,
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(label: 'Investment', value: investment.reference),
          XfxKeyValueRow(
            label: 'Initial capital',
            value: AppFormatters.formatCurrency(
              investment.initialCapital,
              currency: investment.currency,
              decimalDigits: 0,
            ),
          ),
          XfxKeyValueRow(
            label: 'Maturity date',
            value: AppFormatters.formatDate(investment.maturityDate),
          ),
          XfxKeyValueRow(
            label: 'Capital already withdrawn',
            value: AppFormatters.formatCurrency(
              alreadyWithdrawn,
              currency: investment.currency,
              decimalDigits: 0,
            ),
          ),
          XfxKeyValueRow(
            label: 'Available capital',
            value: AppFormatters.formatCurrency(
              investment.eligibleCapitalRemaining,
              currency: investment.currency,
              decimalDigits: 0,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                'Capital eligibility is calculated by the platform after settlement. Reported profit is shown and withdrawn separately.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Withdraw matured capital',
            onPressed: investment.canWithdrawCapital && onWithdrawCapital != null
                ? onWithdrawCapital
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'Reinvest eligible capital',
            variant: XfxButtonVariant.secondary,
            onPressed: investment.eligibleCapitalRemaining > 0
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: vm,
                          child: ReinvestScreen(
                            investment: investment,
                            onNavigateToSubscription: onNavigateToSubscription,
                            onNavigateToWalletDeposit:
                                onNavigateToWalletDeposit,
                          ),
                        ),
                      ),
                    );
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class ReinvestScreen extends StatelessWidget {
  const ReinvestScreen({
    super.key,
    required this.investment,
    this.onNavigateToSubscription,
    this.onNavigateToWalletDeposit,
  });

  final InvestmentRecord investment;
  final VoidCallback? onNavigateToSubscription;
  final VoidCallback? onNavigateToWalletDeposit;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final typography = context.typography;
    final sub = vm.activeSubscription;
    final canReinvest = vm.hasActiveSubscription;

    return XfxScaffold(
      appBar: const XfxAppBar(title: 'Reinvest'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Start a new investment', style: typography.sectionTitle),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Eligible matured capital',
            value: AppFormatters.formatCurrency(
              investment.eligibleCapitalRemaining,
              currency: investment.currency,
              decimalDigits: 0,
            ),
          ),
          XfxKeyValueRow(
            label: 'Subscription',
            value: sub != null && sub.isActive
                ? '${sub.packageName} · Active'
                : 'Expired or inactive',
          ),
          XfxKeyValueRow(
            label: 'Remaining validity',
            value: sub != null && sub.isActive
                ? '${sub.remainingFullMonths} ${sub.remainingFullMonths == 1 ? 'month' : 'months'}'
                : '0 months',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!canReinvest) ...[
            const XfxBanner(
              variant: XfxBannerVariant.warning,
              message:
                  'Your subscription has expired. Renew your subscription before creating a new investment. Eligible capital withdrawal remains available.',
            ),
            const SizedBox(height: AppSpacing.lg),
            if (onNavigateToSubscription != null)
              XfxButton(
                label: 'Review subscription',
                onPressed: onNavigateToSubscription,
              )
            else
              XfxButton(
                label: 'Back to settlement',
                variant: XfxButtonVariant.secondary,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
          ] else ...[
            const XfxBanner(
              variant: XfxBannerVariant.neutral,
              message:
                  'A new investment must comply with current package rules and remaining subscription validity. Review the new amount, duration and risk disclosure.',
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxButton(
              label: 'Review new investment',
              onPressed: () {
                vm.startCreateFlow(
                  prefillAmount: investment.eligibleCapitalRemaining,
                  currency: investment.currency,
                );
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: vm,
                      child: CreateInvestmentFlowScreen(
                        onNavigateToSubscription: onNavigateToSubscription,
                        onNavigateToWalletDeposit: onNavigateToWalletDeposit,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
