import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/models.dart';

/// Emerald hero balance card, quick-access tile card, and portfolio split
/// stat cards driven strictly by live backend financial data.
class DashboardFinancialOverview extends StatelessWidget {
  const DashboardFinancialOverview({
    super.key,
    this.header,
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
    this.onWalletTap,
    this.onInvestmentsTap,
    this.onPerformanceTap,
  });

  final Widget? header;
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
  final VoidCallback? onWalletTap;
  final VoidCallback? onInvestmentsTap;
  final VoidCallback? onPerformanceTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroEquityCard(
          header: header,
          selectedCurrency: selectedCurrency,
          onCurrencyChanged: onCurrencyChanged,
          activeSubscription: activeSubscription,
          hasActiveSubscription: hasActiveSubscription,
          isSubscriptionExpired: isSubscriptionExpired,
          currentEquity: currentEquity,
          reportedProfitLoss: reportedProfitLoss,
          onRenewTap: onRenewTap,
          onExplorePackagesTap: onExplorePackagesTap,
          onDepositTap: onDepositTap,
          onInvestTap: onInvestTap,
          onWithdrawTap: onWithdrawTap,
        ),
        const SizedBox(height: AppSpacing.lg),
        _QuickAccessCard(
          onWalletTap: onWalletTap,
          onInvestmentsTap: onInvestmentsTap,
          onPackagesTap: onExplorePackagesTap,
          onPerformanceTap: onPerformanceTap,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: _MetricStatCard(
                icon: Icons.savings_outlined,
                label: 'Investment capital',
                value: AppFormatters.formatCurrency(
                  investmentCapital,
                  currency: selectedCurrency,
                ),
                subtitle: 'Allocated',
                accentColor: colors.primary,
                onTap: onInvestmentsTap,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _MetricStatCard(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Available wallet',
                value: AppFormatters.formatCurrency(
                  availableWallet,
                  currency: selectedCurrency,
                ),
                subtitle: 'Not invested',
                accentColor: colors.success,
                onTap: onWalletTap,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroEquityCard extends StatelessWidget {
  const _HeroEquityCard({
    this.header,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
    required this.activeSubscription,
    required this.hasActiveSubscription,
    required this.isSubscriptionExpired,
    required this.currentEquity,
    required this.reportedProfitLoss,
    this.onRenewTap,
    this.onExplorePackagesTap,
    this.onDepositTap,
    this.onInvestTap,
    this.onWithdrawTap,
  });

  final Widget? header;
  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final SubscriptionRecord? activeSubscription;
  final bool hasActiveSubscription;
  final bool isSubscriptionExpired;
  final double? currentEquity;
  final double? reportedProfitLoss;
  final VoidCallback? onRenewTap;
  final VoidCallback? onExplorePackagesTap;
  final VoidCallback? onDepositTap;
  final VoidCallback? onInvestTap;
  final VoidCallback? onWithdrawTap;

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
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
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
            // Subtle decorative geometric glows for visual depth
            Positioned(
              right: -AppSpacing.xxxl,
              top: -AppSpacing.xxxl,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 3.2,
                  height: AppSpacing.huge * 3.2,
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
                  width: AppSpacing.huge * 2.5,
                  height: AppSpacing.huge * 2.5,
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
                  if (header != null) ...[
                    header!,
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  _HeroSubscriptionStrip(
                    activeSubscription: activeSubscription,
                    hasActiveSubscription: hasActiveSubscription,
                    isSubscriptionExpired: isSubscriptionExpired,
                    onRenewTap: onRenewTap,
                    onExplorePackagesTap: onExplorePackagesTap,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Current investment equity',
                          style: typography.bodyMuted.copyWith(
                            color: colors.heroTextMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _HeroCurrencyToggle(
                        selectedCurrency: selectedCurrency,
                        onCurrencyChanged: onCurrencyChanged,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppFormatters.formatCurrency(
                        currentEquity,
                        currency: selectedCurrency,
                      ),
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _HeroProfitLossChip(
                    reportedProfitLoss: reportedProfitLoss,
                    currency: selectedCurrency,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Deposit',
                          icon: Icons.arrow_downward_rounded,
                          emphasized: true,
                          onTap: onDepositTap,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Invest',
                          icon: Icons.trending_up_rounded,
                          onTap: onInvestTap,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Withdraw',
                          icon: Icons.arrow_upward_rounded,
                          onTap: onWithdrawTap,
                        ),
                      ),
                    ],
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

class _HeroCurrencyToggle extends StatelessWidget {
  const _HeroCurrencyToggle({
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: colors.heroBorder,
          width: AppSpacing.borderHairline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: AppCurrency.values.map((currency) {
          final isSelected = currency == selectedCurrency;
          return GestureDetector(
            onTap: () => onCurrencyChanged(currency),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isSelected ? colors.heroAccent : colors.transparent,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                currency.code,
                style: typography.captionStrong.copyWith(
                  color: isSelected ? colors.onHeroAccent : colors.onPrimary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _HeroSubscriptionStrip extends StatelessWidget {
  const _HeroSubscriptionStrip({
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
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.heroSurface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(
            color: colors.heroBorder,
            width: AppSpacing.borderHairline,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.workspace_premium_outlined,
              size: AppSpacing.iconSm,
              color: colors.heroAccent,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'No active subscription',
                    style: typography.captionStrong.copyWith(
                      color: colors.onPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Choose a package to unlock new investment allocations.',
                    style: typography.caption.copyWith(
                      color: colors.heroTextMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _HeroMiniAction(
              label: 'Subscribe',
              onTap: onExplorePackagesTap,
            ),
          ],
        ),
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

    final statusDotColor = hasActiveSubscription
        ? colors.heroAccent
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

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: colors.heroBorder,
          width: AppSpacing.borderHairline,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: AppSpacing.sm,
            height: AppSpacing.sm,
            decoration: BoxDecoration(
              color: statusDotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${sub.packageName} · $statusLabel',
                  style: typography.captionStrong.copyWith(
                    color: colors.onPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  remainingLabel,
                  style: typography.caption.copyWith(
                    color: colors.heroTextMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _HeroMiniAction(
            label: 'Renew',
            onTap: onRenewTap,
          ),
        ],
      ),
    );
  }
}

class _HeroMiniAction extends StatelessWidget {
  const _HeroMiniAction({
    required this.label,
    this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.heroAccent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
        child: Text(
          label,
          style: typography.captionStrong.copyWith(
            color: colors.onHeroAccent,
          ),
        ),
      ),
    );
  }
}

class _HeroProfitLossChip extends StatelessWidget {
  const _HeroProfitLossChip({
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
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.heroSurface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
        child: Text(
          'Reported P&L unavailable · Not guaranteed',
          style: typography.caption.copyWith(color: colors.heroTextMuted),
        ),
      );
    }

    final value = reportedProfitLoss!;
    final icon = value > 0
        ? Icons.north_east_rounded
        : value < 0
            ? Icons.south_east_rounded
            : Icons.remove_rounded;
    final accentColor = value > 0
        ? colors.heroAccent
        : value < 0
            ? colors.errorSurface
            : colors.heroTextMuted;

    final formatted = AppFormatters.formatCurrency(
      value,
      currency: currency,
      showPlusSign: true,
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSpacing.iconXs, color: accentColor),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              '$formatted reported P&L · Not guaranteed',
              style: typography.captionStrong.copyWith(color: accentColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroActionPill extends StatelessWidget {
  const _HeroActionPill({
    required this.label,
    required this.icon,
    this.emphasized = false,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool emphasized;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bg = emphasized ? colors.heroAccent : colors.heroSurface;
    final fg = emphasized ? colors.onHeroAccent : colors.onPrimary;

    return Material(
      color: colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Container(
          height: AppSpacing.heroButtonHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: emphasized
                ? null
                : Border.all(
                    color: colors.heroBorder,
                    width: AppSpacing.borderHairline,
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: AppSpacing.iconXs, color: fg),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: typography.buttonCompact.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({
    this.onWalletTap,
    this.onInvestmentsTap,
    this.onPackagesTap,
    this.onPerformanceTap,
  });

  final VoidCallback? onWalletTap;
  final VoidCallback? onInvestmentsTap;
  final VoidCallback? onPackagesTap;
  final VoidCallback? onPerformanceTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quick access', style: typography.cardTitle),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _QuickAccessTile(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Wallet',
                  onTap: onWalletTap,
                ),
              ),
              Expanded(
                child: _QuickAccessTile(
                  icon: Icons.pie_chart_outline_rounded,
                  label: 'Investments',
                  onTap: onInvestmentsTap,
                ),
              ),
              Expanded(
                child: _QuickAccessTile(
                  icon: Icons.workspace_premium_outlined,
                  label: 'Packages',
                  onTap: onPackagesTap,
                ),
              ),
              Expanded(
                child: _QuickAccessTile(
                  icon: Icons.show_chart_rounded,
                  label: 'Performance',
                  onTap: onPerformanceTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSpacing.quickActionTileSize,
              height: AppSpacing.quickActionTileSize,
              decoration: BoxDecoration(
                color: colors.accentTintSurface,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: AppSpacing.iconMd,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              style: typography.captionStrong,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricStatCard extends StatelessWidget {
  const _MetricStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accentColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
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
            child: Icon(
              icon,
              size: AppSpacing.iconSm,
              color: accentColor,
            ),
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
            child: Text(
              value,
              style: typography.financialRow,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: typography.caption.copyWith(color: colors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
