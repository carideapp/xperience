import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';
import 'subscription_checkout_screen.dart';

/// Side-by-side comparison of available packages (`Compare packages`).
class ComparePackagesScreen extends StatelessWidget {
  const ComparePackagesScreen({
    super.key,
    required this.viewModel,
    this.onReturnHome,
    this.onViewMySubscription,
    this.onViewWallet,
    this.onCreateInvestment,
  });

  final PackagesSubscriptionsViewModel viewModel;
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
        final packages = viewModel.availablePackages;
        final currency = viewModel.selectedCurrency;
        final currencies = viewModel.enabledCurrencies;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(title: 'Compare packages'),
          body: packages.isEmpty
              ? XfxStateView(
                  kind: XfxStateKind.unavailable,
                  title: 'No packages to compare',
                  message:
                      'Package configurations are not available right now.',
                  actionLabel: 'Back',
                  onAction: () => Navigator.of(context).maybePop(),
                )
              : ListView(
                  padding: AppSpacing.screenPadding,
                  children: [
                    _CompareHeroCard(
                      packages: packages,
                      currencies: currencies,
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
                                  Icons.compare_arrows_rounded,
                                  size: AppSpacing.iconSm,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  'Feature comparison',
                                  style: typography.cardTitle,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          XfxKeyValueRow(
                            label: 'Subscription',
                            value: packages.map((p) => p.name).join(' / '),
                          ),
                          XfxKeyValueRow(
                            label: 'Price',
                            value: packages
                                .map(
                                  (p) => PackageDisplayFormatters.formatPrice(
                                    p,
                                    currency,
                                  ),
                                )
                                .join(' / '),
                          ),
                          XfxKeyValueRow(
                            label: 'Validity',
                            value: packages
                                .map(
                                  (p) =>
                                      PackageDisplayFormatters.formatValidity(
                                        p.validityMonths,
                                      ),
                                )
                                .join(' / '),
                          ),
                          XfxKeyValueRow(
                            label: 'Indicative monthly',
                            value: packages
                                .map(
                                  (p) => PackageDisplayFormatters
                                      .formatIndicativeReturn(p),
                                )
                                .join(' / '),
                          ),
                          XfxKeyValueRow(
                            label: 'Risk classification',
                            value: packages
                                .map((p) => p.riskClassification)
                                .join(' / '),
                          ),
                          XfxKeyValueRow(
                            label: 'Trading approach',
                            value: packages
                                .map((p) => p.tradingApproach)
                                .toSet()
                                .join(' / '),
                            showDivider: false,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const XfxBanner(
                      variant: XfxBannerVariant.neutral,
                      message:
                          'Both packages carry investment risk. Higher indicative return ranges involve greater risk.',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ...List.generate(packages.length, (index) {
                      final pkg = packages[index];
                      final isPrimary = index == 0;
                      final isConfigured = pkg.isConfiguredFor(currency);
                      final canChoose = isConfigured;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: XfxCard(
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
                                      Icons.workspace_premium_outlined,
                                      size: AppSpacing.iconSm,
                                      color: colors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pkg.name,
                                          style: typography.cardTitle,
                                        ),
                                        const SizedBox(height: AppSpacing.xxs),
                                        Text(
                                          '${PackageDisplayFormatters.formatPrice(pkg, currency)} · ${PackageDisplayFormatters.formatValidity(pkg.validityMonths)}',
                                          style: typography.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: AppSpacing.avatarSm,
                                    height: AppSpacing.avatarSm,
                                    decoration: BoxDecoration(
                                      color: colors.accentTintSurface,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.north_east_rounded,
                                      size: AppSpacing.iconXs,
                                      color: colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              XfxButton(
                                label: isConfigured
                                    ? 'Choose ${pkg.name}'
                                    : '${pkg.name} · Price not configured',
                                variant: isPrimary
                                    ? XfxButtonVariant.primary
                                    : XfxButtonVariant.secondary,
                                onPressed: canChoose
                                    ? () => _choosePackage(context, pkg)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
        );
      },
    );
  }

  void _choosePackage(BuildContext context, PackageConfig pkg) {
    viewModel.startCheckout(pkg);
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
}

class _CompareHeroCard extends StatelessWidget {
  const _CompareHeroCard({
    required this.packages,
    required this.currencies,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final List<PackageConfig> packages;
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
                          border: Border.all(
                            color: colors.heroBorder,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.compare_arrows_rounded,
                              size: AppSpacing.iconXs,
                              color: colors.heroAccent,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '${packages.length} packages',
                              style: typography.captionStrong.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (currencies.length > 1)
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
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Side-by-side comparison',
                    style: typography.pageTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Compare pricing, access validity, indicative monthly ranges, and risk profiles.',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: packages
                        .map(
                          (p) => Container(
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
                            child: Text(
                              p.name,
                              style: typography.captionStrong.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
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
