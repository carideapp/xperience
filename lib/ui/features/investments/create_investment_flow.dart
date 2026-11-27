import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'investments_view_model.dart';

class CreateInvestmentFlowScreen extends StatefulWidget {
  const CreateInvestmentFlowScreen({
    super.key,
    this.onNavigateToSubscription,
    this.onNavigateToWalletDeposit,
    this.onOpenDetails,
  });

  final VoidCallback? onNavigateToSubscription;
  final VoidCallback? onNavigateToWalletDeposit;
  final void Function(InvestmentRecord investment)? onOpenDetails;

  @override
  State<CreateInvestmentFlowScreen> createState() =>
      _CreateInvestmentFlowScreenState();
}

class _CreateInvestmentFlowScreenState
    extends State<CreateInvestmentFlowScreen> {
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    final vm = context.read<InvestmentsViewModel>();
    _amountController = TextEditingController(text: vm.amountInput);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InvestmentsViewModel>();
    final sub = vm.activeSubscription;

    // Gate: if subscription is missing/expired and we're not on an outcome screen
    final isOutcomeStep =
        vm.createStep == CreateInvestmentStep.pendingAllocation ||
            vm.createStep == CreateInvestmentStep.allocationConfirmed ||
            vm.createStep == CreateInvestmentStep.allocationFailed;

    if (!isOutcomeStep && (sub == null || !sub.isActive || sub.remainingFullMonths <= 0)) {
      return XfxScaffold(
        appBar: XfxAppBar(
          title: 'Investment',
          onBack: () => Navigator.of(context).maybePop(),
        ),
        body: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text(
              'New investment unavailable',
              style: context.typography.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.md),
            const XfxBanner(
              variant: XfxBannerVariant.neutral,
              message:
                  'Your subscription has expired or your account cannot create investments. Financial records and eligible withdrawals remain accessible.',
            ),
            const SizedBox(height: AppSpacing.lg),
            if (widget.onNavigateToSubscription != null) ...[
              XfxButton(
                label: 'Review subscription',
                onPressed: widget.onNavigateToSubscription,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            XfxButton(
              label: 'View investments',
              variant: widget.onNavigateToSubscription != null
                  ? XfxButtonVariant.secondary
                  : XfxButtonVariant.primary,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      );
    }

    final title = switch (vm.createStep) {
      CreateInvestmentStep.packageSelection => 'Select package',
      CreateInvestmentStep.amountEntry =>
        vm.amountValidationError != null ? 'Check investment amount' : 'Investment amount',
      CreateInvestmentStep.durationSelection => 'Choose duration',
      CreateInvestmentStep.review => 'Review investment',
      CreateInvestmentStep.confirm => 'Confirm investment',
      CreateInvestmentStep.pendingAllocation => 'Investment',
      CreateInvestmentStep.allocationConfirmed => 'Investment created',
      CreateInvestmentStep.allocationFailed => 'Investment',
    };

    return XfxScaffold(
      appBar: XfxAppBar(
        title: title,
        onBack: () => _handleBack(context, vm),
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          switch (vm.createStep) {
            CreateInvestmentStep.packageSelection => _PackageSelectionStep(
                vm: vm,
                onExplorePackage: widget.onNavigateToSubscription,
              ),
            CreateInvestmentStep.amountEntry => _AmountEntryStep(
                vm: vm,
                controller: _amountController,
                onAddFunds: widget.onNavigateToWalletDeposit,
              ),
            CreateInvestmentStep.durationSelection =>
              _DurationSelectionStep(vm: vm),
            CreateInvestmentStep.review => _ReviewInvestmentStep(vm: vm),
            CreateInvestmentStep.confirm => _ConfirmInvestmentStep(vm: vm),
            CreateInvestmentStep.pendingAllocation =>
              _PendingAllocationStep(vm: vm),
            CreateInvestmentStep.allocationConfirmed =>
              _AllocationConfirmedStep(
                vm: vm,
                onViewInvestment: widget.onOpenDetails,
              ),
            CreateInvestmentStep.allocationFailed =>
              _AllocationFailedStep(vm: vm),
          },
        ],
      ),
    );
  }

  void _handleBack(BuildContext context, InvestmentsViewModel vm) {
    switch (vm.createStep) {
      case CreateInvestmentStep.packageSelection:
      case CreateInvestmentStep.pendingAllocation:
      case CreateInvestmentStep.allocationConfirmed:
      case CreateInvestmentStep.allocationFailed:
        Navigator.of(context).maybePop();
      case CreateInvestmentStep.amountEntry:
        vm.setCreateStep(CreateInvestmentStep.packageSelection);
      case CreateInvestmentStep.durationSelection:
        vm.setCreateStep(CreateInvestmentStep.amountEntry);
      case CreateInvestmentStep.review:
        vm.setCreateStep(CreateInvestmentStep.durationSelection);
      case CreateInvestmentStep.confirm:
        vm.setCreateStep(CreateInvestmentStep.review);
    }
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        'Step $step of 5',
        style: typography.bodyMuted.copyWith(
          color: colors.primary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _PackageSelectionStep extends StatelessWidget {
  const _PackageSelectionStep({
    required this.vm,
    this.onExplorePackage,
  });

  final InvestmentsViewModel vm;
  final VoidCallback? onExplorePackage;

  @override
  Widget build(BuildContext context) {
    final sub = vm.activeSubscription!;
    final packages = vm.packages;
    final selected = vm.selectedPackage;

    if (packages.isEmpty) {
      return XfxStateView(
        kind: XfxStateKind.unavailable,
        title: 'Packages unavailable',
        message: 'Investment packages have not been configured yet.',
        actionLabel: 'Back to investments',
        onAction: () => Navigator.of(context).maybePop(),
      );
    }

    final otherPackages =
        packages.where((p) => p.id != sub.packageId).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepIndicator(step: 1),
        ...packages.map((pkg) {
          final isSubscribed = pkg.id == sub.packageId;
          final isSelected = selected?.id == pkg.id;
          final statusText = isSubscribed
              ? (isSelected ? 'Selected' : 'Subscribed')
              : 'Not subscribed';
          final subtitle = isSubscribed
              ? 'Active subscription · Expires ${AppFormatters.formatDate(sub.expiryDate)}'
              : 'Subscribe before creating a ${pkg.name} investment';

          return XfxKeyValueRow(
            label: pkg.name,
            subtitle: subtitle,
            value: statusText,
            valueColor: isSelected
                ? context.colors.primary
                : context.colors.textSecondary,
            onTap: isSubscribed ? () => vm.selectPackage(pkg) : null,
          );
        }),
        const SizedBox(height: AppSpacing.lg),
        XfxBanner(
          variant: XfxBannerVariant.neutral,
          message:
              '${sub.remainingFullMonths} ${sub.remainingFullMonths == 1 ? 'month' : 'months'} of subscription access remain. Your investment must mature within this validity period.',
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: selected != null
              ? 'Continue with ${selected.name}'
              : 'Continue',
          onPressed: selected != null && selected.id == sub.packageId
              ? () => vm.setCreateStep(CreateInvestmentStep.amountEntry)
              : null,
        ),
        if (otherPackages.isNotEmpty && onExplorePackage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'Explore ${otherPackages.first.name}',
            variant: XfxButtonVariant.secondary,
            onPressed: onExplorePackage,
          ),
        ],
      ],
    );
  }
}

class _AmountEntryStep extends StatelessWidget {
  const _AmountEntryStep({
    required this.vm,
    required this.controller,
    this.onAddFunds,
  });

  final InvestmentsViewModel vm;
  final TextEditingController controller;
  final VoidCallback? onAddFunds;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final currency = vm.selectedCurrency;
    final available = vm.availableWalletBalance;
    final after = vm.balanceAfterAllocation;
    final validationError = vm.amountValidationError;
    final sub = vm.activeSubscription;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepIndicator(step: 2),
        XfxTextField(
          label: 'Amount · ${currency.code}',
          controller: controller,
          prefixText: currency.symbol,
          hint: '0.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          onChanged: vm.setAmountInput,
        ),
        if (validationError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            validationError,
            style: typography.bodyMuted.copyWith(color: colors.error),
          ),
          if (sub != null &&
              vm.selectedPackage != null &&
              vm.selectedPackage!.availableDurationsMonths
                  .any((d) => !vm.isDurationAllowed(d))) ...[
            const SizedBox(height: AppSpacing.md),
            XfxBanner(
              variant: XfxBannerVariant.neutral,
              message:
                  'Durations longer than ${sub.remainingFullMonths} ${sub.remainingFullMonths == 1 ? 'month' : 'months'} are unavailable because ${sub.remainingFullMonths} ${sub.remainingFullMonths == 1 ? 'month remains' : 'months remain'} on your subscription.',
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Edit amount',
            onPressed: () {
              controller.clear();
              vm.setAmountInput('');
            },
          ),
          if (onAddFunds != null) ...[
            const SizedBox(height: AppSpacing.sm),
            XfxButton(
              label: 'Add funds',
              variant: XfxButtonVariant.secondary,
              onPressed: onAddFunds,
            ),
          ],
        ] else ...[
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Available ${currency.code} wallet',
            value: AppFormatters.formatCurrency(
              available,
              currency: currency,
              decimalDigits: 0,
            ),
          ),
          XfxKeyValueRow(
            label: 'Balance after allocation',
            value: AppFormatters.formatCurrency(
              after,
              currency: currency,
              decimalDigits: 0,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const XfxBanner(
            variant: XfxBannerVariant.neutral,
            message:
                'Only confirmed available funds can be allocated. Subscription fees are separate from your investment capital.',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Choose duration',
            onPressed: vm.parsedAmount != null && vm.parsedAmount! > 0
                ? () => vm.validateAndAdvanceToDuration()
                : null,
          ),
          if (onAddFunds != null) ...[
            const SizedBox(height: AppSpacing.sm),
            XfxButton(
              label: 'Add funds',
              variant: XfxButtonVariant.secondary,
              onPressed: onAddFunds,
            ),
          ],
        ],
      ],
    );
  }
}

