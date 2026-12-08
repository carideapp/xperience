import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'compare_packages_screen.dart';
import 'package_detail_screen.dart';
import 'package_formatters.dart';
import 'packages_subscriptions_view_model.dart';

/// Packages listing screen (`Choose your strategy`).
class PackagesScreen extends StatelessWidget {
  const PackagesScreen({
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
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(title: 'Packages', showBack: true),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    final colors = context.colors;

    if (viewModel.isLoading) {
      return _PackagesStateShell(
        icon: Icons.workspace_premium_outlined,
        title: 'Loading available packages',
        bannerMessage:
            'Retrieving current prices, risk labels and subscription validity...',
        primaryLabel: 'Refresh',
        onPrimary: viewModel.retry,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondary: onReturnHome,
        showSpinner: true,
      );
    }

    final error = viewModel.error;
    if (error != null && viewModel.allPackages.isEmpty) {
      return _buildErrorState(error);
    }

    if (viewModel.availablePackages.isEmpty) {
      return _PackagesStateShell(
        icon: Icons.inventory_2_outlined,
        title: 'No packages currently available',
        description:
            'Your account and financial records remain accessible. New subscriptions will appear when enabled by the platform.',
        primaryLabel: 'View my subscription',
        onPrimary:
            onViewMySubscription ?? () => Navigator.of(context).maybePop(),
      );
    }

    final filtered = viewModel.filteredPackages;
    if (filtered.isEmpty && viewModel.hasActiveFilters) {
      return _PackagesStateShell(
        icon: Icons.filter_list_off_rounded,
        title: 'No packages match',
        bannerMessage:
            'Try removing your filters to see available subscriptions.',
        primaryLabel: 'Clear filters',
        onPrimary: viewModel.clearFilters,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondary: onReturnHome,
      );
    }

    final currencies = viewModel.enabledCurrencies;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: viewModel.retry,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          _PackagesHeroCard(
            currencies: currencies,
            selectedCurrency: viewModel.selectedCurrency,
            onCurrencyChanged: viewModel.setCurrency,
            packageCount: filtered.length,
            onViewMySubscription: onViewMySubscription,
          ),
          const SizedBox(height: AppSpacing.lg),
          ...filtered.map(
            (pkg) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: _PackageSummaryCard(
                package: pkg,
                currency: viewModel.selectedCurrency,
                onView: () => _openPackageDetail(context, pkg),
              ),
            ),
          ),
          if (filtered.length >= 2) ...[
            XfxButton(
              label: 'Compare packages',
              variant: XfxButtonVariant.secondary,
              onPressed: () => _openCompare(context),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          const XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                'Capital is at risk. Indicative ranges are not guaranteed returns.',
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildErrorState(AppException error) {
    return switch (error.kind) {
      AppErrorKind.network || AppErrorKind.timeout => _PackagesStateShell(
        icon: Icons.wifi_off_rounded,
        title: 'Packages unavailable offline',
        bannerMessage:
            'Reconnect to retrieve the latest configurable prices and terms.',
        primaryLabel: 'Retry',
        onPrimary: viewModel.retry,
        secondaryLabel: onReturnHome != null ? 'Return to home' : null,
        onSecondary: onReturnHome,
      ),
      AppErrorKind.permissionDenied => _PackagesStateShell(
        icon: Icons.lock_outline_rounded,
        title: 'Subscription action unavailable',
        description:
            'Your account cannot purchase this subscription. You retain access to your financial records and eligible withdrawals.',
        primaryLabel: onViewWallet != null ? 'View wallet' : 'Retry',
        onPrimary: onViewWallet ?? viewModel.retry,
      ),
      _ => _PackagesStateShell(
        icon: Icons.error_outline_rounded,
        title: 'Packages temporarily unavailable',
        description:
            'Current package configuration could not be retrieved. No payment has been initiated.',
        primaryLabel: 'Retry',
        onPrimary: viewModel.retry,
      ),
    };
  }

  void _openPackageDetail(BuildContext context, PackageConfig pkg) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PackageDetailScreen(
          viewModel: viewModel,
          package: pkg,
          onReturnHome: onReturnHome,
          onViewMySubscription: onViewMySubscription,
          onViewWallet: onViewWallet,
          onCreateInvestment: onCreateInvestment,
        ),
      ),
    );
  }

