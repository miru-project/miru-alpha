import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_skip_progress.dart';

/// One run of skips to the same side; more taps add up ("+30s").
@immutable
class SeekBurst {
  const SeekBurst({
    required this.forward,
    required this.seconds,
    this.taps = 1,
  });

  /// [previous] is the run still on screen, if any.
  factory SeekBurst.after(
    SeekBurst? previous, {
    required bool forward,
    required int step,
  }) {
    final run = previous?.forward == forward ? previous : null;
    return SeekBurst(
      forward: forward,
      seconds: (run?.seconds ?? 0) + step,
      taps: (run?.taps ?? 0) + 1,
    );
  }

  final bool forward;
  final int seconds;
  final int taps;
}

/// Skip feedback on the tapped side: the transport's glass disc with lucide's
/// fast-forward / rewind running in the seek direction over the seconds so
/// far, and, given [progress], the line gliding to the new place. Calls
/// [onDone] once faded out.
class PlayerSeekBurst extends HookWidget {
  const PlayerSeekBurst({
    super.key,
    required this.burst,
    required this.onDone,
    this.progress,
    this.compact = false,
  });

  final SeekBurst burst;
  final VoidCallback onDone;

  /// Where the skip leads, for a canvas whose seek bar hides meanwhile.
  final SkipProgress? progress;

  /// The short portrait canvas.
  final bool compact;

  static const _hold = Duration(milliseconds: 700);

  /// Arrows, disc and line move as one.
  static const run = Duration(milliseconds: 500);

  /// Arrows passing per tap; whole, so it always rests on the stock icon.
  static const _placesPerTap = 2;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final show = useAnimationController(
      duration: const Duration(milliseconds: 160),
      reverseDuration: const Duration(milliseconds: 220),
    );
    // Places the arrows have moved on; each tap adds to wherever they are, so
    // quick taps never make them jump.
    final places = useAnimationController(upperBound: double.infinity);
    final pulse = useAnimationController(
      duration: const Duration(milliseconds: 220),
    );

    useEffect(() {
      show.forward();
      final to = burst.taps * _placesPerTap.toDouble();
      if (burst.taps == 1) places.value = 0;
      if (still) {
        places.value = to;
      } else {
        places.animateTo(to, duration: run, curve: Curves.easeOutCubic);
        if (burst.taps > 1) pulse.forward(from: 0);
      }
      final timer = Timer(_hold, () {
        show.reverse().then((_) => onDone());
      });
      return timer.cancel;
    }, [burst.forward, burst.taps]);

    final side = compact ? .62 : .5;
    return IgnorePointer(
      child: FadeTransition(
        opacity: show,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (progress case final progress?)
              PlayerSkipProgress(progress: progress),
            Align(
              // inward of the thumb that taps
              alignment: Alignment(burst.forward ? side : -side, 0),
              child: AnimatedBuilder(
                animation: Listenable.merge([show, pulse]),
                builder: (context, child) => Transform.scale(
                  scale: still
                      ? 1
                      : .88 +
                            .12 * Curves.easeOutCubic.transform(show.value) +
                            .07 * math.sin(math.pi * pulse.value),
                  child: child,
                ),
                child: _SkipDisc(burst: burst, places: places, small: compact),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkipDisc extends StatelessWidget {
  const _SkipDisc({
    required this.burst,
    required this.places,
    required this.small,
  });

  final SeekBurst burst;
  final Animation<double> places;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final FThemeData(:colors, :typography) = context.theme;
    return Container(
      width: small ? 72 : 96,
      height: small ? 72 : 96,
      decoration: const BoxDecoration(
        color: kPlayerDisc,
        shape: BoxShape.circle,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconTheme(
            data: IconThemeData(
              size: small ? 26 : 36,
              color: colors.foreground,
            ),
            child: _RunningArrows(forward: burst.forward, places: places),
          ),
          Text(
            '${burst.forward ? '+' : '−'}${burst.seconds}s',
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: (small ? typography.body.xs : typography.body.sm).copyWith(
              color: colors.foreground,
              fontWeight: FontWeight.w600,
              height: 1.25,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _RunningArrows extends StatelessWidget {
  const _RunningArrows({required this.forward, required this.places});

  final bool forward;
  final Animation<double> places;

  @override
  Widget build(BuildContext context) {
    final IconThemeData(:size, :color) = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(size!),
      painter: _ArrowsPainter(forward: forward, places: places, color: color!),
    );
  }
}

/// Lucide's fast-forward, its two arrows on a belt: per place the front one
/// leaves and a new one follows. At every whole place it is the stock icon.
class _ArrowsPainter extends CustomPainter {
  _ArrowsPainter({
    required this.forward,
    required this.places,
    required this.color,
  }) : super(repaint: places);

  final bool forward;
  final Animation<double> places;
  final Color color;

  /// One arrow of lucide `fast-forward`, on its 24 grid.
  static final _arrow = Path()
    ..moveTo(2, 6)
    ..arcToPoint(const Offset(5.414, 4.586), radius: const Radius.circular(2))
    ..lineTo(11.414, 10.586)
    ..arcToPoint(const Offset(11.414, 13.414), radius: const Radius.circular(2))
    ..lineTo(5.414, 19.414)
    ..arcToPoint(const Offset(2, 18), radius: const Radius.circular(2))
    ..close();
  static const _pitch = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    // rewind is the mirror image
    if (!forward) {
      canvas.translate(24, 0);
      canvas.scale(-1, 1);
    }
    final p = places.value % 1;
    for (var place = -1; place <= 1; place++) {
      final at = place + p;
      // full on places 0..1, gone one place further out
      final alpha = (at < 0 ? 1 + at : (at > 1 ? 2 - at : 1.0)).clamp(0.0, 1.0);
      if (alpha == 0) continue;
      canvas.drawPath(
        _arrow.shift(Offset(at * _pitch, 0)),
        Paint()
          ..color = color.withValues(alpha: color.a * alpha * alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ArrowsPainter old) =>
      old.forward != forward || old.color != color;
}