class _DurationSelectionStep extends StatelessWidget {
  const _DurationSelectionStep({required this.vm});

  final InvestmentsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sub = vm.activeSubscription!;
    final pkg = vm.selectedPackage;
    final durations = pkg?.availableDurationsMonths ?? const <int>[];

    if (durations.isEmpty) {
      return XfxStateView(
        kind: XfxStateKind.unavailable,
        title: 'Durations not configured',
        message: 'No investment durations are available for this package yet.',
        actionLabel: 'Back',
        onAction: () => vm.setCreateStep(CreateInvestmentStep.amountEntry),
      );
    }

    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepIndicator(step: 3),
        XfxBanner(
          variant: XfxBannerVariant.info,
          message:
              '${sub.remainingFullMonths} ${sub.remainingFullMonths == 1 ? 'month remains' : 'months remain'} on your subscription · Expires ${AppFormatters.formatDate(sub.expiryDate)}',
        ),
        const SizedBox(height: AppSpacing.md),
        ...durations.map((months) {
          final allowed = vm.isDurationAllowed(months);
          final isSelected = vm.selectedDurationMonths == months;
          final maturity = DateTime(now.year, now.month + months, now.day);

          return XfxKeyValueRow(
            label: '$months ${months == 1 ? 'month' : 'months'}',
            subtitle: allowed
                ? 'Matures ${AppFormatters.formatDate(maturity)}'
                : 'Exceeds remaining subscription validity',
            value: !allowed
                ? 'Unavailable'
                : (isSelected ? 'Selected' : 'Available'),
            valueColor: !allowed
                ? colors.textMuted
                : (isSelected ? colors.primary : colors.textPrimary),
            onTap: allowed ? () => vm.selectDuration(months) : null,
          );
        }),
        if (vm.estimatedMaturityDate != null) ...[
          XfxKeyValueRow(
            label: 'Estimated maturity',
            value: AppFormatters.formatDate(vm.estimatedMaturityDate),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Review investment',
          onPressed: vm.selectedDurationMonths != null
              ? () => vm.setCreateStep(CreateInvestmentStep.review)
              : null,
        ),
      ],
    );
  }
}

