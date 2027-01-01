import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/cast/dlna_cast_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/stream_failure_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/external_player.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/play_pause_glyph.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';

/// Middle of the picture: loading or paused. Before the first picture and
/// after an error, the [WatchStage] in place of it.
class DesktopPlayerStatus extends HookConsumerWidget {
  const DesktopPlayerStatus({
    super.key,
    required this.vidPr,
    required this.meta,
    required this.epProvider,
    required this.title,
    required this.episode,
    this.stageKey,
    this.actions,
  });

  final VideoPlayerNotifierProvider vidPr;
  final ExtensionMeta meta;
  final EpisodeNotifierProvider epProvider;
  final String title;
  final String episode;

  /// The page's loading view, taken over until the video plays.
  final GlobalKey? stageKey;

  /// The page's ways on from a failure; without them only the same stream.
  final WatchActions? actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // a quality or mirror switch brings a new controller
    ref.watch(vidPr.select((s) => s.playbackEpoch));
    final playing = ref.watch(vidPr.select((s) => s.isPlaying));
    final player = ref.read(vidPr.notifier);
    final error = ref.watch(vidPr.select((s) => s.playerError));
    final asked = ref.watch(streamFailureProvider(vidPr));
    ref.listen(streamFailureProvider(vidPr), (_, next) {
      if (next.value?.cause == .file) actions?.onRetry?.call();
    });
    final mirrors = otherMirrors(
      ref.watch(vidPr.select((s) => s.v2watch)),
      player.mirrorUrl,
    );
    final started = useRef(false);
    started.value |= ref.watch(
      vidPr.select((s) => s.position > Duration.zero && !s.external),
    );
    if (ref.watch(vidPr.select((s) => s.external))) {
      return ExternalCanvas(
        vidPr: vidPr,
        epProvider: epProvider,
        title: title,
        episodeName: episode,
        onMirror: actions?.onMirror,
      );
    }
    started.value |= ref.watch(
      dlnaCastProvider.select((s) => s.castUrl != null),
    );
    if (error != null || !started.value) {
      void again() => player.retryWith(player.vidController.dataSource);
      final reload = actions?.onRetry;
      return ColoredBox(
        color: context.theme.colors.background,
        child: WatchStage(
          key: started.value ? null : stageKey,
          meta: meta,
          episode: episode,
          step: .source,
          mirrors: mirrors,
          failure: error == null || asked.isLoading ? null : asked.value,
          actions: (
            // it played: only the connection went, go on in place
            onRetry: reload == null || started.value && player.canReopen
                ? again
                : reload,
            onMirror: actions?.onMirror,
          ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: player.vidController,
      builder: (context, _) {
        final value = player.vidController.value;
        final loading = !value.isInitialized || value.isBuffering;
        // the click belongs to the picture
        return IgnorePointer(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // late: a short seek shows none
              AnimatedOpacity(
                opacity: loading ? 1 : 0,
                duration: Duration(milliseconds: loading ? 500 : 120),
                curve: loading ? const Interval(.5, 1) : Curves.linear,
                child: TickerMode(
                  enabled: loading,
                  child: const _Disc(
                    child: FCircularProgress(
                      style: .delta(
                        iconStyle: .delta(size: 28, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
              _PlayDisc(shown: !loading && !playing, playing: playing),
            ],
          ),
        );
      },
    );
  }
}

/// Settles in on pause; on play the icon morphs first, then the disc leaves.
class _PlayDisc extends StatelessWidget {
  const _PlayDisc({required this.shown, required this.playing});

  final bool shown;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: shown ? 260 : 520);
    // leaving waits for the morph
    final curve = shown
        ? Curves.easeOutCubic
        : const Interval(.45, 1, curve: Curves.easeOut);
    return AnimatedScale(
      scale: shown ? 1 : 1.5,
      duration: duration,
      curve: curve,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: duration,
        curve: curve,
        child: _Disc(
          child: PlayPauseGlyph(
            playing: playing,
            size: 28,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Keeps white readable on a bright picture.
class _Disc extends StatelessWidget {
  const _Disc({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0x99000000),
      shape: BoxShape.circle,
    ),
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
}
