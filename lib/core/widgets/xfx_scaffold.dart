import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Standard XperienceFx page scaffold respecting safe areas, centralised
/// background colour, and responsive max-width constraints on tablets/desktop.
class XfxScaffold extends StatelessWidget {
  const XfxScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.bottomSheet,
    this.backgroundColor,
    this.useSafeArea = true,
    this.resizeToAvoidBottomInset = true,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? bottomSheet;
  final Color? backgroundColor;
  final bool useSafeArea;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final content = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > AppSpacing.tabletWidth) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: body,
            ),
          );
        }
        return body;
      },
    );

    return Scaffold(
      backgroundColor: backgroundColor ?? colors.background,
      appBar: appBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: bottomNavigationBar,
      bottomSheet: bottomSheet,
      body: useSafeArea ? SafeArea(child: content) : content,
    );
  }
}
