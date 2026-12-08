import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';
import 'subscription_checkout_screen.dart';

/// Detailed view for a single package (`XFX SMART` / `XFX SMARTPRO`).
class PackageDetailScreen extends StatelessWidget {
  const PackageDetailScreen({
    super.key,
    required this.viewModel,
    required this.package,
    this.onReturnHome,
    this.onViewMySubscription,
    this.onViewWallet,
    this.onCreateInvestment,
  });

  final PackagesSubscriptionsViewModel viewModel;
  final PackageConfig package;
  final VoidCallback? onReturnHome;
  final VoidCallback? onViewMySubscription;
  final VoidCallback? onViewWallet;
  final VoidCallback? onCreateInvestment;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final colors = context.colors;
        final typography = context.typography;
        final currency = viewModel.selectedCurrency;
        final currentPkg = viewModel.allPackages.firstWhere(
          (p) => p.id == package.id,
          orElse: () => package,
        );
        final isPriceConfigured = currentPkg.isConfiguredFor(currency);
        final canSubscribe = isPriceConfigured;
        final priceLabel = PackageDisplayFormatters.formatPrice(
          currentPkg,
          currency,
        );
        final validityLabel = PackageDisplayFormatters.formatValidity(
          currentPkg.validityMonths,
        );
        final returnLabel = PackageDisplayFormatters.formatIndicativeReturn(
          currentPkg,
        );

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(title: currentPkg.name),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _PackageDetailHeroCard(
                package: currentPkg,
                priceLabel: priceLabel,
                isPriceConfigured: isPriceConfigured,
                validityLabel: validityLabel,
                returnLabel: returnLabel,
                currencies: viewModel.enabledCurrencies,
                selectedCurrency: currency,
                onCurrencyChanged: viewModel.setCurrency,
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
                            Icons.fact_check_outlined,
                            size: AppSpacing.iconSm,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Package terms',
                            style: typography.cardTitle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XfxKeyValueRow(
                      label: 'Subscription price',
                      value: priceLabel,
                    ),
                    XfxKeyValueRow(
                      label: 'Access period',
                      value: validityLabel,
                    ),
                    XfxKeyValueRow(
                      label: 'Indicative monthly',
                      value: returnLabel,
                    ),
                    XfxKeyValueRow(
                      label: 'Risk classification',
                      value: currentPkg.riskClassification,
                      showDivider: false,
                    ),
                  ],
                ),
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
                            Icons.shield_outlined,
                            size: AppSpacing.iconSm,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Access & disclosure',
                            style: typography.cardTitle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (currentPkg.benefits.isNotEmpty)
                      XfxBanner(
                        variant: XfxBannerVariant.neutral,
                        message: currentPkg.benefits.join(' '),
                      )
                    else
                      const XfxBanner(
                        variant: XfxBannerVariant.neutral,
                        message:
                            'Includes investment management access, performance history and eligible withdrawal requests. Subscription fees are separate from investment capital.',
                      ),
                    const SizedBox(height: AppSpacing.md),
                    const XfxBanner(
                      variant: XfxBannerVariant.info,
                      message:
                          'Risk disclosure: Capital and returns are not guaranteed. Losses may occur. Past performance does not predict future outcomes.',
                    ),
                  ],
                ),
              ),
              if (!isPriceConfigured) ...[
                const SizedBox(height: AppSpacing.md),
                const XfxBanner(
                  variant: XfxBannerVariant.warning,
                  icon: Icons.info_outline_rounded,
                  message: 'Price not configured for the selected currency.',
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              XfxButton(
                label: isPriceConfigured ? 'Subscribe' : 'Price not configured',
                onPressed: canSubscribe
                    ? () {
                        viewModel.startCheckout(currentPkg);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SubscriptionCheckoutScreen(
                              viewModel: viewModel,
                              onReturnHome: onReturnHome,
                              onViewMySubscription: onViewMySubscription,
                              onViewWallet: onViewWallet,
                              onCreateInvestment: onCreateInvestment,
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
      },
    );
  }
}

class _PackageDetailHeroCard extends StatelessWidget {
  const _PackageDetailHeroCard({
    required this.package,
    required this.priceLabel,
    required this.isPriceConfigured,
    required this.validityLabel,
    required this.returnLabel,
    required this.currencies,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final PackageConfig package;
  final String priceLabel;
  final bool isPriceConfigured;
  final String validityLabel;
  final String returnLabel;
  final List<AppCurrency> currencies;
  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;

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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.heroSurface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                            border: Border.all(
                              color: colors.heroBorder,
                              width: AppSpacing.borderHairline,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.workspace_premium_outlined,
                                size: AppSpacing.iconXs,
                                color: colors.heroAccent,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  package.riskClassification,
                                  style: typography.captionStrong.copyWith(
                                    color: colors.onPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (currencies.length > 1) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.xxs),
                          decoration: BoxDecoration(
                            color: colors.heroSurface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                            border: Border.all(
                              color: colors.heroBorder,
                              width: AppSpacing.borderHairline,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: currencies.map((c) {
                              final isSelected = c == selectedCurrency;
                              return GestureDetector(
                                onTap: () => onCurrencyChanged(c),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colors.heroAccent
                                        : colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusPill,
                                    ),
                                  ),
                                  child: Text(
                                    c.code,
                                    style: typography.captionStrong.copyWith(
                                      color: isSelected
                                          ? colors.onHeroAccent
                                          : colors.onPrimary,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Managed with intelligence',
                    style: typography.pageTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    package.description.isNotEmpty
                        ? package.description
                        : 'Participate in an AI-powered automated trading strategy, with investment activity and reported performance in one place.',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      priceLabel,
                      style: isPriceConfigured
                          ? typography.financialHero.copyWith(
                              color: colors.onPrimary,
                            )
                          : typography.sectionTitle.copyWith(
                              color: colors.heroTextMuted,
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _HeroMetricPill(
                        icon: Icons.schedule_rounded,
                        label: validityLabel,
                      ),
                      _HeroMetricPill(
                        icon: Icons.trending_up_rounded,
                        label: returnLabel,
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

class _HeroMetricPill extends StatelessWidget {
  const _HeroMetricPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
          Icon(icon, size: AppSpacing.iconXs, color: colors.heroAccent),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: typography.captionStrong.copyWith(color: colors.onPrimary),
          ),
        ],
      ),
    );
  }
}
