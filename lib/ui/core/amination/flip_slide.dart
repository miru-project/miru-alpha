import 'package:flutter/rendering.dart' show RenderWrap;
import 'package:flutter/widgets.dart';

/// [ms], or zero under the OS reduce-motion setting.
Duration motionDuration(BuildContext context, int ms) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false
    ? Duration.zero
    : Duration(milliseconds: ms);

/// FLIP: when a rebuild moves this child inside its [Wrap] (reorder, add,
/// remove), it slides from the old spot instead of jumping. [popIn] fades
/// and scales a newly inserted child in — pass it only for user-driven
/// inserts so a screen's first paint stays still. A new [settleFrom] slides
/// it in from there (a drag's release point, in the [Wrap]'s coordinates).
/// Shared by Quick Access and the favorite-group sheet.
class FlipSlide extends StatefulWidget {
  const FlipSlide({
    super.key,
    required this.child,
    this.popIn = false,
    this.settleFrom,
  });

  final Widget child;
  final bool popIn;
  final Offset? settleFrom;

  @override
  State<FlipSlide> createState() => _FlipSlideState();
}

class _FlipSlideState extends State<FlipSlide> with TickerProviderStateMixin {
  late final _slide = AnimationController(vsync: this);
  late final _pop = AnimationController(vsync: this, value: 1);
  Offset? _last;
  Offset _from = Offset.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    if (widget.popIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pop
          ..duration = motionDuration(context, 180)
          ..forward(from: 0);
      });
      _pop.value = 0;
    }
  }

  @override
  void didUpdateWidget(FlipSlide old) {
    super.didUpdateWidget(old);
    if (widget.settleFrom case final from? when from != old.settleFrom) {
      _last = from;
      _from = Offset.zero;
      _pop.value = 1;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    final wrap = context.findAncestorRenderObjectOfType<RenderWrap>();
    if (box == null || wrap == null || !box.hasSize) return;
    final pos = box.localToGlobal(Offset.zero, ancestor: wrap);
    final last = _last;
    _last = pos;
    if (last == null || last == pos) return;
    final duration = motionDuration(context, 240);
    if (duration == Duration.zero) return;
    // Continue from wherever an in-flight slide currently is.
    _from = last - pos + _offset;
    _slide
      ..duration = duration
      ..forward(from: 0);
  }

  Offset get _offset =>
      _from * (1 - Curves.easeOutCubic.transform(_slide.value));

  @override
  void dispose() {
    _slide.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_slide, _pop]),
      builder: (context, child) {
        final pop = Curves.easeOutBack.transform(_pop.value);
        return Transform.translate(
          offset: _offset,
          child: Opacity(
            opacity: _pop.value,
            child: Transform.scale(scale: 0.85 + 0.15 * pop, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}
