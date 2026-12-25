import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:fvp/fvp.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_seek_burst.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:volume_controller/volume_controller.dart';

/// Pulling the picture down off its page: global finger places, then the
/// vertical speed it was let go with.
typedef PlayerPullDown = ({
  ValueChanged<Offset> start,
  ValueChanged<Offset> move,
  ValueChanged<double> end,
});

class MobileGestureOverlay extends HookConsumerWidget {
  const MobileGestureOverlay({
    super.key,
    required this.vidPr,
    this.child,
    this.controls,
    this.onPullDown,
  });

  final VideoPlayerNotifierProvider vidPr;
  final Widget? child;

  /// Sits over the gestures, not inside them: in there every button waits
  /// 300 ms for a second tap. Its empty parts must let taps through.
  final Widget? controls;

  /// Null where the picture stays put; the outer fifths keep their dials.
  final PlayerPullDown? onPullDown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentVolume = useState(0.0);
    // fvp brightness is a video-effect offset: 0 = default, -1..1 range.
    // It only shades the video surface, never the system.
    final currentBrightness = useState(0.0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      VolumeController.instance.getVolume().then((value) {
        currentVolume.value = value;
      });
    });
    final pullFrom = useRef<Offset?>(null);
    final pulling = useRef(false);
    final isSeeking = useState(false);
    final isBrightness = useState(false);
    final isVolume = useState(false);

    // Hold-to-3x is a bare-video gesture: with the chrome up the same hold
    // is how the user grabs the seekbar — the long-press recognizer both
    // raced the speed mid-scrub and stole still holds from the slider
    // (dead drags). Unregistered while the chrome or the lock is on, so it
    // never enters the arena against the scrubber.
    final showControls = ref.watch(vidPr.select((s) => s.showControls));
    final holdSpeedEnabled =
        !showControls && !ref.watch(vidPr.select((s) => s.locked));

    final dragDuration = useState(Duration.zero);
    final dragPosition = useState(Duration.zero);
    // True between a hold-speed boost's start and its end: the effect below
    // uses it to restore the rate if the hold is torn down mid-gesture.
    final speedBoosted = useState(false);
    // The speed to go back to: the viewer's own, not 1x.
    final speedBeforeHold = useRef(1.0);
    // The skip run on screen, and where it has got to: a quick next tap adds
    // to that, not to a position the engine has yet to report.
    final seekBurst = useState<SeekBurst?>(null);
    final skipTarget = useRef(Duration.zero);
    final skipFrom = useRef(Duration.zero);
    final seekStep = MiruSettings.getSettingSync<int>(
      SettingKey.playerSeekStep,
    );
    final c = ref.read(vidPr.notifier);
    // Also reached by every plain tap (a tap cancels the long press), so it
    // only acts on a hold that really started.
    void endBoost() {
      if (!speedBoosted.value) return;
      speedBoosted.value = false;
      c.setSpeed(speedBeforeHold.value);
    }

    final duration = ref.watch(vidPr.select((s) => s.duration));
    final position = ref.watch(vidPr.select((s) => s.position));
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    void skip(bool forward) {
      final running = seekBurst.value?.forward == forward;
      var to =
          (running ? skipTarget.value : position) +
          Duration(seconds: forward ? seekStep : -seekStep);
      if (duration > Duration.zero && to > duration) to = duration;
      if (to < Duration.zero) to = Duration.zero;
      if (!running) skipFrom.value = position;
      skipTarget.value = to;
      context.theme.hapticFeedback.selectionClick();
      // the read-out needs the place the prev / next discs stand on
      c.setShowControls(false);
      c.seek(to);
      seekBurst.value = SeekBurst.after(
        seekBurst.value,
        forward: forward,
        step: seekStep,
      );
    }

    // A quality / mirror switch builds a fresh player starting at the mdk
    // default (0). Re-apply the tracked offset once the new stream reports a
    // duration, so the picture keeps the shade the user last set.
    useEffect(() {
      // a fresh player is already at 0
      if (duration <= Duration.zero || currentBrightness.value == 0) {
        return null;
      }
      ref
          .read(vidPr.notifier)
          .videoPlayerController
          .setBrightness(currentBrightness.value);
      return null;
    }, [vidPr, duration]);
    // The boost must never outlive its hold: if the chrome flips on
    // mid-hold (second-finger tap fires onTap) the end callback
    // unregisters and the restore never runs — reset here instead of
    // leaving the player racing at 3x. Deferred per the useEffect rule.
    useEffect(() {
      if (!holdSpeedEnabled && speedBoosted.value) {
        Future.microtask(endBoost);
      }
      return null;
    }, [holdSpeedEnabled]);
    // -1..1 offset shown as 0..100 %, the untouched picture is 50 %
    final brightness = (currentBrightness.value + 1) / 2;
    final hud = isSeeking.value
        ? PlayerHud(
            icon: Icon(
              dragDuration.value < position
                  ? FLucideIcons.rewind
                  : FLucideIcons.fastForward,
            ),
            label:
                '${playerTime(dragDuration.value)} / ${playerTime(duration)}',
          )
        : isBrightness.value
        ? PlayerHud(
            icon: const Icon(FLucideIcons.sun),
            level: brightness,
            label: '${(brightness * 100).round()}%',
          )
        : isVolume.value
        ? PlayerHud(
            icon: Icon(
              currentVolume.value == 0
                  ? FLucideIcons.volumeX
                  : FLucideIcons.volume2,
            ),
            level: currentVolume.value,
            label: '${(currentVolume.value * 100).round()}%',
          )
        : speedBoosted.value
        ? const PlayerHud(icon: Icon(FLucideIcons.fastForward), label: '3x')
        : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final isshowControll = ref.read(
              vidPr.select((s) => s.showControls),
            );
            if (isshowControll) {
              ref.read(vidPr.notifier).setShowControls(false);
              return;
            }
            ref.read(vidPr.notifier).setShowControls(true);
          },
          onDoubleTapDown: (details) {
            // A locked surface swallows playback gestures (tap only toggles
            // the chrome, which renders just the unlock pill while locked).
            if (ref.read(vidPr).locked) return;
            // 如果左边点击快退，中间暂停，右边快进
            final dx = details.localPosition.dx;
            final width = MediaQuery.of(context).size.width / 3;
            if (dx < width) {
              skip(false);
            } else if (dx > width * 2) {
              skip(true);
            } else {
              c.playOrPause();
            }
          },
          onVerticalDragStart: (details) {
            if (ref.read(vidPr).locked) return;
            isBrightness.value =
                details.localPosition.dx <
                MediaQuery.of(context).size.width / 5;
            isVolume.value =
                details.localPosition.dx >
                MediaQuery.of(context).size.width * 4 / 5;
            pullFrom.value = isBrightness.value || isVolume.value
                ? null
                : details.globalPosition;
          },
          // 左右两边上下滑动
          onVerticalDragUpdate: (details) {
            if ((onPullDown, pullFrom.value) case (final pull?, final from?)) {
              final to = details.globalPosition;
              if (!pulling.value && to.dy > from.dy) {
                pulling.value = true;
                c.setShowControls(false);
                pull.start(from);
              }
              if (pulling.value) pull.move(to);
              return;
            }
            final add = details.delta.dy / 500;
            // 如果是左边调节亮度 — fvp video-effect offset, -1..1
            if (isBrightness.value) {
              currentBrightness.value = (currentBrightness.value - add).clamp(
                -1,
                1,
              );
              ref
                  .read(vidPr.notifier)
                  .videoPlayerController
                  .setBrightness(currentBrightness.value);
              return;
            }
            // 如果是右边调节音量
            if (isVolume.value) {
              currentVolume.value = (currentVolume.value - add).clamp(0, 1);
              VolumeController.instance.setVolume(currentVolume.value);
              return;
            }
          },
          onHorizontalDragStart: (details) {
            if (ref.read(vidPr).locked) return;
            // Stream not ready (duration unknown): the accumulation clamps
            // to 0 and the preview reads 0:00 / 0:00 — no scrub to have.
            if (duration <= Duration.zero) return;
            dragPosition.value = position;
          },
          onVerticalDragCancel: () => pullFrom.value = null,
          onVerticalDragEnd: (details) {
            pullFrom.value = null;
            if (pulling.value) {
              pulling.value = false;
              onPullDown?.end(details.velocity.pixelsPerSecond.dy);
            }
            isBrightness.value = false;
            isVolume.value = false;
          },
          // 左右滑动
          onHorizontalDragUpdate: (details) {
            if (duration <= Duration.zero) return;
            double scale = 200000 / MediaQuery.of(context).size.width;
            Duration pos =
                dragPosition.value +
                Duration(milliseconds: (details.delta.dx * scale).round());
            dragPosition.value = Duration(
              milliseconds: pos.inMilliseconds.clamp(
                0,
                duration.inMilliseconds,
              ),
            );
            isSeeking.value = true;
            dragDuration.value = dragPosition.value;
            logger.info(dragPosition);
          },
          onHorizontalDragEnd: (details) {
            c.seek(dragPosition.value);
            isSeeking.value = false;
            dragDuration.value = Duration.zero;
          },
          onLongPressStart: holdSpeedEnabled
              ? (details) {
                  context.theme.hapticFeedback.selectionClick();
                  speedBeforeHold.value = ref.read(vidPr).speed;
                  speedBoosted.value = true;
                  c.setSpeed(3);
                }
              : null,
          onLongPressCancel: holdSpeedEnabled ? endBoost : null,
          onLongPressEnd: holdSpeedEnabled ? (_) => endBoost() : null,
          child: child,
        ),
        ?controls,
        if (hud != null)
          IgnorePointer(
            child: Align(alignment: const Alignment(0, -0.6), child: hud),
          ),
        if (seekBurst.value case final burst?) ...[
          PlayerSeekBurst(
            // the other side starts afresh
            key: ValueKey(burst.forward),
            burst: burst,
            onDone: () => seekBurst.value = null,
            compact: !landscape,
            progress: landscape && duration > Duration.zero
                ? (
                    from: skipFrom.value,
                    to: skipTarget.value,
                    duration: duration,
                  )
                : null,
          ),
          // while it shows, every single tap on that side skips on
          Align(
            alignment: burst.forward
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 1 / 3,
              heightFactor: 1,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => skip(burst.forward),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
