import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Clean text-tab bar matching Figma's `NGN | USD`, `Active · 2 | Matured · 1 | History`,
/// and `1W | 1M | 3M | All` controls.
class XfxSegmentedTabs<T> extends StatelessWidget {
  const XfxSegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
  });

  final List<T> items;
  final T selected;
  final String Function(T item) labelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Row(
      children: items.map((item) {
        final isSelected = item == selected;
        return Expanded(
          child: InkWell(
            onTap: () => onChanged(item),
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                labelBuilder(item),
                textAlign: TextAlign.center,
                style: isSelected
                    ? typography.tabLabelActive
                    : typography.tabLabel,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