class _ReviewInvestmentStep extends StatelessWidget {
  const _ReviewInvestmentStep({required this.vm});

  final InvestmentsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final pkg = vm.selectedPackage!;
    final currency = vm.selectedCurrency;
    final amount = vm.parsedAmount!;
    final duration = vm.selectedDurationMonths!;
    final now = DateTime.now();
    final maturity = vm.estimatedMaturityDate!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepIndicator(step: 4),
        XfxKeyValueRow(label: 'Package', value: pkg.name),
        XfxKeyValueRow(
          label: 'Investment capital',
          value: AppFormatters.formatCurrency(
            amount,
            currency: currency,
            decimalDigits: 0,
          ),
        ),
        XfxKeyValueRow(label: 'Currency', value: currency.code),
        XfxKeyValueRow(
          label: 'Duration',
          value: '$duration ${duration == 1 ? 'month' : 'months'}',
        ),
        XfxKeyValueRow(
          label: 'Start date',
          value: AppFormatters.formatDate(now),
        ),
        XfxKeyValueRow(
          label: 'Maturity date',
          value: AppFormatters.formatDate(maturity),
        ),
        XfxKeyValueRow(
          label: 'Funding source',
          value: '${currency.code} wallet',
        ),
        const SizedBox(height: AppSpacing.lg),
        const XfxBanner(
          variant: XfxBannerVariant.info,
          message:
              'Capital is at risk. Returns are not guaranteed and losses may occur. Performance is platform-reported.',
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Continue to confirmation',
          onPressed: () => vm.setCreateStep(CreateInvestmentStep.confirm),
        ),
        const SizedBox(height: AppSpacing.sm),
        XfxButton(
          label: 'Edit investment',
          variant: XfxButtonVariant.secondary,
          onPressed: () => vm.setCreateStep(CreateInvestmentStep.amountEntry),
        ),
      ],
    );
  }
}

