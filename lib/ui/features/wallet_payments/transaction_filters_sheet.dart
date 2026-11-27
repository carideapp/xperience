import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'wallet_formatters.dart';
import 'wallet_view_model.dart';

/// Bottom sheet for filtering wallet transaction history by date range,
/// transaction type, currency, and status.
Future<void> showTransactionFiltersSheet({
  required BuildContext context,
  required WalletViewModel viewModel,
}) {
  return showXfxBottomSheet<void>(
    context: context,
    title: 'Transaction filters',
    child: _TransactionFiltersSheetBody(viewModel: viewModel),
  );
}

class _TransactionFiltersSheetBody extends StatefulWidget {
  const _TransactionFiltersSheetBody({required this.viewModel});

  final WalletViewModel viewModel;

  @override
  State<_TransactionFiltersSheetBody> createState() =>
      _TransactionFiltersSheetBodyState();
}

class _TransactionFiltersSheetBodyState
    extends State<_TransactionFiltersSheetBody> {
  late DateTimeRange? _dateRange = widget.viewModel.filterDateRange;
  late final Set<TransactionType> _types =
      Set.of(widget.viewModel.filterTypes);
  late AppCurrency? _currency = widget.viewModel.filterCurrency;
  late TransactionStatus? _status = widget.viewModel.filterStatus;

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _dateRange,
    );
    if (picked != null && mounted) {
      setState(() => _dateRange = picked);
    }
  }

  String _dateRangeLabel() {
    if (_dateRange == null) return 'All dates';
    return '${AppFormatters.formatDate(_dateRange!.start)} – '
        '${AppFormatters.formatDate(_dateRange!.end)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        XfxCard(
          bordered: true,
          onTap: _pickDateRange,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Date range', style: typography.inputLabel),
                    const SizedBox(height: AppSpacing.xs),
                    Text(_dateRangeLabel(), style: typography.inputValue),
                  ],
                ),
              ),
              if (_dateRange != null)
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.textSecondary,
                  ),
                  onPressed: () => setState(() => _dateRange = null),
                )
              else
                Icon(
                  Icons.calendar_today_outlined,
                  size: AppSpacing.iconSm,
                  color: colors.textSecondary,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        XfxCard(
          bordered: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Transaction type', style: typography.inputLabel),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: TransactionType.values.map((type) {
                  final selected = _types.contains(type);
                  return FilterChip(
                    label: Text(
                      WalletTransactionLabels.shortTypeLabel(type),
                      style: typography.caption.copyWith(
                        color: selected ? colors.onPrimary : colors.textPrimary,
                      ),
                    ),
                    selected: selected,
                    selectedColor: colors.primary,
                    backgroundColor: colors.surface,
                    checkmarkColor: colors.onPrimary,
                    side: BorderSide(color: colors.border),
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _types.add(type);
                        } else {
                          _types.remove(type);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        XfxCard(
          bordered: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Currency', style: typography.inputLabel),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  _ChoiceChipItem(
                    label: 'All',
                    selected: _currency == null,
                    onSelected: () => setState(() => _currency = null),
                  ),
                  _ChoiceChipItem(
                    label: AppCurrency.ngn.code,
                    selected: _currency == AppCurrency.ngn,
                    onSelected: () =>
                        setState(() => _currency = AppCurrency.ngn),
                  ),
                  _ChoiceChipItem(
                    label: AppCurrency.usd.code,
                    selected: _currency == AppCurrency.usd,
                    onSelected: () =>
                        setState(() => _currency = AppCurrency.usd),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        XfxCard(
          bordered: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status', style: typography.inputLabel),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  _ChoiceChipItem(
                    label: 'All statuses',
                    selected: _status == null,
                    onSelected: () => setState(() => _status = null),
                  ),
                  ...TransactionStatus.values.map((s) {
                    return _ChoiceChipItem(
                      label: WalletTransactionLabels.statusLabel(s),
                      selected: _status == s,
                      onSelected: () => setState(() => _status = s),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const XfxBanner(
          variant: XfxBannerVariant.neutral,
          message: 'Filters apply to the transaction list only.',
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Apply filters',
          onPressed: () {
            widget.viewModel.applyFilters(
              dateRange: _dateRange,
              types: _types,
              currency: _currency,
              status: _status,
            );
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        XfxButton(
          label: 'Reset filters',
          variant: XfxButtonVariant.secondary,
          onPressed: () {
            widget.viewModel.clearFilters();
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

class _ChoiceChipItem extends StatelessWidget {
  const _ChoiceChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ChoiceChip(
      label: Text(
        label,
        style: typography.caption.copyWith(
          color: selected ? colors.onPrimary : colors.textPrimary,
        ),
      ),
      selected: selected,
      selectedColor: colors.primary,
      backgroundColor: colors.surface,
      side: BorderSide(color: colors.border),
      onSelected: (_) => onSelected(),
    );
  }
}
