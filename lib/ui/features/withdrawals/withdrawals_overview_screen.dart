import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'bank_accounts_screens.dart';
import 'capital_withdrawal_screens.dart';
import 'profit_withdrawal_screens.dart';
import 'withdrawal_history_screens.dart';
import 'withdrawals_view_model.dart';

/// Withdrawals overview screen with emerald hero card, elevated metric &
/// navigation cards, and loading, empty, network error, server error, and
/// access restricted states driven strictly by live backend data.
class WithdrawalsOverviewScreen extends StatelessWidget {
  const WithdrawalsOverviewScreen({
    super.key,
    this.onContactSupport,
    this.onForgotPin,
  });

  final VoidCallback? onContactSupport;
  final VoidCallback? onForgotPin;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: _buildBody(context, vm, colors, typography),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WithdrawalsViewModel vm,
    AppSemanticColors colors,
    AppTypographyExtension typography,
  ) {
    if (vm.isLoadingOverview &&
        vm.walletSummary == null &&
        vm.withdrawals.isEmpty) {
      return _LoadingWithdrawalsView(onRefresh: vm.retryOverview);
    }

    final error = vm.overviewError;
    if (error != null && vm.walletSummary == null && vm.withdrawals.isEmpty) {
      if (error.kind == AppErrorKind.permissionDenied) {
        return WithdrawalAccessRestrictedView(
          onContactSupport: onContactSupport,
        );
      }
      if (error.kind == AppErrorKind.network ||
          error.kind == AppErrorKind.timeout) {
        return WithdrawalNetworkErrorView(onRetry: vm.retryOverview);
      }
      return WithdrawalServerErrorView(
        onRetry: vm.retryOverview,
        onContactSupport: onContactSupport,
      );
    }

    final currency = vm.selectedCurrency;
    final eligibleProfit = vm.eligibleProfitForSelectedCurrency;
    final maturedTotal = vm.maturedCapitalTotalForSelectedCurrency;
    final pendingList = vm.pendingWithdrawalsForSelectedCurrency;
    final completedList = vm.completedWithdrawalsForSelectedCurrency;
    final bankCount = vm.bankAccountsFor(currency).length;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () async => vm.retryOverview(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          _WithdrawalsHeroCard(
            selectedCurrency: currency,
            eligibleProfit: eligibleProfit,
            onCurrencyChanged: vm.setSelectedCurrency,
            onWithdrawTap: () => _showWithdrawalTypeSheet(context, vm),
            onHistoryTap: () => _openHistory(context, vm),
            onAccountsTap: () => _openBankAccounts(context, vm),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _WithdrawalStatCard(
                  icon: Icons.savings_outlined,
                  iconBackground: colors.accentTintSurface,
                  iconColor: colors.primary,
                  label: 'Matured capital',
                  value: maturedTotal == null
                      ? 'Unavailable'
                      : AppFormatters.formatCurrency(
                          maturedTotal,
                          currency: currency,
                        ),
                  subtitle: maturedTotal == null
                      ? 'Check back later'
                      : 'Available to withdraw',
                  onTap: () => _openCapitalFlow(context, vm),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _WithdrawalStatCard(
                  icon: Icons.schedule_rounded,
                  iconBackground: colors.warningSurface,
                  iconColor: colors.warning,
                  label: 'Pending requests',
                  value: AppFormatters.formatCurrency(
                    vm.pendingWithdrawalsTotalForSelectedCurrency,
                    currency: currency,
                  ),
                  subtitle:
                      '${pendingList.length} ${pendingList.length == 1 ? 'request' : 'requests'}',
                  onTap: () => _openHistory(
                    context,
                    vm,
                    initialStatus: WithdrawalStatus.underReview,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _CompletedPayoutsCard(
            amountText: AppFormatters.formatCurrency(
              vm.completedWithdrawalsTotalForSelectedCurrency,
              currency: currency,
            ),
            subtitle:
                '${completedList.length} ${completedList.length == 1 ? 'payout' : 'payouts'} · ${currency.code}',
            onTap: () => _openHistory(
              context,
              vm,
              initialStatus: WithdrawalStatus.paid,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Manage withdrawals', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.md),
                _ElevatedActionRow(
                  icon: Icons.receipt_long_rounded,
                  iconBackground: colors.accentTintSurface,
                  iconColor: colors.primary,
                  title: 'Withdrawal history',
                  subtitle: 'Track requests and payout status',
                  onTap: () => _openHistory(context, vm),
                ),
                Divider(
                  height: AppSpacing.lg,
                  thickness: AppSpacing.borderHairline,
                  color: colors.border,
                ),
                _ElevatedActionRow(
                  icon: Icons.account_balance_outlined,
                  iconBackground: colors.infoSurface,
                  iconColor: colors.primary,
                  title: 'Payout bank accounts',
                  subtitle:
                      '$bankCount verified ${currency.code} ${bankCount == 1 ? 'account' : 'accounts'}',
                  onTap: () => _openBankAccounts(context, vm),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Request withdrawal',
            onPressed: () => _showWithdrawalTypeSheet(context, vm),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  void _openBankAccounts(BuildContext context, WithdrawalsViewModel vm) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: const BankAccountsScreen(),
        ),
      ),
    );
  }

  Future<void> _showWithdrawalTypeSheet(
    BuildContext context,
    WithdrawalsViewModel vm,
  ) async {
    final colors = context.colors;
    final currency = vm.selectedCurrency;
    final eligibleProfit = vm.eligibleProfitForSelectedCurrency;
    final maturedTotal = vm.maturedCapitalTotalForSelectedCurrency;

    await showXfxBottomSheet<void>(
      context: context,
      title: 'What would you like to withdraw?',
      subtitle:
          'Profit and matured capital have different eligibility rules.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.md),
            onTap: () {
              Navigator.of(context).pop();
              _openProfitFlow(context, vm);
            },
            child: _ElevatedActionRow(
              icon: Icons.trending_up_rounded,
              iconBackground: colors.accentTintSurface,
              iconColor: colors.primary,
              title: 'Withdraw Eligible Profit',
              subtitle:
                  '${AppFormatters.formatCurrency(eligibleProfit, currency: currency)} · Available during Saturday window',
              onTap: () {
                Navigator.of(context).pop();
                _openProfitFlow(context, vm);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.md),
            onTap: () {
              Navigator.of(context).pop();
              _openCapitalFlow(context, vm);
            },
            child: _ElevatedActionRow(
              icon: Icons.savings_outlined,
              iconBackground: colors.infoSurface,
              iconColor: colors.primary,
              title: 'Withdraw Matured Capital',
              subtitle:
                  '${AppFormatters.formatCurrency(maturedTotal, currency: currency)} · From matured investments',
              onTap: () {
                Navigator.of(context).pop();
                _openCapitalFlow(context, vm);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Withdraw Eligible Profit',
            onPressed: () {
              Navigator.of(context).pop();
              _openProfitFlow(context, vm);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Withdraw Matured Capital',
            variant: XfxButtonVariant.secondary,
            onPressed: () {
              Navigator.of(context).pop();
              _openCapitalFlow(context, vm);
            },
          ),
        ],
      ),
    );
  }

  void _openProfitFlow(BuildContext context, WithdrawalsViewModel vm) {
    vm.refreshWindowStatus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: ProfitEligibilityScreen(
            onOpenHistory: () => _openHistory(context, vm),
            onOpenCapital: () {
              Navigator.of(context).pop();
              _openCapitalFlow(context, vm);
            },
            onContactSupport: onContactSupport,
            onForgotPin: onForgotPin,
          ),
        ),
      ),
    );
  }

  void _openCapitalFlow(BuildContext context, WithdrawalsViewModel vm) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: CapitalSelectionScreen(
            onContactSupport: onContactSupport,
          ),
        ),
      ),
    );
  }

  void _openHistory(
    BuildContext context,
    WithdrawalsViewModel vm, {
    WithdrawalStatus? initialStatus,
  }) {
    if (initialStatus != null) {
      vm.updateHistoryFilter(
        WithdrawalHistoryFilter(
          status: initialStatus,
          currency: vm.selectedCurrency,
        ),
      );
    } else {
      vm.clearHistoryFilters();
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: WithdrawalHistoryScreen(
            onCheckEligibility: () => _showWithdrawalTypeSheet(context, vm),
            onContactSupport: onContactSupport,
          ),
        ),
      ),
    );
  }
}

