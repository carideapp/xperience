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
    final colors = context.colors;
    final typography = context.typography;
    final formattedCapital = AppFormatters.formatCurrency(
      investment.initialCapital,
      currency: investment.currency,
      decimalDigits: 0,
    );

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Upcoming maturity'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _MaturityHeroCard(
            eyebrow: '${investment.packageName} · ${investment.reference}',
            badgeLabel: 'Upcoming',
            badgeEmphasized: false,
            metricLabel: 'Initial capital',
            metricValue: formattedCapital,
            chipIcon: Icons.event_rounded,
            chipLabel:
                'Matures ${AppFormatters.formatDate(investment.maturityDate)}',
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
                        color: colors.accentTintSurface,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.schedule_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Your capital matures soon',
                        style: typography.sectionTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(
                  label: 'Investment',
                  value: investment.reference,
                ),
                XfxKeyValueRow(
                  label: 'Initial capital',
                  value: formattedCapital,
                ),
                XfxKeyValueRow(
                  label: 'Maturity date',
                  value: AppFormatters.formatDate(investment.maturityDate),
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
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
          const SizedBox(height: AppSpacing.xl),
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
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Maturity reached'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _MaturityHeroCard(
            eyebrow: '${investment.packageName} · ${investment.reference}',
            badgeLabel: 'Matured',
            badgeEmphasized: true,
            metricLabel: 'Eligible remaining capital',
            metricValue: AppFormatters.formatCurrency(
              investment.eligibleCapitalRemaining,
              currency: investment.currency,
              decimalDigits: 0,
            ),
            chipIcon: Icons.event_available_rounded,
            chipLabel:
                'Matured on ${AppFormatters.formatDate(investment.maturityDate)}',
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
                        color: colors.accentTintSurface,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.verified_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.success,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Your investment has matured',
                        style: typography.sectionTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(
                  label: 'Investment',
                  value: investment.reference,
                ),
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
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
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
          const SizedBox(height: AppSpacing.xl),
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
    final colors = context.colors;
    final typography = context.typography;
    final alreadyWithdrawn =
        (investment.initialCapital - investment.eligibleCapitalRemaining)
            .clamp(0.0, investment.initialCapital);

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Capital settlement'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _MaturityHeroCard(
            eyebrow: '${investment.packageName} · ${investment.reference}',
            badgeLabel: investment.canWithdrawCapital
                ? 'Eligible'
                : 'Settlement',
            badgeEmphasized: investment.canWithdrawCapital,
            metricLabel: 'Eligible remaining capital',
            metricValue: AppFormatters.formatCurrency(
              investment.eligibleCapitalRemaining,
              currency: investment.currency,
              decimalDigits: 0,
            ),
            chipIcon: Icons.event_available_rounded,
            chipLabel:
                'Matured ${AppFormatters.formatDate(investment.maturityDate)}',
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _SettlementMetricCard(
                  icon: Icons.savings_outlined,
                  label: 'Initial capital',
                  value: AppFormatters.formatCurrency(
                    investment.initialCapital,
                    currency: investment.currency,
                    decimalDigits: 0,
                  ),
                  accentColor: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _SettlementMetricCard(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Already withdrawn',
                  value: AppFormatters.formatCurrency(
                    alreadyWithdrawn,
                    currency: investment.currency,
                    decimalDigits: 0,
                  ),
                  accentColor: colors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Settlement breakdown', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                XfxKeyValueRow(
                  label: 'Investment',
                  value: investment.reference,
                ),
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
                  valueColor: colors.success,
                  showDivider: false,
                ),
              ],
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
            onPressed: investment.canWithdrawCapital &&
                    onWithdrawCapital != null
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
          const SizedBox(height: AppSpacing.xl),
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
    final colors = context.colors;
    final typography = context.typography;
    final sub = vm.activeSubscription;
    final canReinvest = vm.hasActiveSubscription;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(title: 'Reinvest'),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _MaturityHeroCard(
            eyebrow: '${investment.packageName} · ${investment.reference}',
            badgeLabel: canReinvest ? 'Active' : 'Inactive',
            badgeEmphasized: canReinvest,
            metricLabel: 'Eligible matured capital',
            metricValue: AppFormatters.formatCurrency(
              investment.eligibleCapitalRemaining,
              currency: investment.currency,
              decimalDigits: 0,
            ),
            chipIcon: canReinvest
                ? Icons.verified_user_outlined
                : Icons.info_outline_rounded,
            chipLabel: sub != null && sub.isActive
                ? '${sub.packageName} · ${sub.remainingFullMonths} ${sub.remainingFullMonths == 1 ? 'month' : 'months'} left'
                : 'Subscription expired or inactive',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Start a new investment', style: typography.sectionTitle),
                const SizedBox(height: AppSpacing.sm),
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
                  showDivider: false,
                ),
              ],
            ),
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
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _MaturityHeroCard extends StatelessWidget {
  const _MaturityHeroCard({
    required this.eyebrow,
    required this.badgeLabel,
    required this.badgeEmphasized,
    required this.metricLabel,
    required this.metricValue,
    required this.chipIcon,
    required this.chipLabel,
  });

  final String eyebrow;
  final String badgeLabel;
  final bool badgeEmphasized;
  final String metricLabel;
  final String metricValue;
  final IconData chipIcon;
  final String chipLabel;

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
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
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
                  width: AppSpacing.huge * 2.4,
                  height: AppSpacing.huge * 2.4,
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
                        child: Text(
                          eyebrow,
                          style: typography.captionStrong.copyWith(
                            color: colors.heroTextMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: badgeEmphasized
                              ? colors.heroAccent
                              : colors.heroSurface,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          badgeLabel,
                          style: typography.captionStrong.copyWith(
                            color: badgeEmphasized
                                ? colors.onHeroAccent
                                : colors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    metricLabel,
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      metricValue,
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          chipIcon,
                          size: AppSpacing.iconXs,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            chipLabel,
                            style: typography.captionStrong.copyWith(
                              color: colors.onPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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

class _SettlementMetricCard extends StatelessWidget {
  const _SettlementMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: colors.accentTintSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: AppSpacing.iconSm, color: accentColor),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: typography.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: typography.financialRow),
          ),
        ],
      ),
    );
  }
}
