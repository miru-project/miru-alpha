import 'package:flutter/widgets.dart';

/// Tells a column its own width: pages size grids, sheets and gutters by
/// [MediaQuery], which is the whole screen's otherwise.
///
/// Safe-area edges the pane doesn't touch are dropped.
class PaneMedia extends StatelessWidget {
  const PaneMedia({
    super.key,
    required this.width,
    required this.child,
    this.left = true,
    this.right = true,
  });

  /// The pane's, given rather than measured: a page under a global key can't
  /// leave a [LayoutBuilder] when the screen turns.
  final double width;
  final Widget child;

  /// Whether the pane reaches the screen's left / right edge.
  final bool left;
  final bool right;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media
          .copyWith(size: Size(width, media.size.height))
          .removePadding(removeLeft: !left, removeRight: !right)
          .removeViewPadding(removeLeft: !left, removeRight: !right),
      child: child,
    );
  }
}

/// A page shown beside its list, not over it: a settings header leaves the
/// back button out, a title's shows a close button.
class PaneRoot extends InheritedWidget {
  const PaneRoot({super.key, this.active = true, required super.child});

  final bool active;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PaneRoot>()?.active ?? false;

  @override
  bool updateShouldNotify(PaneRoot oldWidget) => active != oldWidget.active;
}
