import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'performance_analytics_view_model.dart';

/// Opens the Performance Filters bottom sheet and applies changes via
/// [viewModel.applyFilters] or [viewModel.clearFilters].
Future<void> showPerformanceFiltersSheet({
  required BuildContext context,
  required PerformanceAnalyticsViewModel viewModel,
}) {
  return showXfxBottomSheet<void>(
    context: context,
    title: 'Performance filters',
    child: _PerformanceFiltersBody(viewModel: viewModel),
  );
}

class _PerformanceFiltersBody extends StatefulWidget {
  const _PerformanceFiltersBody({required this.viewModel});

  final PerformanceAnalyticsViewModel viewModel;

  @override
  State<_PerformanceFiltersBody> createState() =>
      _PerformanceFiltersBodyState();
}

class _PerformanceFiltersBodyState extends State<_PerformanceFiltersBody> {
  late PerformanceFilterState _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.viewModel.filters;
  }

  List<({String id, String name})> get _packageOptions {
    final map = <String, String>{};
    for (final pkg in widget.viewModel.packages) {
      map[pkg.id] = pkg.name;
    }
    for (final rec in widget.viewModel.currencyRecords) {
      map.putIfAbsent(rec.packageId, () => rec.packageName);
    }
    return map.entries.map((e) => (id: e.key, name: e.value)).toList();
  }

  List<({String id, String label})> get _investmentOptions {
    final map = <String, String>{};
    for (final inv in widget.viewModel.currencyInvestments) {
      if (_draft.packageId == null || inv.packageId == _draft.packageId) {
        map[inv.id] = inv.reference;
      }
    }
    for (final rec in widget.viewModel.currencyRecords) {
      if (rec.investmentId != null &&
          (_draft.packageId == null || rec.packageId == _draft.packageId)) {
        map.putIfAbsent(
          rec.investmentId!,
          () => rec.investmentReference ?? rec.investmentId!,
        );
      }
    }
    return map.entries.map((e) => (id: e.key, label: e.value)).toList();
  }

  String _dateRangeLabel() {
    final range = _draft.dateRange;
    if (range == null) return 'All dates';
    final start = AppFormatters.formatShortDate(range.start);
    final end = AppFormatters.formatDate(range.end);
    return '$start – $end';
  }

  String _packageLabel() {
    if (_draft.packageId == null) return 'All packages';
    final match = _packageOptions.where((p) => p.id == _draft.packageId);
    return match.isNotEmpty ? match.first.name : _draft.packageId!;
  }

  String _investmentLabel() {
    if (_draft.investmentId == null) {
      if (_draft.packageId != null) {
        return 'All ${_packageLabel()} investments';
      }
      return 'All investments';
    }
    final match = _investmentOptions.where((i) => i.id == _draft.investmentId);
    return match.isNotEmpty ? match.first.label : _draft.investmentId!;
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: _draft.dateRange,
    );
    if (picked != null && mounted) {
      setState(() {
        _draft = _draft.copyWith(dateRange: picked);
      });
    }
  }

  Future<void> _pickPackage() async {
    final options = _packageOptions;
    final selected = await showXfxBottomSheet<String?>(
      context: context,
      title: 'Select package',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FilterOptionRow(
            label: 'All packages',
            isSelected: _draft.packageId == null,
            onTap: () => Navigator.of(context).pop('__ALL__'),
          ),
          for (final pkg in options)
            _FilterOptionRow(
              label: pkg.name,
              isSelected: _draft.packageId == pkg.id,
              onTap: () => Navigator.of(context).pop(pkg.id),
            ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (selected == '__ALL__') {
        _draft = _draft.copyWith(
          clearPackageId: true,
          clearInvestmentId: true,
        );
      } else {
        _draft = _draft.copyWith(
          packageId: selected,
          clearInvestmentId: true,
        );
      }
    });
  }

  Future<void> _pickInvestment() async {
    final options = _investmentOptions;
    final selected = await showXfxBottomSheet<String?>(
      context: context,
      title: 'Select investment',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FilterOptionRow(
            label: _draft.packageId != null
                ? 'All ${_packageLabel()} investments'
                : 'All investments',
            isSelected: _draft.investmentId == null,
            onTap: () => Navigator.of(context).pop('__ALL__'),
          ),
          for (final inv in options)
            _FilterOptionRow(
              label: inv.label,
              isSelected: _draft.investmentId == inv.id,
              onTap: () => Navigator.of(context).pop(inv.id),
            ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (selected == '__ALL__') {
        _draft = _draft.copyWith(clearInvestmentId: true);
      } else {
        _draft = _draft.copyWith(investmentId: selected);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FilterFieldCard(
          label: 'Date range',
          value: _dateRangeLabel(),
          onTap: _pickDateRange,
        ),
        const SizedBox(height: AppSpacing.md),
        _FilterFieldCard(
          label: 'Package',
          value: _packageLabel(),
          onTap: _pickPackage,
        ),
        const SizedBox(height: AppSpacing.md),
        _FilterFieldCard(
          label: 'Investment',
          value: _investmentLabel(),
          onTap: _pickInvestment,
        ),
        const SizedBox(height: AppSpacing.md),
        XfxCard(
          bordered: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Result', style: typography.inputLabel),
              const SizedBox(height: AppSpacing.xs),
              XfxSegmentedTabs<PerformanceResultFilter>(
                items: PerformanceResultFilter.values,
                selected: _draft.result,
                labelBuilder: (item) => item.label,
                onChanged: (item) {
                  setState(() {
                    _draft = _draft.copyWith(result: item);
                  });
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(
          label: 'Apply filters',
          onPressed: () {
            widget.viewModel.applyFilters(_draft);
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
        if (_draft.dateRange != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton(
              onPressed: () {
                setState(() {
                  _draft = _draft.copyWith(clearDateRange: true);
                });
              },
              child: Text(
                'Clear date range',
                style: typography.caption.copyWith(color: colors.primary),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FilterFieldCard extends StatelessWidget {
  const _FilterFieldCard({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxCard(
      bordered: true,
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: typography.inputLabel),
                const SizedBox(height: AppSpacing.xs),
                Text(value, style: typography.inputValue),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: AppSpacing.iconSm,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _FilterOptionRow extends StatelessWidget {
  const _FilterOptionRow({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.listItemPadding,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: typography.cardTitle.copyWith(
                      color: isSelected ? colors.primary : colors.textPrimary,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.primary,
                  ),
              ],
            ),
          ),
        ),
        Divider(color: colors.border, height: 1),
      ],
    );
  }
}
