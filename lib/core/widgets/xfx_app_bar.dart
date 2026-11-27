import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Top navigation header matching the Figma brand pattern:
/// - Optional back chevron + `XperienceFx` burgundy brand label, OR
/// - Screen title + optional trailing action/back chevron.
class XfxAppBar extends StatelessWidget implements PreferredSizeWidget {
  const XfxAppBar({
    super.key,
    this.title,
    this.showBrandTitle = false,
    this.showBack = true,
    this.onBack,
    this.actions,
  });

  final String? title;
  final bool showBrandTitle;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final canPop = Navigator.of(context).canPop();

    return AppBar(
      backgroundColor: colors.background,
      elevation: AppSpacing.elevationNone,
      scrolledUnderElevation: AppSpacing.elevationNone,
      automaticallyImplyLeading: false,
      titleSpacing: AppSpacing.screenHorizontal,
      title: Row(
        children: [
          if (showBack && (canPop || onBack != null)) ...[
            InkWell(
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: Padding(
                padding: const EdgeInsets.only(
                  right: AppSpacing.sm,
                  top: AppSpacing.xs,
                  bottom: AppSpacing.xs,
                ),
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: AppSpacing.iconLg,
                  color: showBrandTitle ? colors.primary : colors.textPrimary,
                ),
              ),
            ),
          ],
          if (showBrandTitle)
            Text('XperienceFx', style: typography.brandHeader)
          else if (title != null)
            Expanded(
              child: Text(
                title!,
                style: typography.appBarTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
      actions: actions == null
          ? null
          : [
              ...actions!,
              const SizedBox(width: AppSpacing.md),
            ],
    );
  }
}
