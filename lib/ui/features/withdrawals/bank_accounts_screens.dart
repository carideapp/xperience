import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'withdrawals_view_model.dart';

/// Bank accounts list matching `Bank accounts.png`.
class BankAccountsScreen extends StatefulWidget {
  const BankAccountsScreen({
    super.key,
    this.selectionMode = false,
    this.filterCurrency,
  });

  final bool selectionMode;
  final AppCurrency? filterCurrency;

  @override
  State<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState extends State<BankAccountsScreen> {
  BankAccount? _selected;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    final accounts = widget.filterCurrency != null
        ? vm.bankAccountsFor(widget.filterCurrency!)
        : vm.bankAccounts;

    final defaultOrSelected =
        _selected ??
        (accounts.isEmpty
            ? null
            : accounts.firstWhere(
                (a) => a.isDefault,
                orElse: () => accounts.first,
              ));

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BankHeaderHeroCard(
              title: 'Payout accounts',
              subtitle: 'Manage your verified bank accounts.',
              badgeLabel: widget.filterCurrency != null
                  ? '${accounts.length} ${widget.filterCurrency!.code}'
                  : '${accounts.length} ${accounts.length == 1 ? 'account' : 'accounts'}',
              actionLabel: 'Add account',
              onActionTap: () => _openAddBank(context, vm),
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: vm.isLoadingBanks && accounts.isEmpty
                  ? const XfxStateView(kind: XfxStateKind.loading)
                  : vm.banksError != null && accounts.isEmpty
                  ? XfxStateView.fromException(
                      vm.banksError!,
                      onRetry: vm.retryOverview,
                    )
                  : accounts.isEmpty
                  ? XfxCard(
                      elevated: true,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: XfxStateView(
                        kind: XfxStateKind.empty,
                        compact: true,
                        title: 'No payout accounts yet',
                        message:
                            'Add a verified bank account held in your legal name.',
                        actionLabel: 'Add bank account',
                        onAction: () => _openAddBank(context, vm),
                      ),
                    )
                  : ListView(
                      children: [
                        if (defaultOrSelected != null) ...[
                          XfxCard(
                            elevated: true,
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            onTap: widget.selectionMode
                                ? () => Navigator.of(
                                      context,
                                    ).pop(defaultOrSelected)
                                : null,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                    Icons.account_balance_outlined,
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
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${defaultOrSelected.bankName} · ${defaultOrSelected.maskedNumber}',
                                              style: typography.cardTitle,
                                            ),
                                          ),
                                          if (defaultOrSelected.isDefault)
                                            const XfxStatusBadge(
                                              label: 'Default',
                                              tone: XfxBadgeTone.primary,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        '${defaultOrSelected.accountName} · ${defaultOrSelected.isVerified ? 'Verified' : 'Pending verification'}',
                                        style: typography.bodyMuted,
                                      ),
                                    ],
                                  ),
                                ),
                                if (widget.selectionMode) ...[
                                  const SizedBox(width: AppSpacing.sm),
                                  const _BankArrowChip(),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        ...accounts
                            .where((a) => a.id != defaultOrSelected?.id)
                            .map(
                              (account) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                child: XfxCard(
                                  elevated: true,
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  onTap: () {
                                    if (widget.selectionMode) {
                                      Navigator.of(context).pop(account);
                                    } else {
                                      setState(() => _selected = account);
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      Container(
                                        width: AppSpacing.iconBadgeSize,
                                        height: AppSpacing.iconBadgeSize,
                                        decoration: BoxDecoration(
                                          color: colors.infoSurface,
                                          borderRadius: BorderRadius.circular(
                                            AppSpacing.radiusMd,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          Icons.account_balance_outlined,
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
                                              '${account.bankName} · ${account.maskedNumber}',
                                              style: typography.cardTitle,
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.xxs,
                                            ),
                                            Text(
                                              '${account.accountName} · ${account.currency.code} · ${account.isVerified ? 'Verified' : 'Unverified'}',
                                              style: typography.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      const _BankArrowChip(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        if (!widget.selectionMode && defaultOrSelected != null)
                          XfxCard(
                            elevated: true,
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            onTap: () =>
                                _openManageBank(context, vm, defaultOrSelected),
                            child: Row(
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
                                    Icons.tune_rounded,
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
                                        'Manage selected account',
                                        style: typography.cardTitle,
                                      ),
                                      const SizedBox(height: AppSpacing.xxs),
                                      Text(
                                        'Edit, set default or remove securely',
                                        style: typography.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                const _BankArrowChip(),
                              ],
                            ),
                          ),
                        if (widget.selectionMode &&
                            defaultOrSelected != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Tap any account above to select it as your payout destination.',
                            style: typography.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Add bank account',
              onPressed: () => _openAddBank(context, vm),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddBank(BuildContext context, WithdrawalsViewModel vm) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: AddBankAccountScreen(
            initialCurrency: widget.filterCurrency ?? vm.selectedCurrency,
          ),
        ),
      ),
    );
  }

  void _openManageBank(
    BuildContext context,
    WithdrawalsViewModel vm,
    BankAccount account,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: ManageBankAccountScreen(account: account),
        ),
      ),
    );
  }
}

/// Add bank account screen matching `Add bank account.png`.
class AddBankAccountScreen extends StatefulWidget {
  const AddBankAccountScreen({
    super.key,
    this.initialCurrency = AppCurrency.ngn,
  });

  final AppCurrency initialCurrency;

  @override
  State<AddBankAccountScreen> createState() => _AddBankAccountScreenState();
}

class _AddBankAccountScreenState extends State<AddBankAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bankController = TextEditingController();
  final _accountNumberController = TextEditingController();
  BankDirectoryEntry? _selectedBank;
  late AppCurrency _currency = widget.initialCurrency;

  @override
  void dispose() {
    _bankController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text('Add a bank account', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Use an account held in your legal name.',
              style: typography.bodyMuted,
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
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.add_business_outlined,
                          size: AppSpacing.iconSm,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Account details',
                          style: typography.cardTitle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxSegmentedTabs<AppCurrency>(
                    items: AppCurrency.values,
                    selected: _currency,
                    labelBuilder: (c) => c.code,
                    onChanged: (c) {
                      setState(() {
                        _currency = c;
                        _selectedBank = null;
                        _bankController.clear();
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxTextField(
                    label: 'Bank',
                    readOnly: true,
                    controller: _bankController,
                    hint: 'Select bank',
                    suffix: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: colors.textSecondary,
                    ),
                    onTap: () => _openBankSelector(context),
                    validator: (_) =>
                        _selectedBank == null ? 'Select a bank.' : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxTextField(
                    label: 'Account number',
                    controller: _accountNumberController,
                    hint: '0123456789',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: (v) {
                      if (v == null || v.trim().length < 10) {
                        return 'Enter a valid 10-digit account number.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              "We'll verify the account name before you save it.",
              style: typography.bodyMuted,
            ),
            if (vm.actionError != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                message: vm.actionError!.message,
                variant: XfxBannerVariant.error,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Verify account',
              isLoading: vm.isVerifyingBankName,
              onPressed: () => _verifyAccount(context, vm),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBankSelector(BuildContext context) async {
    final vm = context.read<WithdrawalsViewModel>();
    final chosen = await showXfxBottomSheet<BankDirectoryEntry>(
      context: context,
      title: 'Select bank',
      subtitle: 'Search enabled payout institutions.',
      child: ChangeNotifierProvider.value(
        value: vm,
        child: _BankSelectionSheetContent(
          currency: _currency,
          initialSelection: _selectedBank,
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() {
        _selectedBank = chosen;
        _bankController.text = chosen.name;
      });
    }
  }

  Future<void> _verifyAccount(
    BuildContext context,
    WithdrawalsViewModel vm,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final bank = _selectedBank;
    if (bank == null) return;

    final accountNumber = _accountNumberController.text.trim();
    final verifiedName = await vm.verifyBankAccountName(
      bankCode: bank.code,
      accountNumber: accountNumber,
    );
    if (!context.mounted || verifiedName == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: AccountVerificationScreen(
            bank: bank,
            accountNumber: accountNumber,
            verifiedAccountName: verifiedName,
          ),
        ),
      ),
    );
  }
}

/// Searchable bank selection bottom sheet matching `Bank selection.png`.
class _BankSelectionSheetContent extends StatefulWidget {
  const _BankSelectionSheetContent({
    required this.currency,
    this.initialSelection,
  });

  final AppCurrency currency;
  final BankDirectoryEntry? initialSelection;

  @override
  State<_BankSelectionSheetContent> createState() =>
      _BankSelectionSheetContentState();
}

class _BankSelectionSheetContentState
    extends State<_BankSelectionSheetContent> {
  final _searchController = TextEditingController();
  late BankDirectoryEntry? _highlighted = widget.initialSelection;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<WithdrawalsViewModel>().loadBankDirectory(widget.currency);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final colors = context.colors;
    final query = _searchController.text.trim().toLowerCase();

    final allBanks = vm.bankDirectoryFor(widget.currency);
    final banks = allBanks.where((b) {
      if (query.isEmpty) return true;
      return b.name.toLowerCase().contains(query);
    }).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        XfxTextField(
          label: 'Search banks',
          controller: _searchController,
          hint: 'Search by bank name',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.md),
        if (vm.isLoadingBankDirectory && allBanks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.loading,
              title: 'Loading banks',
              message: 'Fetching supported payout institutions...',
              compact: true,
            ),
          )
        else if (vm.bankDirectoryError != null && allBanks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: XfxStateView.fromException(
              vm.bankDirectoryError!,
              compact: true,
              onRetry: () => vm.loadBankDirectory(
                widget.currency,
                forceRefresh: true,
              ),
            ),
          )
        else if (allBanks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.unavailable,
              title: 'No supported banks',
              message:
                  'No payout institutions are currently available for ${widget.currency.code}.',
              compact: true,
            ),
          )
        else if (banks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: XfxStateView(
              kind: XfxStateKind.noResults,
              title: 'No matching banks',
              message: 'No enabled payout institutions matched your search.',
              compact: true,
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: AppSpacing.sheetListMaxHeight,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: banks.length,
              itemBuilder: (context, index) {
                final bank = banks[index];
                final isSelected = _highlighted?.code == bank.code;
                return XfxNavRow(
                  title: bank.name,
                  subtitle: '${bank.currency.code} payouts',
                  showDivider: index < banks.length - 1,
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: colors.primary,
                          size: AppSpacing.iconMd,
                        )
                      : null,
                  onTap: () => setState(() => _highlighted = bank),
                );
              },
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: _highlighted != null
              ? 'Select ${_highlighted!.name}'
              : 'Select bank',
          onPressed: _highlighted == null
              ? null
              : () => Navigator.of(context).pop(_highlighted),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_highlighted == null)
          Text('Tap a bank above to continue.', style: typography.caption),
      ],
    );
  }
}

/// Account verification confirmation screen matching `Account verification.png`.
class AccountVerificationScreen extends StatefulWidget {
  const AccountVerificationScreen({
    super.key,
    required this.bank,
    required this.accountNumber,
    required this.verifiedAccountName,
  });

  final BankDirectoryEntry bank;
  final String accountNumber;
  final String verifiedAccountName;

  @override
  State<AccountVerificationScreen> createState() =>
      _AccountVerificationScreenState();
}

class _AccountVerificationScreenState extends State<AccountVerificationScreen> {
  bool _setAsDefault = true;

  String get _maskedNumber {
    if (widget.accountNumber.length <= 4) return widget.accountNumber;
    return '••••••${widget.accountNumber.substring(widget.accountNumber.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _BankHeroSummaryCard(
            icon: Icons.verified_user_outlined,
            title: 'Account verified',
            primaryText: widget.verifiedAccountName,
            badgeLabel: 'Verified',
            footnote: 'Name returned by bank verification',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Confirm that these details belong to you.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(label: 'Bank', value: widget.bank.name),
                XfxKeyValueRow(
                  label: 'Account number',
                  value: _maskedNumber,
                  showDivider: false,
                ),
                const SizedBox(height: AppSpacing.sm),
                CheckboxListTile(
                  value: _setAsDefault,
                  onChanged: (v) => setState(() => _setAsDefault = v ?? true),
                  activeColor: colors.primary,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'Set as my default payout account',
                    style: typography.body,
                  ),
                ),
              ],
            ),
          ),
          if (vm.actionError != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxBanner(
              message: vm.actionError!.message,
              variant: XfxBannerVariant.error,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Save bank account',
            isLoading: vm.isManagingBank,
            onPressed: () async {
              final saved = await vm.addBankAccount(
                bankCode: widget.bank.code,
                bankName: widget.bank.name,
                accountNumber: widget.accountNumber,
                accountName: widget.verifiedAccountName,
                currency: widget.bank.currency,
                setAsDefault: _setAsDefault,
              );
              if (!context.mounted || saved == null) return;
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => BankSavedScreen(account: saved),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Bank saved confirmation screen matching `Bank saved.png`.
class BankSavedScreen extends StatelessWidget {
  const BankSavedScreen({super.key, required this.account});

  final BankAccount account;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BankHeroSummaryCard(
              icon: Icons.check_circle_outline_rounded,
              title: 'Bank account saved',
              primaryText: '${account.bankName} · ${account.maskedNumber}',
              badgeLabel: account.isDefault ? 'Default' : 'Verified',
              footnote: 'Your verified destination is ready.',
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
                      color: colors.successSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.check_rounded,
                      size: AppSpacing.iconSm,
                      color: colors.success,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${account.bankName} · ${account.maskedNumber}',
                          style: typography.cardTitle,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          account.isDefault
                              ? '${account.accountName} · Default payout account'
                              : account.accountName,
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
              label: 'Back to payout accounts',
              onPressed: () {
                Navigator.of(context)
                  ..pop()
                  ..pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Manage bank account screen matching `Manage bank account.png`.
class ManageBankAccountScreen extends StatelessWidget {
  const ManageBankAccountScreen({super.key, required this.account});

  final BankAccount account;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          _BankHeroSummaryCard(
            icon: Icons.account_balance_outlined,
            title: 'Manage payout account',
            primaryText: '${account.bankName} · ${account.maskedNumber}',
            badgeLabel: account.isDefault
                ? 'Default'
                : (account.isVerified ? 'Verified' : 'Pending'),
            footnote: '${account.accountName} · ${account.currency.code}',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account details', style: typography.cardTitle),
                const SizedBox(height: AppSpacing.md),
                XfxKeyValueRow(label: 'Account name', value: account.accountName),
                XfxKeyValueRow(
                  label: 'Verification',
                  value: account.isVerified ? 'Verified' : 'Pending',
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                InkWell(
                  onTap: account.isDefault || vm.isManagingBank
                      ? null
                      : () async {
                          final ok = await vm.setDefaultBankAccount(account.id);
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Default payout account updated.',
                                ),
                              ),
                            );
                            Navigator.of(context).pop();
                          }
                        },
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        Container(
                          width: AppSpacing.iconBadgeSize,
                          height: AppSpacing.iconBadgeSize,
                          decoration: BoxDecoration(
                            color: colors.accentTintSurface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.star_outline_rounded,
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
                                'Set as default',
                                style: typography.cardTitle,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                account.isDefault
                                    ? 'Currently your default account'
                                    : 'Tap to make this your default payout account',
                                style: typography.caption,
                              ),
                            ],
                          ),
                        ),
                        if (!account.isDefault) ...[
                          const SizedBox(width: AppSpacing.sm),
                          const _BankArrowChip(),
                        ],
                      ],
                    ),
                  ),
                ),
                Divider(
                  height: AppSpacing.lg,
                  thickness: AppSpacing.borderHairline,
                  color: colors.border,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Container(
                        width: AppSpacing.iconBadgeSize,
                        height: AppSpacing.iconBadgeSize,
                        decoration: BoxDecoration(
                          color: colors.errorSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: AppSpacing.iconSm,
                          color: colors.error,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Remove account',
                              style: typography.cardTitle,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'Additional authentication required',
                              style: typography.caption,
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
          if (vm.actionError != null) ...[
            const SizedBox(height: AppSpacing.md),
            XfxBanner(
              message: vm.actionError!.message,
              variant: XfxBannerVariant.error,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Remove account',
            variant: XfxButtonVariant.destructive,
            onPressed: () {
              vm.clearActionError();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: RemoveBankAuthenticationScreen(account: account),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          XfxButton(
            label: 'Keep account',
            variant: XfxButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// Remove bank authentication screen matching `Remove bank authentication.png`.
class RemoveBankAuthenticationScreen extends StatefulWidget {
  const RemoveBankAuthenticationScreen({super.key, required this.account});

  final BankAccount account;

  @override
  State<RemoveBankAuthenticationScreen> createState() =>
      _RemoveBankAuthenticationScreenState();
}

class _RemoveBankAuthenticationScreenState
    extends State<RemoveBankAuthenticationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Text('Verify account removal', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Removing a payout destination requires verification.',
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
                      color: colors.errorSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: AppSpacing.iconSm,
                      color: colors.error,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.account.bankName} · ${widget.account.maskedNumber}',
                          style: typography.cardTitle,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Existing withdrawal requests are not redirected.',
                          style: typography.bodyMuted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              elevated: true,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: XfxPinInput(
                controller: _pinController,
                length: 6,
                obscureText: true,
                label: 'Transaction PIN',
                validator: (v) =>
                    AppValidators.pin(v, length: v?.length == 6 ? 6 : 4),
              ),
            ),
            if (vm.actionError != null) ...[
              const SizedBox(height: AppSpacing.md),
              XfxBanner(
                message: vm.actionError!.message,
                variant: XfxBannerVariant.error,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Verify and remove',
              variant: XfxButtonVariant.destructive,
              isLoading: vm.isManagingBank,
              onPressed: () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                final ok = await vm.removeBankAccount(
                  bankAccountId: widget.account.id,
                  transactionPin: _pinController.text.trim(),
                );
                if (ok && context.mounted) {
                  Navigator.of(context)
                    ..pop()
                    ..pop();
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            XfxButton(
              label: 'Cancel',
              variant: XfxButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _BankHeaderHeroCard extends StatelessWidget {
  const _BankHeaderHeroCard({
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.actionLabel,
    required this.onActionTap,
  });

  final String title;
  final String subtitle;
  final String badgeLabel;
  final String actionLabel;
  final VoidCallback onActionTap;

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
                  width: AppSpacing.huge * 2.8,
                  height: AppSpacing.huge * 2.8,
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
                  width: AppSpacing.huge * 2.0,
                  height: AppSpacing.huge * 2.0,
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
                          Icons.account_balance_outlined,
                          size: AppSpacing.iconSm,
                          color: colors.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: typography.appBarTitle.copyWith(
                                color: colors.onPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              subtitle,
                              style: typography.caption.copyWith(
                                color: colors.heroTextMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.heroSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: Border.all(
                            color: colors.heroBorder,
                            width: AppSpacing.borderHairline,
                          ),
                        ),
                        child: Text(
                          badgeLabel,
                          style: typography.captionStrong.copyWith(
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Material(
                        color: colors.transparent,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        child: InkWell(
                          onTap: onActionTap,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: colors.heroAccent,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: AppSpacing.iconXs,
                                  color: colors.onHeroAccent,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  actionLabel,
                                  style: typography.captionStrong.copyWith(
                                    color: colors.onHeroAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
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

class _BankHeroSummaryCard extends StatelessWidget {
  const _BankHeroSummaryCard({
    required this.icon,
    required this.title,
    required this.primaryText,
    required this.badgeLabel,
    required this.footnote,
  });

  final IconData icon;
  final String title;
  final String primaryText;
  final String badgeLabel;
  final String footnote;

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
                  width: AppSpacing.huge * 2.8,
                  height: AppSpacing.huge * 2.8,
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
                  width: AppSpacing.huge * 2.0,
                  height: AppSpacing.huge * 2.0,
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
                          icon,
                          size: AppSpacing.iconSm,
                          color: colors.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          title,
                          style: typography.cardTitle.copyWith(
                            color: colors.onPrimary,
                          ),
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
                          color: colors.heroAccent,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Text(
                          badgeLabel,
                          style: typography.captionStrong.copyWith(
                            color: colors.onHeroAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      primaryText,
                      style: typography.appBarTitle.copyWith(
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
                      footnote,
                      style: typography.caption.copyWith(
                        color: colors.heroTextMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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

class _BankArrowChip extends StatelessWidget {
  const _BankArrowChip();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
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
    );
  }
}
