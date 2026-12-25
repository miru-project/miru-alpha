import 'dart:math' as math;

import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';

/// Tells the [EqBars] below whether something really plays. Without one they
/// play.
class EqBarsPlayback extends InheritedWidget {
  const EqBarsPlayback({
    super.key,
    required this.playing,
    required super.child,
  });

  final bool playing;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EqBarsPlayback>()?.playing ??
      true;

  @override
  bool updateShouldNotify(EqBarsPlayback old) => old.playing != playing;
}

/// The "playing" equalizer of the active episode row: every bar on a beat of
/// its own, standing still while playback is paused.
class EqBars extends HookWidget {
  const EqBars({super.key});

  static const _loop = Duration(seconds: 4);

  /// Whole swings per loop, so the end meets the start; no two bars share one.
  static const _beats = [(7, 11, 0.0), (9, 5, 2.1), (6, 13, 4.0)];

  @override
  Widget build(BuildContext context) {
    final playing = EqBarsPlayback.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final beat = useAnimationController(duration: _loop, initialValue: .3);
    final level = useAnimationController(
      duration: const Duration(milliseconds: 250),
      initialValue: playing ? 1 : 0,
    );
    useEffect(() {
      if (playing) {
        still ? beat.stop() : beat.repeat();
        level.forward();
      } else {
        // the beat runs on until the bars are down
        level.reverse().whenComplete(beat.stop);
      }
      return null;
    }, [playing, still]);

    return CustomPaint(
      size: const Size(20, 16),
      painter: _BarsPainter(
        beat: beat,
        level: level,
        color: context.theme.colors.primaryInk,
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.beat, required this.level, required this.color})
    : super(repaint: Listenable.merge([beat, level]));

  final Animation<double> beat;
  final Animation<double> level;
  final Color color;

  static const _width = 3.0, _gap = 2.0, _low = 3.0;

  /// Paused: still bars, not three dots (those read as a menu).
  static const _rest = [.3, .6, .15];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final turn = beat.value * 2 * math.pi;
    final left = (size.width - 3 * _width - 2 * _gap) / 2;
    for (final (i, (a, b, phase)) in EqBars._beats.indexed) {
      // two swings mixed: 0..1, uneven like sound
      final v =
          .5 +
          .32 * math.sin(a * turn + phase) +
          .18 * math.sin(b * turn + phase * 2);
      final height =
          _low +
          (size.height - _low) * (_rest[i] + (v - _rest[i]) * level.value);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            left + i * (_width + _gap),
            size.height - height,
            _width,
            height,
          ),
          const Radius.circular(_width / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.color != color;
}
