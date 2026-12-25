import 'dart:math' as math;

import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';

/// State glyph: arrow (none), spinner (preparing), clock (queued), progress
/// ring (downloading / paused / converting), alert (failed), filled
/// down-arrow (saved).
class EpisodeDownloadGlyph extends StatelessWidget {
  const EpisodeDownloadGlyph({super.key, required this.d, this.size = 18});

  final EpisodeDownload d;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final Widget child = switch (d.phase) {
      EpisodeDownloadPhase.none => Icon(
        FLucideIcons.arrowDownToLine,
        size: size,
        color: colors.mutedForeground,
      ),
      EpisodeDownloadPhase.preparing => SizedBox.square(
        dimension: size * 0.85,
        child: const FCircularProgress(),
      ),
      EpisodeDownloadPhase.queued => Icon(
        FLucideIcons.clock,
        size: size,
        color: colors.mutedForeground,
      ),
      EpisodeDownloadPhase.downloading ||
      EpisodeDownloadPhase.converting ||
      EpisodeDownloadPhase.paused => _Ring(
        size: size,
        value: d.fraction,
        paused: d.phase == EpisodeDownloadPhase.paused,
      ),
      EpisodeDownloadPhase.failed => Icon(
        FLucideIcons.circleAlert,
        size: size,
        color: colors.destructive,
      ),
      // not a check: a check means "watched" on every episode surface
      EpisodeDownloadPhase.downloaded => Icon(
        FLucideIcons.circleArrowDown,
        size: size,
        // Done, not active: a saved series is a whole column of these.
        color: colors.foreground,
      ),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: KeyedSubtree(key: ValueKey(d.phase), child: child),
    );
  }
}

/// Determinate ring; animates between reported fractions.
class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.value, required this.paused});

  final double size;
  final double? value;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value ?? 0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(
            value: v,
            track: colors.border,
            fill: paused ? colors.mutedForeground : colors.primaryInk,
          ),
          child: Center(
            child: paused
                ? Icon(
                    FLucideIcons.pause,
                    size: size * 0.45,
                    color: colors.mutedForeground,
                  )
                : Container(
                    width: size * 0.28,
                    height: size * 0.28,
                    decoration: BoxDecoration(
                      color: colors.primaryInk,
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.track, required this.fill});

  final double value;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.track != track || old.fill != fill;
}
