import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Tells a column its own width: pages size grids, sheets and gutters by
/// [MediaQuery], which is the whole screen's otherwise.
///
/// Safe-area edges the pane doesn't touch are dropped, down to [minInset] where
/// a pane around this one has [inset].
class PaneMedia extends StatelessWidget {
  const PaneMedia({
    super.key,
    required this.width,
    required this.child,
    this.left = true,
    this.right = true,
    this.inset = false,
  });

  /// The pane's, given rather than measured: a page under a global key can't
  /// leave a [LayoutBuilder] when the screen turns.
  final double width;
  final Widget child;

  /// Whether the pane reaches the screen's left / right edge.
  final bool left;
  final bool right;

  /// The app's pages on a tablet: the safe area is at least [minInset], and
  /// [MiruScaffold] pads its page by it. Never on a phone, nor around the rail.
  final bool inset;

  /// On top of a page's own gutter: 24 at the sides, 16 above.
  static const minInset = EdgeInsets.fromLTRB(12, 16, 12, 0);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final safe = media.padding;
    double side(double safe, double least, bool touches) {
      final kept = touches ? safe : math.min(safe, least);
      return inset ? math.max(kept, least) : kept;
    }

    return MediaQuery(
      data: media
          // first: it takes the padding along
          .removeViewPadding(removeLeft: !left, removeRight: !right)
          .copyWith(
            size: Size(width, media.size.height),
            padding: safe.copyWith(
              left: side(safe.left, minInset.left, left),
              top: side(safe.top, minInset.top, true),
              right: side(safe.right, minInset.right, right),
            ),
          ),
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
