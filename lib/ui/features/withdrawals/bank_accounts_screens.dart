import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'withdrawal_formatters.dart';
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

    final defaultOrSelected = _selected ??
        (accounts.isEmpty
            ? null
            : accounts.firstWhere(
                (a) => a.isDefault,
                orElse: () => accounts.first,
              ));

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Payout accounts', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Manage your verified bank accounts.',
              style: typography.bodyMuted,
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
                          ? XfxStateView(
                              kind: XfxStateKind.empty,
                              title: 'No payout accounts yet',
                              message:
                                  'Add a verified bank account held in your legal name.',
                              actionLabel: 'Add bank account',
                              onAction: () => _openAddBank(context, vm),
                            )
                          : ListView(
                              children: [
                                if (defaultOrSelected != null) ...[
                                  XfxCard(
                                    onTap: widget.selectionMode
                                        ? () => Navigator.of(context)
                                            .pop(defaultOrSelected)
                                        : null,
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
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                ...accounts
                                    .where((a) => a.id != defaultOrSelected?.id)
                                    .map(
                                      (account) => XfxNavRow(
                                        title:
                                            '${account.bankName} · ${account.maskedNumber}',
                                        subtitle:
                                            '${account.accountName} · ${account.currency.code} · ${account.isVerified ? 'Verified' : 'Unverified'}',
                                        onTap: () {
                                          if (widget.selectionMode) {
                                            Navigator.of(context).pop(account);
                                          } else {
                                            setState(() => _selected = account);
                                          }
                                        },
                                      ),
                                    ),
                                if (!widget.selectionMode &&
                                    defaultOrSelected != null)
                                  XfxNavRow(
                                    title: 'Manage selected account',
                                    subtitle:
                                        'Edit, set default or remove securely',
                                    showDivider: false,
                                    onTap: () => _openManageBank(
                                      context,
                                      vm,
                                      defaultOrSelected,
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
  final _accountNumberController = TextEditingController();
  BankDirectoryItem? _selectedBank;
  late AppCurrency _currency = widget.initialCurrency;

  @override
  void dispose() {
    _accountNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WithdrawalsViewModel>();
    final typography = context.typography;
    final colors = context.colors;

    return XfxScaffold(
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
            XfxSegmentedTabs<AppCurrency>(
              items: AppCurrency.values,
              selected: _currency,
              labelBuilder: (c) => c.code,
              onChanged: (c) {
                setState(() {
                  _currency = c;
                  _selectedBank = null;
                });
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxTextField(
              label: 'Bank',
              readOnly: true,
              controller: TextEditingController(
                text: _selectedBank?.name ?? '',
              ),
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
            const SizedBox(height: AppSpacing.xxl),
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
    final chosen = await showXfxBottomSheet<BankDirectoryItem>(
      context: context,
      title: 'Select bank',
      subtitle: 'Search enabled payout institutions.',
      child: _BankSelectionSheetContent(
        currency: _currency,
        initialSelection: _selectedBank,
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _selectedBank = chosen);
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
  final BankDirectoryItem? initialSelection;

  @override
  State<_BankSelectionSheetContent> createState() =>
      _BankSelectionSheetContentState();
}

class _BankSelectionSheetContentState
    extends State<_BankSelectionSheetContent> {
  final _searchController = TextEditingController();
  late BankDirectoryItem? _highlighted = widget.initialSelection;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;
    final query = _searchController.text.trim().toLowerCase();

    final banks = kDefaultPayoutBanks.where((b) {
      if (b.currency != widget.currency) return false;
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
        if (banks.isEmpty)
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
            constraints: const BoxConstraints(maxHeight: 280),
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
          Text(
            'Tap a bank above to continue.',
            style: typography.caption,
          ),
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

  final BankDirectoryItem bank;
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
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Account verified', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Confirm that these details belong to you.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.verifiedAccountName, style: typography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Name returned by bank verification',
                  style: typography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          XfxKeyValueRow(
            label: 'Bank',
            value: widget.bank.name,
          ),
          XfxKeyValueRow(
            label: 'Account number',
            value: _maskedNumber,
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.md),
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
      appBar: const XfxAppBar(showBrandTitle: true),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bank account saved', style: typography.pageTitle),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your verified destination is ready.',
              style: typography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            XfxCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.success,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '${account.bankName} · ${account.maskedNumber}',
                          style: typography.cardTitle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    account.isDefault
                        ? '${account.accountName} · Default payout account'
                        : account.accountName,
                    style: typography.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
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
    final typography = context.typography;

    return XfxScaffold(
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Manage payout account', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${account.bankName} · ${account.maskedNumber}',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxKeyValueRow(
            label: 'Account name',
            value: account.accountName,
          ),
          XfxKeyValueRow(
            label: 'Verification',
            value: account.isVerified ? 'Verified' : 'Pending',
          ),
          XfxNavRow(
            title: 'Set as default',
            subtitle: account.isDefault
                ? 'Currently your default account'
                : 'Tap to make this your default payout account',
            onTap: account.isDefault || vm.isManagingBank
                ? null
                : () async {
                    final ok = await vm.setDefaultBankAccount(account.id);
                    if (ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Default payout account updated.'),
                        ),
                      );
                      Navigator.of(context).pop();
                    }
                  },
          ),
          const XfxNavRow(
            title: 'Remove account',
            subtitle: 'Additional authentication required',
            showDivider: false,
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
    final typography = context.typography;

    return XfxScaffold(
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
            const SizedBox(height: AppSpacing.lg),
            XfxPinInput(
              controller: _pinController,
              length: 6,
              obscureText: true,
              label: 'Transaction PIN',
              validator: (v) => AppValidators.pin(v, length: v?.length == 6 ? 6 : 4),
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
