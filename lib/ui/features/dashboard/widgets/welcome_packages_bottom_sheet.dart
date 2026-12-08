import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/models.dart';
import '../../packages_subscriptions/packages_subscriptions.dart';

/// Displays a tall post-registration bottom sheet prompting a newly registered
/// investor to review live packages from Firestore and subscribe.
Future<void> showWelcomePackagesBottomSheet({
  required BuildContext context,
  required PackagesSubscriptionsViewModel packagesViewModel,
  required ValueChanged<PackageConfig> onSelectPackageToSubscribe,
  VoidCallback? onExploreAllPackages,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusSheet),
      ),
    ),
    builder: (sheetCtx) => _WelcomePackagesSheetContent(
      packagesViewModel: packagesViewModel,
      onSubscribe: (pkg) {
        Navigator.of(sheetCtx).pop();
        onSelectPackageToSubscribe(pkg);
      },
      onExploreAll: onExploreAllPackages == null
          ? null
          : () {
              Navigator.of(sheetCtx).pop();
              onExploreAllPackages();
            },
      onDismiss: () => Navigator.of(sheetCtx).pop(),
    ),
  );
}

class _WelcomePackagesSheetContent extends StatelessWidget {
  const _WelcomePackagesSheetContent({
    required this.packagesViewModel,
    required this.onSubscribe,
    required this.onDismiss,
    this.onExploreAll,
  });

  final PackagesSubscriptionsViewModel packagesViewModel;
  final ValueChanged<PackageConfig> onSubscribe;
  final VoidCallback onDismiss;
  final VoidCallback? onExploreAll;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return SizedBox(
      height: maxHeight,
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: packagesViewModel,
          builder: (context, _) {
            final vm = packagesViewModel;
            final currency = vm.selectedCurrency;
            final packages = vm.allPackages;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: AppSpacing.sheetHandleWidth,
                          height: AppSpacing.sheetHandleHeight,
                          decoration: BoxDecoration(
                            color: colors.border,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const XfxStatusBadge(
                                  label: 'Welcome to XperienceFx',
                                  tone: XfxBadgeTone.primary,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Choose your investment package',
                                  style: typography.sectionTitle,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Subscribe to unlock automated packages and start allocating capital.',
                                  style: typography.bodyMuted,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: onDismiss,
                            tooltip: 'Close',
                            icon: Icon(
                              Icons.close_rounded,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxSegmentedTabs<AppCurrency>(
                        items: AppCurrency.values,
                        selected: currency,
                        labelBuilder: (c) =>
                            c == AppCurrency.ngn ? 'NGN (₦)' : 'USD (\$)',
                        onChanged: vm.setCurrency,
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: AppSpacing.borderHairline,
                  color: colors.border,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: AppSpacing.screenPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (vm.isLoading)
                          const XfxStateView(
                            kind: XfxStateKind.loading,
                            message: 'Loading available packages...',
                          )
                        else if (vm.error != null && packages.isEmpty)
                          XfxStateView.fromException(
                            vm.error!,
                            onRetry: vm.retry,
                          )
                        else if (packages.isEmpty)
                          const XfxStateView(
                            kind: XfxStateKind.unavailable,
                            title: 'Packages not configured yet',
                            message:
                                'Investment packages are currently being configured. You can explore the dashboard and subscribe once available.',
                          )
                        else ...[
                          for (final pkg in packages) ...[
                            _WelcomePackageCard(
                              package: pkg,
                              currency: currency,
                              onSubscribe: () => onSubscribe(pkg),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          Text(
                            'Investments involve risk. Past or indicative returns are not guaranteed.',
                            style: typography.caption,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ),
                  ),
                ),
                Divider(
                  height: AppSpacing.borderHairline,
                  color: colors.border,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    children: [
                      if (onExploreAll != null && packages.isNotEmpty) ...[
                        XfxButton(
                          label: 'Compare all packages',
                          variant: XfxButtonVariant.secondary,
                          onPressed: onExploreAll,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      XfxButton(
                        label: 'Maybe later, explore dashboard',
                        variant: XfxButtonVariant.ghost,
                        onPressed: onDismiss,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WelcomePackageCard extends StatelessWidget {
  const _WelcomePackageCard({
    required this.package,
    required this.currency,
    required this.onSubscribe,
  });

  final PackageConfig package;
  final AppCurrency currency;
  final VoidCallback onSubscribe;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final price = package.priceFor(currency);
    final isConfigured = package.isConfiguredFor(currency);
    final minInv = currency == AppCurrency.ngn
        ? package.minInvestmentNgn
        : package.minInvestmentUsd;
    final maxInv = currency == AppCurrency.ngn
        ? package.maxInvestmentNgn
        : package.maxInvestmentUsd;
    final hasReturnRange = package.indicativeMonthlyReturnMin != null &&
        package.indicativeMonthlyReturnMax != null;

    return XfxCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(package.name, style: typography.cardTitle),
              ),
              XfxStatusBadge(
                label: package.isAvailable ? 'Available' : 'Unavailable',
                tone: package.isAvailable
                    ? XfxBadgeTone.success
                    : XfxBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppFormatters.formatCurrency(
              price,
              currency: currency,
              unavailableLabel: 'Price not configured',
            ),
            style: typography.financialMedium.copyWith(color: colors.primary),
          ),
          if (package.validityMonths != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Valid for ${package.validityMonths} ${package.validityMonths == 1 ? 'month' : 'months'}',
              style: typography.caption,
            ),
          ],
          if (package.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(package.description, style: typography.bodyMuted),
          ],
          const SizedBox(height: AppSpacing.md),
          if (hasReturnRange)
            XfxKeyValueRow(
              label: 'Indicative monthly range',
              value:
                  '${package.indicativeMonthlyReturnMin!.toStringAsFixed(1)}% – ${package.indicativeMonthlyReturnMax!.toStringAsFixed(1)}%',
            ),
          if (package.availableDurationsMonths.isNotEmpty)
            XfxKeyValueRow(
              label: 'Durations',
              value:
                  '${package.availableDurationsMonths.join(', ')} months',
            ),
          if (minInv != null)
            XfxKeyValueRow(
              label: 'Minimum investment',
              value: AppFormatters.formatCurrency(minInv, currency: currency),
            ),
          if (maxInv != null)
            XfxKeyValueRow(
              label: 'Maximum investment',
              value: AppFormatters.formatCurrency(maxInv, currency: currency),
            ),
          if (package.benefits.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final benefit in package.benefits.take(3)) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Icon(
                      Icons.check_rounded,
                      size: AppSpacing.iconSm,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(benefit, style: typography.caption),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          ],
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: isConfigured
                ? 'Subscribe to ${package.name}'
                : 'Currently unavailable',
            onPressed: isConfigured ? onSubscribe : null,
          ),
        ],
      ),
    );
  }
}