class _WithdrawalsHeroCard extends StatelessWidget {
  const _WithdrawalsHeroCard({
    required this.selectedCurrency,
    required this.eligibleProfit,
    required this.onCurrencyChanged,
    required this.onWithdrawTap,
    required this.onHistoryTap,
    required this.onAccountsTap,
  });

  final AppCurrency selectedCurrency;
  final double? eligibleProfit;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final VoidCallback onWithdrawTap;
  final VoidCallback onHistoryTap;
  final VoidCallback onAccountsTap;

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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: AppSpacing.iconBadgeSize,
                              height: AppSpacing.iconBadgeSize,
                              decoration: BoxDecoration(
                                color: colors.heroSurface,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                border: Border.all(
                                  color: colors.heroBorder,
                                  width: AppSpacing.borderHairline,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.arrow_upward_rounded,
                                size: AppSpacing.iconSm,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: Text(
                                'Withdrawals',
                                style: typography.appBarTitle.copyWith(
                                  color: colors.onPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _HeroCurrencyToggle(
                        selectedCurrency: selectedCurrency,
                        onCurrencyChanged: onCurrencyChanged,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Eligible profit · ${selectedCurrency.code}',
                    style: typography.bodyMuted.copyWith(
                      color: colors.heroTextMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppFormatters.formatCurrency(
                        eligibleProfit,
                        currency: selectedCurrency,
                      ),
                      style: typography.financialHero.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Text(
                      'Manage eligible withdrawals and follow every request.',
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Withdraw',
                          icon: Icons.arrow_upward_rounded,
                          emphasized: true,
                          onTap: onWithdrawTap,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'History',
                          icon: Icons.receipt_long_rounded,
                          onTap: onHistoryTap,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Accounts',
                          icon: Icons.account_balance_outlined,
                          onTap: onAccountsTap,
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

class _WithdrawalStatCard extends StatelessWidget {
  const _WithdrawalStatCard({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String label;
  final String value;
  final String subtitle;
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: AppSpacing.iconBadgeSize,
                height: AppSpacing.iconBadgeSize,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: AppSpacing.iconSm,
                  color: iconColor,
                ),
              ),
              if (onTap != null) _CardArrowChip(onTap: onTap),
            ],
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

class _CompletedPayoutsCard extends StatelessWidget {
  const _CompletedPayoutsCard({
    required this.amountText,
    required this.subtitle,
    required this.onTap,
  });

  final String amountText;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      elevated: true,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: AppSpacing.iconBadgeSize,
            height: AppSpacing.iconBadgeSize,
            decoration: BoxDecoration(
              color: colors.successSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: AppSpacing.iconSm,
              color: colors.success,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Completed withdrawals', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  style: typography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(amountText, style: typography.financialRow),
          const SizedBox(width: AppSpacing.sm),
          _CardArrowChip(onTap: onTap),
        ],
      ),
    );
  }
}

class _ElevatedActionRow extends StatelessWidget {
  const _ElevatedActionRow({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            Container(
              width: AppSpacing.iconBadgeSize,
              height: AppSpacing.iconBadgeSize,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: AppSpacing.iconSm, color: iconColor),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: typography.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle,
                    style: typography.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _CardArrowChip(onTap: onTap),
          ],
        ),
      ),
    );
  }
}

class _CardArrowChip extends StatelessWidget {
  const _CardArrowChip({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: Container(
        width: AppSpacing.avatarSm,
        height: AppSpacing.avatarSm,
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: colors.border,
            width: AppSpacing.borderHairline,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.north_east_rounded,
          size: AppSpacing.iconXs,
          color: colors.textPrimary,
        ),
      ),
    );
  }
}

class _LoadingWithdrawalsView extends StatelessWidget {
  const _LoadingWithdrawalsView({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Loading withdrawals', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Retrieving the latest request status.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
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
                    Icons.sync_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Checking your records...',
                        style: typography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Your account balances are unchanged.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const XfxStateView(kind: XfxStateKind.loading, compact: true),
          const Spacer(),
          XfxButton(
            label: 'Refresh',
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

/// Reusable network error view matching `Withdrawal network error.png`.
class WithdrawalNetworkErrorView extends StatelessWidget {
  const WithdrawalNetworkErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Couldn't load withdrawals", style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Check your connection and try again.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppSpacing.iconBadgeSize,
                  height: AppSpacing.iconBadgeSize,
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.wifi_off_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.warning,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your records are safe', style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Do not resubmit an existing request. Refresh to confirm its current status.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Try again',
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// Reusable server error view matching `Withdrawal server error.png`.
class WithdrawalServerErrorView extends StatelessWidget {
  const WithdrawalServerErrorView({
    super.key,
    required this.onRetry,
    this.onContactSupport,
  });

  final VoidCallback onRetry;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Requests temporarily unavailable',
            style: typography.pageTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'We could not load withdrawal records. Do not submit a duplicate request; reload your history to check its status.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: AppSpacing.iconBadgeSize,
                  height: AppSpacing.iconBadgeSize,
                  decoration: BoxDecoration(
                    color: colors.errorSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.error,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Your wallet balance and eligible funds remain visible.',
                    style: typography.bodyMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Reload history',
            onPressed: onRetry,
          ),
          if (onContactSupport != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Help and support',
              variant: XfxButtonVariant.secondary,
              onPressed: onContactSupport,
            ),
          ],
        ],
      ),
    );
  }
}

/// Reusable access restricted view matching `Withdrawal access restricted.png`.
class WithdrawalAccessRestrictedView extends StatelessWidget {
  const WithdrawalAccessRestrictedView({
    super.key,
    this.onContactSupport,
  });

  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('This action needs review', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'A security or verification requirement prevents this request. You can still view financial records. Contact support for help.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: AppSpacing.iconBadgeSize,
                  height: AppSpacing.iconBadgeSize,
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.verified_user_outlined,
                    size: AppSpacing.iconSm,
                    color: colors.warning,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Your wallet balance and eligible funds remain visible.',
                    style: typography.bodyMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Contact support',
            onPressed: onContactSupport ?? () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}