class _ConfirmInvestmentStep extends StatelessWidget {
  const _ConfirmInvestmentStep({required this.vm});

  final InvestmentsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final pkg = vm.selectedPackage!;
    final currency = vm.selectedCurrency;
    final amount = vm.parsedAmount!;
    final duration = vm.selectedDurationMonths!;
    final maturity = vm.estimatedMaturityDate!;
    final formattedAmount = AppFormatters.formatCurrency(
      amount,
      currency: currency,
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepIndicator(step: 5),
        Text('Capital to allocate', style: typography.bodyMuted),
        const SizedBox(height: AppSpacing.xs),
        Text(formattedAmount, style: typography.financialHero),
        const SizedBox(height: AppSpacing.md),
        XfxKeyValueRow(
          label: 'Package and term',
          value: '${pkg.name} · $duration ${duration == 1 ? 'month' : 'months'}',
        ),
        XfxKeyValueRow(
          label: 'Maturity',
          value: AppFormatters.formatDate(maturity),
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxCard(
          onTap: () => vm.setRiskAcknowledged(!vm.riskAcknowledged),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppSpacing.iconMd,
                height: AppSpacing.iconMd,
                child: Checkbox(
                  value: vm.riskAcknowledged,
                  activeColor: colors.primary,
                  onChanged: (val) => vm.setRiskAcknowledged(val ?? false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'I understand the risks and confirm this allocation. $formattedAmount will move from my available ${currency.code} wallet to investment capital.',
                  style: typography.bodyMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Confirm investment',
          isLoading: vm.isSubmitting,
          onPressed: vm.riskAcknowledged && !vm.isSubmitting
              ? vm.submitInvestment
              : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        XfxButton(
          label: 'Back to review',
          variant: XfxButtonVariant.secondary,
          onPressed: vm.isSubmitting
              ? null
              : () => vm.setCreateStep(CreateInvestmentStep.review),
        ),
      ],
    );
  }
}

class _PendingAllocationStep extends StatelessWidget {
  const _PendingAllocationStep({required this.vm});

  final InvestmentsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final formattedAmount = AppFormatters.formatCurrency(
      vm.parsedAmount,
      currency: vm.selectedCurrency,
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Allocation is being confirmed',
          style: typography.sectionTitle,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Your $formattedAmount allocation is being checked. It is not yet an active investment. Do not submit the same request again.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(
          label: 'Check investment history',
          onPressed: () {
            vm.setTab(InvestmentsTab.history);
            Navigator.of(context).maybePop();
          },
        ),
      ],
    );
  }
}