  void _openCompare(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ComparePackagesScreen(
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

class _PackagesHeroCard extends StatelessWidget {
  const _PackagesHeroCard({
    required this.currencies,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
    required this.packageCount,
    this.onViewMySubscription,
  });

  final List<AppCurrency> currencies;
  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final int packageCount;
  final VoidCallback? onViewMySubscription;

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
                              Icons.workspace_premium_outlined,
                              size: AppSpacing.iconXs,
                              color: colors.heroAccent,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '$packageCount ${packageCount == 1 ? 'package' : 'packages'}',
                              style: typography.captionStrong.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (currencies.length > 1)
                        _HeroCurrencyPillToggle(
                          currencies: currencies,
                          selectedCurrency: selectedCurrency,
                          onCurrencyChanged: onCurrencyChanged,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Choose your strategy',
                    style: typography.pageTitle.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'A subscription unlocks access. Investment capital is funded separately.',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  if (onViewMySubscription != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Material(
                      color: colors.transparent,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      child: InkWell(
                        onTap: onViewMySubscription,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.sm,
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
                                Icons.verified_outlined,
                                size: AppSpacing.iconXs,
                                color: colors.heroAccent,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'My subscription',
                                style: typography.buttonCompact.copyWith(
                                  color: colors.onPrimary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Icon(
                                Icons.north_east_rounded,
                                size: AppSpacing.iconXs,
                                color: colors.heroAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCurrencyPillToggle extends StatelessWidget {
  const _HeroCurrencyPillToggle({
    required this.currencies,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final List<AppCurrency> currencies;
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
        children: currencies.map((currency) {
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

class _PackageSummaryCard extends StatelessWidget {
  const _PackageSummaryCard({
    required this.package,
    required this.currency,
    required this.onView,
  });

  final PackageConfig package;
  final AppCurrency currency;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isConfigured = package.isConfiguredFor(currency);
    final priceLabel = PackageDisplayFormatters.formatPriceWithValidity(
      package,
      currency,
    );
    final returnLabel = PackageDisplayFormatters.formatIndicativeReturn(
      package,
      includeSuffix: true,
    );

    return XfxCard(
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: onView,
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
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(package.name, style: typography.brandHeader),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      package.riskClassification,
                      style: typography.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
          const SizedBox(height: AppSpacing.lg),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              priceLabel,
              style: isConfigured
                  ? typography.financialMedium
                  : typography.cardTitle.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      size: AppSpacing.iconXs,
                      color: colors.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(returnLabel, style: typography.captionStrong),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${package.riskClassification} · ${package.tradingApproach}',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'View ${package.name}',
            variant: XfxButtonVariant.outline,
            onPressed: onView,
          ),
        ],
      ),
    );
  }
}

class _PackagesStateShell extends StatelessWidget {
  const _PackagesStateShell({
    required this.icon,
    required this.title,
    this.description,
    this.bannerMessage,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.showSpinner = false,
  });

  final IconData icon;
  final String title;
  final String? description;
  final String? bannerMessage;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        XfxCard(
          elevated: true,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: AppSpacing.quickActionTileSize,
                height: AppSpacing.quickActionTileSize,
                decoration: BoxDecoration(
                  color: colors.accentTintSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: AppSpacing.iconMd,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(title, style: typography.sectionTitle),
              if (description != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(description!, style: typography.bodyMuted),
              ],
              if (bannerMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),
                XfxBanner(
                  variant: XfxBannerVariant.neutral,
                  message: bannerMessage!,
                ),
              ],
              if (showSpinner) ...[
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: CircularProgressIndicator(
                    strokeWidth: AppSpacing.spinnerStrokeWidth,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              XfxButton(label: primaryLabel, onPressed: onPrimary),
              if (secondaryLabel != null && onSecondary != null) ...[
                const SizedBox(height: AppSpacing.md),
                XfxButton(
                  label: secondaryLabel!,
                  variant: XfxButtonVariant.secondary,
                  onPressed: onSecondary,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
