import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Five-tab bottom navigation shell matching Figma (`Home`, `Investments`,
/// `Wallet`, `Activity`, `Profile`).
class XfxBottomNavShell extends StatelessWidget {
  const XfxBottomNavShell({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.child,
    this.topBanner,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final Widget child;
  final Widget? topBanner;

  static const _items = [
    (label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home_rounded),
    (
      label: 'Investments',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
    ),
    (
      label: 'Wallet',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
    ),
    (
      label: 'Activity',
      icon: Icons.dehaze_rounded,
      activeIcon: Icons.dehaze_rounded,
    ),
    (
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.background,
      body: topBanner == null
          ? child
          : Column(
              children: [
                SafeArea(bottom: false, child: topBanner!),
                Expanded(child: child),
              ],
            ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.background,
          border: Border(
            top: BorderSide(
              color: colors.border,
              width: AppSpacing.borderHairline,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: AppSpacing.navBarHeight,
            child: Row(
              children: List.generate(_items.length, (index) {
                final item = _items[index];
                final selected = index == currentIndex;
                final color = selected ? colors.primary : colors.textSecondary;

                return Expanded(
                  child: InkWell(
                    onTap: () => onTap(index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          selected ? item.activeIcon : item.icon,
                          size: AppSpacing.iconMd,
                          color: color,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          item.label,
                          style:
                              (selected
                                      ? typography.navLabelActive
                                      : typography.navLabel)
                                  .copyWith(color: color),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
