import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Reports the vertical scroll offset of the scrollable beneath it.
///
/// The mobile shell drives a page title from a sliver's shrink offset; a
/// desktop page owns its scrollable (a card grid, a results list), so it wraps
/// the body in this instead and hands the same number to [CollapsingPageTitle].
///
/// Mounting resets the notifier: a page whose body swaps (the directory → the
/// results) keeps this widget's notifier while the scrollable underneath is a
/// brand-new one, and the old offset would drive the title fold of a body that
/// starts at its own top.
class ScrollOffsetReporter extends StatefulWidget {
  const ScrollOffsetReporter({
    super.key,
    required this.offset,
    required this.child,
  });

  /// Receives the live scroll offset, never below zero.
  final ValueNotifier<double> offset;
  final Widget child;

  @override
  State<ScrollOffsetReporter> createState() => _ScrollOffsetReporterState();
}

class _ScrollOffsetReporterState extends State<ScrollOffsetReporter> {
  @override
  void initState() {
    super.initState();
    widget.offset.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (metrics.axis == Axis.vertical && metrics.hasPixels) {
          widget.offset.value = metrics.pixels < 0 ? 0 : metrics.pixels;
        }
        return false;
      },
      child: widget.child,
    );
  }
}

/// A page's title block folded away as its body scrolls, handing its height
/// back to the content — the desktop counterpart of the mobile shell's
/// collapsing title sliver.
///
/// The fold is proportional to the block's own measured height, so it never
/// ends before the block is gone (which would pop the last rows out) and never
/// lags on a shorter block. The child is clipped from the bottom, top-anchored,
/// the way a sliver clips its header, and the whole height returns by the time
/// the body is back at the top of its scroll.
class CollapsingPageTitle extends StatefulWidget {
  const CollapsingPageTitle({
    super.key,
    required this.offset,
    required this.child,
  });

  /// The body's scroll offset, fed by [ScrollOffsetReporter].
  final ValueListenable<double> offset;
  final Widget child;

  @override
  State<CollapsingPageTitle> createState() => _CollapsingPageTitleState();
}

class _CollapsingPageTitleState extends State<CollapsingPageTitle> {
  final _key = GlobalKey();

  /// Unfolded height. Only measured while the block is whole, so the folded
  /// extent never feeds back into the fold ratio.
  double _height = 0;

  /// The offset this block has actually been scrolled by.
  ///
  /// The notifier is page-scoped, so a body swap (directory → results) leaves
  /// the previous body's offset in it. That value says nothing about the new
  /// body, which mounts at its own top; folding on it opened the results page
  /// with the title gone and everything shifted up by its height.
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    widget.offset.addListener(_onOffset);
    _offset = widget.offset.value;
  }

  @override
  void didUpdateWidget(CollapsingPageTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.offset, widget.offset)) {
      oldWidget.offset.removeListener(_onOffset);
      widget.offset.addListener(_onOffset);
      _offset = widget.offset.value;
    }
  }

  @override
  void dispose() {
    widget.offset.removeListener(_onOffset);
    super.dispose();
  }

  /// Ignores a stale offset on the first notification: the new body's scroll
  /// position is unknown until it reports one of its own.
  void _onOffset() {
    if (!mounted) return;
    setState(() => _offset = widget.offset.value);
  }

  @override
  Widget build(BuildContext context) {
    final offset = _offset;
    final child = KeyedSubtree(key: _key, child: widget.child);
    if (offset <= 0) {
      _scheduleMeasure();
      return child;
    }
    if (_height <= 0) return child;
    final fold = (offset / _height).clamp(0.0, 1.0);
    if (fold >= 1) return const SizedBox.shrink();
    return ClipRect(
      child: Align(
        alignment: Alignment.topLeft,
        heightFactor: 1 - fold,
        child: child,
      ),
    );
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      if (box.size.height == _height) return;
      setState(() => _height = box.size.height);
    });
  }
}
