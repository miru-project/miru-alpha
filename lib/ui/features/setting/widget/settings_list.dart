import 'package:flutter/widgets.dart';

/// A section's scrolling column of groups, one gap everywhere.
class SettingsList extends StatelessWidget {
  const SettingsList({
    super.key,
    required this.children,
    this.isMobileLayout = false,
    this.controller,
  });

  final List<Widget> children;
  final bool isMobileLayout;
  final ScrollController? controller;

  static const double gap = 16;

  /// Desktop side inset, inside the list: scrollbar clear of the tiles.
  static const double desktopInset = 24;

  @override
  Widget build(BuildContext context) {
    final side = isMobileLayout ? 0.0 : desktopInset;
    return ListView.separated(
      controller: controller,
      // last tile clear of the floor
      padding: EdgeInsets.fromLTRB(side, 0, side, 40),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: gap),
      itemBuilder: (_, i) => children[i],
    );
  }
}
