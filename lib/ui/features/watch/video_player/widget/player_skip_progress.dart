import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_landscape_controls.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_seek_burst.dart';

/// A skip from one place in the video to another.
typedef SkipProgress = ({Duration from, Duration to, Duration duration});

/// The landscape dock's seek row by itself, on the very same spot: the dock
/// fades out around it, and the line glides to where the skip leads.
class PlayerSkipProgress extends StatelessWidget {
  const PlayerSkipProgress({super.key, required this.progress});

  final SkipProgress progress;

  double _part(Duration at) {
    final total = progress.duration.inMilliseconds;
    return total <= 0 ? 0 : (at.inMilliseconds / total).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, .3, .6, 1],
          colors: [
            Color(0x00000000),
            Color(0x33000000),
            Color(0x8C000000),
            Color(0xCC000000),
          ],
        ),
      ),
      child: Padding(
        padding:
            landscapeInsets(context) +
            const EdgeInsets.fromLTRB(
              kLandscapeEdge,
              72,
              kLandscapeEdge,
              kLandscapeDockRow,
            ),
        child: SizedBox(
          height: kLandscapeSeekRow,
          child: Row(
            children: [
              PlayerTime(playerTime(progress.to)),
              const SizedBox(width: 12),
              Expanded(
                child: TweenAnimationBuilder(
                  tween: Tween(
                    begin: _part(progress.from),
                    end: _part(progress.to),
                  ),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : PlayerSeekBurst.run,
                  curve: Curves.easeOutCubic,
                  builder: (context, part, _) => _Line(part: part),
                ),
              ),
              const SizedBox(width: 12),
              PlayerTime(playerTime(progress.duration)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.part});

  final double part;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: SizedBox(
      height: 4,
      child: ColoredBox(
        color: const Color(0x4DFFFFFF),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: part,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.theme.colors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    ),
  );
}
