import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';

/// Two-stage swipe: dragging left only uncovers a destructive button, however
/// far or fast; the button's tap is what runs [onAction].
///
/// Rows sharing [openRow] keep at most one open. Tapping the open row, or
/// scrolling, closes it.
class SwipeReveal extends HookWidget {
  const SwipeReveal({
    super.key,
    required this.id,
    required this.openRow,
    required this.icon,
    required this.label,
    required this.onAction,
    this.enabled = true,
    this.actionWidth = 88,
    this.borderRadius = BorderRadius.zero,
    required this.child,
  });

  /// This row's value in [openRow].
  final Object id;
  final ValueNotifier<Object?> openRow;
  final IconData icon;
  final String label;
  final VoidCallback onAction;

  /// Off: no swipe, and an open row closes.
  final bool enabled;
  final double actionWidth;

  /// The child's corners, so the button stays inside a card's shape.
  final BorderRadiusGeometry borderRadius;
  final Widget child;

  static const _flingVelocity = 300.0;

  @override
  Widget build(BuildContext context) {
    // 0 closed, 1 open
    final reveal = useAnimationController(
      duration: const Duration(milliseconds: 200),
    );
    void settle(bool open) {
      if (open) {
        openRow.value = id;
      } else if (openRow.value == id) {
        openRow.value = null;
      }
      reveal.animateTo(open ? 1 : 0, curve: Curves.easeOutCubic);
    }

    // another row opened
    useEffect(() {
      void sync() {
        if (openRow.value != id && reveal.value > 0) {
          reveal.animateTo(0, curve: Curves.easeOutCubic);
        }
      }

      openRow.addListener(sync);
      return () => openRow.removeListener(sync);
    }, [openRow, id]);

    // Every scroller above: a shrink-wrapped list never scrolls itself.
    final scrolling = <ValueNotifier<bool>>[];
    var scroller = Scrollable.maybeOf(context);
    while (scroller != null) {
      scrolling.add(scroller.position.isScrollingNotifier);
      scroller = Scrollable.maybeOf(scroller.context);
    }
    useEffect(() {
      void close() {
        if (scrolling.any((s) => s.value) && reveal.value > 0) settle(false);
      }

      for (final s in scrolling) {
        s.addListener(close);
      }
      return () {
        for (final s in scrolling) {
          s.removeListener(close);
        }
      };
    }, [openRow, id, ...scrolling]);

    useEffect(() {
      if (!enabled && reveal.value > 0) settle(false);
      return null;
    }, [enabled]);

    final colors = context.theme.colors;
    final action = FTappable(
      // no bounce: the fill would shrink off the row's edges
      style: .delta(motion: .delta(bounceTween: FTappableMotion.noBounceTween)),
      onPress: () {
        settle(false);
        onAction();
      },
      semanticsLabel: label,
      child: ColoredBox(
        color: colors.destructive,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: colors.destructiveForeground),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: context.theme.typography.body.xs.copyWith(
                    color: colors.destructiveForeground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: !enabled ? null : (_) => reveal.stop(),
      onHorizontalDragUpdate: !enabled
          ? null
          : (d) => reveal.value -= (d.primaryDelta ?? 0) / actionWidth,
      onHorizontalDragCancel: !enabled
          ? null
          : () => settle(reveal.value > 0.5),
      onHorizontalDragEnd: !enabled
          ? null
          : (d) {
              final v = d.primaryVelocity ?? 0;
              settle(v.abs() > _flingVelocity ? v < 0 : reveal.value > 0.5);
            },
      child: ClipRRect(
        borderRadius: borderRadius,
        child: AnimatedBuilder(
          animation: reveal,
          child: child,
          builder: (context, child) {
            final shift = reveal.value * actionWidth;
            return Stack(
              fit: StackFit.passthrough,
              children: [
                Transform.translate(
                  offset: Offset(-shift, 0),
                  child: GestureDetector(
                    // open: the row's own taps wait, a tap closes
                    behavior: HitTestBehavior.opaque,
                    onTap: shift > 0 ? () => settle(false) : null,
                    child: AbsorbPointer(absorbing: shift > 0, child: child),
                  ),
                ),
                if (shift > 0)
                  Positioned(
                    top: 0,
                    bottom: 0,
                    right: shift - actionWidth,
                    width: actionWidth,
                    child: action,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
