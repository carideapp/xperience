import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'referral_view_model.dart';
import 'widgets/referral_withdraw_sheet.dart';

class ReferralDashboardScreen extends StatefulWidget {
  const ReferralDashboardScreen({
    super.key,
    required this.viewModel,
    this.onManageBankAccounts,
    this.onShareText,
  });

  final ReferralViewModel viewModel;
  final VoidCallback? onManageBankAccounts;
  final Future<void> Function(String text)? onShareText;

  @override
  State<ReferralDashboardScreen> createState() =>
      _ReferralDashboardScreenState();
}

class _ReferralDashboardScreenState extends State<ReferralDashboardScreen> {
  String? _feedbackMessage;
  XfxBannerVariant _feedbackVariant = XfxBannerVariant.success;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.viewModel.dashboard == null &&
          !widget.viewModel.isLoading) {
        widget.viewModel.loadDashboard();
      }
    });
  }

  void _showFeedback(
    String message, {
    XfxBannerVariant variant = XfxBannerVariant.success,
  }) {
    setState(() {
      _feedbackMessage = message;
      _feedbackVariant = variant;
    });
  }

  Future<void> _copyText(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    _showFeedback('$label copied to clipboard.');
  }

  Future<void> _shareReferral(ReferralDashboardData data) async {
    final shareContent = data.referralLink != null
        ? 'Join XperienceFx using my referral link: ${data.referralLink} (Code: ${data.referralCode})'
        : 'Join XperienceFx using my referral code: ${data.referralCode}';
    if (widget.onShareText != null) {
      await widget.onShareText!(shareContent);
    } else {
      await SharePlus.instance.share(ShareParams(text: shareContent));
    }
  }

  Future<void> _openWithdrawSheet({
    required WithdrawalType type,
    required AppCurrency currency,
    required double availableBalance,
  }) async {
    final record = await showReferralWithdrawSheet(
      context: context,
      viewModel: widget.viewModel,
      type: type,
      currency: currency,
      availableBalance: availableBalance,
      onManageBankAccounts: widget.onManageBankAccounts,
    );
    if (record != null && mounted) {
      _showFeedback(
        'Withdrawal request ${record.reference} submitted for review.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final data = vm.dashboard;

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(title: 'Referrals'),
          body: _buildBody(context, vm, data, colors),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ReferralViewModel vm,
    ReferralDashboardData? data,
    AppSemanticColors colors,
  ) {
    if (vm.isLoading && data == null) {
      return const XfxStateView(
        kind: XfxStateKind.loading,
        message: 'Loading referral dashboard...',
      );
    }

    if (vm.error != null && data == null) {
      return XfxStateView.fromException(
        vm.error!,
        onRetry: () => vm.loadDashboard(),
      );
    }

    if (data == null) {
      return XfxStateView(
        kind: XfxStateKind.unavailable,
        title: 'Referral dashboard unavailable',
        message: 'Unable to retrieve your referral information right now.',
        actionLabel: 'Retry',
        onAction: () => vm.loadDashboard(),
      );
    }

    final currency = vm.selectedCurrency;
    final directBucket = data.wallets.directReferral;
    final profitBucket = data.wallets.profitShare;
    final window = data.profitShareWithdrawalWindow;

    final directTx = data.directReferralTransactions
        .where((tx) => tx.currency == currency)
        .toList(growable: false);
    final profitTx = data.profitShareTransactions
        .where((tx) => tx.currency == currency)
        .toList(growable: false);

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () => vm.loadDashboard(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        children: [
          if (_feedbackMessage != null) ...[
            XfxBanner(
              message: _feedbackMessage!,
              variant: _feedbackVariant,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (!data.config.configured) ...[
            const XfxBanner(
              title: 'Referral program not configured yet',
              message:
                  'Commission rates have not been configured yet. You can still view your referral code and any existing records.',
              variant: XfxBannerVariant.warning,
            ),
            const SizedBox(height: AppSpacing.md),
          ] else if (!data.config.enabled) ...[
            const XfxBanner(
              title: 'Referral program currently paused',
              message:
                  'New referral commissions are currently paused. Existing balances remain accessible.',
              variant: XfxBannerVariant.neutral,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          _ReferralHeroCard(
            data: data,
            selectedCurrency: currency,
            onCurrencyChanged: vm.selectCurrency,
            onCopyCode: () => _copyText(data.referralCode, 'Referral code'),
            onCopyLink: data.referralLink == null
                ? null
                : () => _copyText(data.referralLink!, 'Referral link'),
            onShare: () => _shareReferral(data),
          ),
          const SizedBox(height: AppSpacing.lg),
          _EarningsSummaryCard(
            data: data,
            selectedCurrency: currency,
          ),
          const SizedBox(height: AppSpacing.lg),
          _WalletSectionCard(
            icon: Icons.bolt_rounded,
            title: 'Direct Referral Wallet',
            subtitle:
                'Earned when referred investors pay for an eligible subscription.',
            badgeLabel: 'Withdraw anytime',
            badgeTone: XfxBadgeTone.success,
            bucket: directBucket,
            currency: currency,
            canWithdraw: directBucket.availableFor(currency) > 0,
            withdrawDisabledReason: directBucket.availableFor(currency) <= 0
                ? 'No available ${currency.code} balance to withdraw.'
                : null,
            onWithdraw: () => _openWithdrawSheet(
              type: WithdrawalType.directReferral,
              currency: currency,
              availableBalance: directBucket.availableFor(currency),
            ),
            transactions: directTx,
            emptyTransactionsMessage:
                'No direct referral transactions in ${currency.code} yet.',
          ),
          const SizedBox(height: AppSpacing.lg),
          _WalletSectionCard(
            icon: Icons.pie_chart_outline_rounded,
            title: 'Profit Share Wallet',
            subtitle:
                'Earned from positive approved trading profits of your referred investors.',
            badgeLabel: !window.isConfigured
                ? 'Window not configured'
                : window.isOpen
                    ? 'Saturday window open'
                    : 'Saturdays only',
            badgeTone: !window.isConfigured
                ? XfxBadgeTone.neutral
                : window.isOpen
                    ? XfxBadgeTone.success
                    : XfxBadgeTone.warning,
            windowNotice: window.message,
            nextWindowDate: window.nextOpenAt != null && !window.isOpen
                ? AppFormatters.formatDateTime(window.nextOpenAt)
                : null,
            bucket: profitBucket,
            currency: currency,
            canWithdraw:
                window.canWithdraw && profitBucket.availableFor(currency) > 0,
            withdrawDisabledReason: !window.canWithdraw
                ? window.message
                : profitBucket.availableFor(currency) <= 0
                    ? 'No available ${currency.code} balance to withdraw.'
                    : null,
            onWithdraw: () => _openWithdrawSheet(
              type: WithdrawalType.profitShare,
              currency: currency,
              availableBalance: profitBucket.availableFor(currency),
            ),
            transactions: profitTx,
            emptyTransactionsMessage:
                'No profit share transactions in ${currency.code} yet.',
          ),
          const SizedBox(height: AppSpacing.lg),
          _ReferredUsersSection(
            referrals: data.referrals,
            currency: currency,
            hasMore: data.hasMoreReferrals,
            isLoadingMore: vm.isLoadingMore,
            onLoadMore: vm.loadMoreReferrals,
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _ReferralHeroCard extends StatelessWidget {
  const _ReferralHeroCard({
    required this.data,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
    required this.onCopyCode,
    required this.onCopyLink,
    required this.onShare,
  });

  final ReferralDashboardData data;
  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final VoidCallback onCopyCode;
  final VoidCallback? onCopyLink;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hasCode = data.referralCode.isNotEmpty;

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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Referral overview',
                          style: typography.sectionTitle.copyWith(
                            color: colors.onPrimary,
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
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStatChip(
                          label: 'Total referrals',
                          value: '${data.totalReferrals}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroStatChip(
                          label: 'Active referrals',
                          value: '${data.activeReferrals}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(
                        color: colors.heroBorder,
                        width: AppSpacing.borderHairline,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your referral code & link',
                          style: typography.caption.copyWith(
                            color: colors.heroTextMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            hasCode ? data.referralCode : 'Unavailable',
                            style: typography.financialMedium.copyWith(
                              color: colors.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          data.referralLink ??
                              'Referral link is not configured yet.',
                          style: typography.caption.copyWith(
                            color: colors.heroTextMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Copy code',
                          icon: Icons.copy_rounded,
                          onTap: hasCode ? onCopyCode : null,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Copy link',
                          icon: Icons.link_rounded,
                          onTap: onCopyLink,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _HeroActionPill(
                          label: 'Share',
                          icon: Icons.share_rounded,
                          emphasized: true,
                          onTap: hasCode ? onShare : null,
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

class _HeroStatChip extends StatelessWidget {
  const _HeroStatChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: typography.financialMedium.copyWith(
                color: colors.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            style: typography.caption.copyWith(color: colors.heroTextMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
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

    final isEnabled = onTap != null;
    final bg = emphasized
        ? (isEnabled ? colors.heroAccent : colors.heroSurface)
        : colors.heroSurface;
    final fg = emphasized
        ? (isEnabled ? colors.onHeroAccent : colors.heroTextMuted)
        : (isEnabled ? colors.onPrimary : colors.heroTextMuted);

    return Material(
      color: colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Container(
          height: AppSpacing.buttonHeightCompact,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: emphasized && isEnabled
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
                  style: typography.captionStrong.copyWith(color: fg),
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

class _EarningsSummaryCard extends StatelessWidget {
  const _EarningsSummaryCard({
    required this.data,
    required this.selectedCurrency,
  });

  final ReferralDashboardData data;
  final AppCurrency selectedCurrency;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final direct = data.wallets.directReferral;
    final profit = data.wallets.profitShare;

    return XfxCard(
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
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.card_giftcard_outlined,
                  size: AppSpacing.iconSm,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Earnings & commission rates', style: typography.cardTitle),
                    Text(
                      '${selectedCurrency.code} referral balances',
                      style: typography.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Total direct referral earnings',
            value: AppFormatters.formatCurrency(
              direct.lifetimeEarnedFor(selectedCurrency),
              currency: selectedCurrency,
            ),
          ),
          XfxKeyValueRow(
            label: 'Total profit share earnings',
            value: AppFormatters.formatCurrency(
              profit.lifetimeEarnedFor(selectedCurrency),
              currency: selectedCurrency,
            ),
          ),
          XfxKeyValueRow(
            label: 'Available direct referral balance',
            value: AppFormatters.formatCurrency(
              direct.availableFor(selectedCurrency),
              currency: selectedCurrency,
            ),
          ),
          XfxKeyValueRow(
            label: 'Available profit share balance',
            value: AppFormatters.formatCurrency(
              profit.availableFor(selectedCurrency),
              currency: selectedCurrency,
            ),
            showDivider: data.config.configured,
          ),
          if (data.config.configured) ...[
            XfxKeyValueRow(
              label: 'Direct commission rate',
              value: AppFormatters.formatPercentage(
                data.config.directCommissionPercent,
                showPlusSign: false,
              ),
            ),
            XfxKeyValueRow(
              label: 'Profit share rate',
              value: AppFormatters.formatPercentage(
                data.config.profitSharePercent,
                showPlusSign: false,
              ),
              showDivider: false,
            ),
          ],
        ],
      ),
    );
  }
}

class _WalletSectionCard extends StatelessWidget {
  const _WalletSectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.badgeTone,
    required this.bucket,
    required this.currency,
    required this.canWithdraw,
    this.withdrawDisabledReason,
    this.windowNotice,
    this.nextWindowDate,
    required this.onWithdraw,
    required this.transactions,
    required this.emptyTransactionsMessage,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final XfxBadgeTone badgeTone;
  final ReferralWalletBucket bucket;
  final AppCurrency currency;
  final bool canWithdraw;
  final String? withdrawDisabledReason;
  final String? windowNotice;
  final String? nextWindowDate;
  final VoidCallback onWithdraw;
  final List<ReferralWalletTransaction> transactions;
  final String emptyTransactionsMessage;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return XfxCard(
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(title, style: typography.cardTitle),
              ),
              const SizedBox(width: AppSpacing.xs),
              XfxStatusBadge(label: badgeLabel, tone: badgeTone),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle, style: typography.bodyMuted),
          const SizedBox(height: AppSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.formatCurrency(
                bucket.availableFor(currency),
                currency: currency,
              ),
              style: typography.financialMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Available balance · ${currency.code}',
            style: typography.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Pending withdrawals',
            value: AppFormatters.formatCurrency(
              bucket.pendingWithdrawalsFor(currency),
              currency: currency,
            ),
          ),
          XfxKeyValueRow(
            label: 'Total lifetime earnings',
            value: AppFormatters.formatCurrency(
              bucket.lifetimeEarnedFor(currency),
              currency: currency,
            ),
          ),
          XfxKeyValueRow(
            label: 'Total withdrawn',
            value: AppFormatters.formatCurrency(
              bucket.totalWithdrawnFor(currency),
              currency: currency,
            ),
            showDivider: false,
          ),
          if (windowNotice != null) ...[
            const SizedBox(height: AppSpacing.sm),
            XfxBanner(
              message: nextWindowDate != null
                  ? '$windowNotice\nNext eligible window: $nextWindowDate'
                  : windowNotice!,
              variant: badgeTone == XfxBadgeTone.success
                  ? XfxBannerVariant.success
                  : XfxBannerVariant.neutral,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Withdraw',
            onPressed: canWithdraw ? onWithdraw : null,
          ),
          if (!canWithdraw && withdrawDisabledReason != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              withdrawDisabledReason!,
              style: typography.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text('Transaction history', style: typography.cardTitle),
          const SizedBox(height: AppSpacing.sm),
          if (transactions.isEmpty)
            XfxStateView(
              kind: XfxStateKind.empty,
              compact: true,
              title: 'No transactions yet',
              message: emptyTransactionsMessage,
            )
          else
            ...transactions.asMap().entries.map((entry) {
              final tx = entry.value;
              final isLast = entry.key == transactions.length - 1;
              final formatted = AppFormatters.formatCurrency(
                tx.amount.abs(),
                currency: tx.currency,
              );
              final signed = tx.isCredit ? '+$formatted' : '-$formatted';
              return XfxKeyValueRow(
                label: tx.description.isNotEmpty ? tx.description : tx.kindLabel,
                subtitle:
                    '${AppFormatters.formatDateTime(tx.createdAt)} · ${tx.status}',
                value: signed,
                valueColor: tx.isCredit ? colors.success : colors.textPrimary,
                showDivider: !isLast,
              );
            }),
        ],
      ),
    );
  }
}

class _ReferredUsersSection extends StatelessWidget {
  const _ReferredUsersSection({
    required this.referrals,
    required this.currency,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
  });

  final List<ReferredUserSummary> referrals;
  final AppCurrency currency;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback onLoadMore;

  (String, XfxBadgeTone) _statusBadge(String raw) {
    return switch (raw.toLowerCase()) {
      'active' => ('Active', XfxBadgeTone.success),
      'expired' => ('Expired', XfxBadgeTone.warning),
      'matured' || 'completed' => ('Matured', XfxBadgeTone.primary),
      'none' || '' => ('None', XfxBadgeTone.neutral),
      _ => (raw, XfxBadgeTone.neutral),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Referred users', style: typography.sectionTitle),
            if (referrals.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colors.accentTintSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  '${referrals.length}',
                  style: typography.captionStrong.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (referrals.isEmpty)
          const XfxCard(
            elevated: true,
            child: XfxStateView(
              kind: XfxStateKind.empty,
              compact: true,
              title: 'No referrals yet',
              message:
                  'Share your referral code to invite friends and track their subscription and investment status here.',
            ),
          )
        else ...[
          ...referrals.map((ref) {
            final subBadge = _statusBadge(ref.subscriptionStatus);
            final invBadge = _statusBadge(ref.investmentStatus);

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.person_outline_rounded,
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
                                ref.referredDisplayName,
                                style: typography.cardTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Joined ${AppFormatters.formatDate(ref.registeredAt)}',
                                style: typography.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        XfxStatusBadge(
                          label: 'Subscription: ${subBadge.$1}',
                          tone: subBadge.$2,
                        ),
                        XfxStatusBadge(
                          label: 'Investment: ${invBadge.$1}',
                          tone: invBadge.$2,
                        ),
                        if (ref.selectedPackageName != null &&
                            ref.selectedPackageName!.isNotEmpty)
                          XfxStatusBadge(
                            label: ref.selectedPackageName!,
                            tone: XfxBadgeTone.primary,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    XfxKeyValueRow(
                      label: 'Eligible profits (${currency.code})',
                      value: AppFormatters.formatCurrency(
                        ref.eligibleProfitFor(currency),
                        currency: currency,
                      ),
                      showDivider: false,
                    ),
                  ],
                ),
              ),
            );
          }),
          if (hasMore) ...[
            const SizedBox(height: AppSpacing.sm),
            XfxButton(
              label: 'Load more',
              variant: XfxButtonVariant.secondary,
              isLoading: isLoadingMore,
              onPressed: onLoadMore,
            ),
          ],
        ],
      ],
    );
  }
}