class _AllocationConfirmedStep extends StatelessWidget {
  const _AllocationConfirmedStep({
    required this.vm,
    this.onViewInvestment,
  });

  final InvestmentsViewModel vm;
  final void Function(InvestmentRecord investment)? onViewInvestment;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final created = vm.createdInvestment;

    if (created == null) {
      return XfxStateView(
        kind: XfxStateKind.empty,
        title: 'Investment submitted',
        message: 'Check your investments list for the latest status.',
        actionLabel: 'View investments',
        onAction: () => Navigator.of(context).maybePop(),
      );
    }

    final formattedAmount = AppFormatters.formatCurrency(
      created.initialCapital,
      currency: created.currency,
      decimalDigits: 0,
    );
    final availableAfter = vm.availableWalletBalance;
    final formattedAvailable = AppFormatters.formatCurrency(
      availableAfter,
      currency: created.currency,
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your investment is active', style: typography.sectionTitle),
        const SizedBox(height: AppSpacing.md),
        XfxBanner(
          variant: XfxBannerVariant.neutral,
          message:
              '$formattedAmount ${created.currency.code} · ${created.packageName} · ${created.durationMonths} ${created.durationMonths == 1 ? 'month' : 'months'}. Reference ${created.reference}. Maturity: ${AppFormatters.formatDate(created.maturityDate)}. Available wallet balance: $formattedAvailable.',
        ),
        const SizedBox(height: AppSpacing.lg),
        if (onViewInvestment != null) ...[
          XfxButton(
            label: 'View investment',
            onPressed: () {
              Navigator.of(context).pop();
              onViewInvestment!(created);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        XfxButton(
          label: 'View investments',
          variant: onViewInvestment != null
              ? XfxButtonVariant.secondary
              : XfxButtonVariant.primary,
          onPressed: () {
            vm.setTab(InvestmentsTab.active);
            Navigator.of(context).maybePop();
          },
        ),
      ],
    );
  }
}

class _AllocationFailedStep extends StatelessWidget {
  const _AllocationFailedStep({required this.vm});

  final InvestmentsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final err = vm.submissionError;
    final isTimeoutOrNetwork = err?.kind == AppErrorKind.network ||
        err?.kind == AppErrorKind.timeout;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTimeoutOrNetwork
              ? 'Investment not submitted'
              : 'Allocation was not completed',
          style: typography.sectionTitle,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          err?.message ??
              'Your investment was not created. Your available funds remain in your ${vm.selectedCurrency.code} wallet. Check history before retrying.',
          style: typography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (isTimeoutOrNetwork) ...[
          XfxButton(
            label: 'Check history',
            onPressed: () {
              vm.setTab(InvestmentsTab.history);
              Navigator.of(context).maybePop();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'View investments',
            variant: XfxButtonVariant.secondary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ] else ...[
          XfxButton(
            label: 'Review amount',
            onPressed: () =>
                vm.setCreateStep(CreateInvestmentStep.amountEntry),
          ),
          const SizedBox(height: AppSpacing.sm),
          XfxButton(
            label: 'View investments',
            variant: XfxButtonVariant.secondary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ],
    );
  }
}
