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
        return XfxScaffold(
          appBar: const XfxAppBar(
            title: 'Packages',
            showBack: true,
          ),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (viewModel.isLoading) {
      return _PackagesStateShell(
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
        title: 'No packages currently available',
        description:
            'Your account and financial records remain accessible. New subscriptions will appear when enabled by the platform.',
        primaryLabel: 'View my subscription',
        onPrimary: onViewMySubscription ?? () => Navigator.of(context).maybePop(),
      );
    }

    final filtered = viewModel.filteredPackages;
    if (filtered.isEmpty && viewModel.hasActiveFilters) {
      return _PackagesStateShell(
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
        padding: AppSpacing.screenPadding,
        children: [
          Text('Choose your strategy', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'A subscription unlocks access. Investment capital is funded separately.',
            style: typography.bodyMuted,
          ),
          if (currencies.length > 1) ...[
            const SizedBox(height: AppSpacing.lg),
            XfxSegmentedTabs<AppCurrency>(
              items: currencies,
              selected: viewModel.selectedCurrency,
              labelBuilder: (c) => c.code,
              onChanged: viewModel.setCurrency,
            ),
          ],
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
          title: 'Packages unavailable offline',
          bannerMessage:
              'Reconnect to retrieve the latest configurable prices and terms.',
          primaryLabel: 'Retry',
          onPrimary: viewModel.retry,
          secondaryLabel: onReturnHome != null ? 'Return to home' : null,
          onSecondary: onReturnHome,
        ),
      AppErrorKind.permissionDenied => _PackagesStateShell(
          title: 'Subscription action unavailable',
          description:
              'Your account cannot purchase this subscription. You retain access to your financial records and eligible withdrawals.',
          primaryLabel: onViewWallet != null ? 'View wallet' : 'Retry',
          onPrimary: onViewWallet ?? viewModel.retry,
        ),
      _ => _PackagesStateShell(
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
          onCreateInvestment: onCreateInvestment,
        ),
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
    final priceLabel =
        PackageDisplayFormatters.formatPriceWithValidity(package, currency);
    final returnLabel = PackageDisplayFormatters.formatIndicativeReturn(
      package,
      includeSuffix: true,
    );

    return XfxCard(
      onTap: onView,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            package.name,
            style: typography.brandHeader,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            priceLabel,
            style: isConfigured
                ? typography.financialMedium
                : typography.cardTitle.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            returnLabel,
            style: typography.body,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${package.riskClassification} · ${package.tradingApproach}',
            style: typography.bodyMuted,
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
    required this.title,
    this.description,
    this.bannerMessage,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.showSpinner = false,
  });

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
        Text(title, style: typography.pageTitle),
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
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: primaryLabel,
          onPressed: onPrimary,
        ),
        if (secondaryLabel != null && onSecondary != null) ...[
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: secondaryLabel!,
            variant: XfxButtonVariant.secondary,
            onPressed: onSecondary,
          ),
        ],
      ],
    );
  }
}
