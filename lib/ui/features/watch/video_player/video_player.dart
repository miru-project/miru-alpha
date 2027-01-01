import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/desktop_player.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/external_player.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_gesture.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_scaffold.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_theme.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_window.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/side_settings_menu.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/subtitle.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/player_keymap_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/resolved_playback.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_seek_burst.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/resume_offer.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage_canvas.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:video_player/video_player.dart';
import 'package:window_manager/window_manager.dart';

class MiruVideoPlayer extends HookConsumerWidget {
  const MiruVideoPlayer.local({
    super.key,
    required this.name,
    required this.localPath,
    required this.meta,
    required this.epProvider,
    required this.hasOriented,
    this.stageKey,
    this.actions,
  }) : value = null,
       torrent = null,
       mediaUrl = null,
       mirrorUrl = null,
       v2watch = null;

  const MiruVideoPlayer({
    super.key,
    required this.name,
    required this.value,
    required this.meta,
    required this.epProvider,
    required this.hasOriented,
    required this.mediaUrl,
    this.torrent,
    this.v2watch,
    this.mirrorUrl,
    this.stageKey,
    this.actions,
  }) : localPath = null;

  final GlobalKey? stageKey;
  final WatchActions? actions;

  final ExtensionBangumiWatch? value;
  final String name;
  final ExtensionMeta meta;
  final String? mediaUrl;
  final EpisodeNotifierProvider epProvider;
  final bool hasOriented;
  final ExtensionBangumiWatchTorrent? torrent;
  final String? localPath;
  final pb_extension.ExtensionWatch? v2watch;

  /// The mirror [value] came from.
  final String? mirrorUrl;
  @override
  Widget build(context, WidgetRef ref) {
    final screenRatio = MediaQuery.of(context).size;
    // Multi-variant masters collapse to one variant BEFORE the player
    // exists (see [useResolvedPlayback]); torrent/local skips the resolve.
    final resolveUrl = (localPath == null && torrent == null)
        ? value?.url
        : null;
    final resolved = useResolvedPlayback(
      resolveUrl,
      value?.headers ?? const {},
    );
    if (resolveUrl != null && resolved == null) {
      return WatchStageWindow(
        epProvider: epProvider,
        onClose: () => context.pop(),
        stage: WatchStage(
          key: stageKey,
          meta: meta,
          episode: ref.watch(
            epProvider.select(
              (e) => episodeLineAt(
                e.epGroup[e.selectedGroupIndex].urls,
                e.selectedEpisodeIndex,
              ),
            ),
          ),
          step: .source,
          mirrors: otherMirrors(v2watch, mirrorUrl),
          actions: actions ?? (onRetry: null, onMirror: null),
        ),
      );
    }
    final vidProvider = videoPlayerProvider(
      resolved?.playbackUrl ?? value?.url,
      headers: value?.headers,
      torrent: torrent,
      localPath: localPath,
      qualityMap: resolved?.qualityMap ?? const {},
    );

    // Session data off-band: the family key stays scalars (see
    // VideoPlayerNotifier.setSession) — the watch protobuf and the subtitle
    // list belong to the open page, not to a keyed element.
    useEffect(() {
      final notifier = ref.read(vidProvider.notifier);
      Future.microtask(
        () => notifier.setSession(
          subtitlesRaw: value?.subtitles,
          v2watch: v2watch,
          mirrorUrl: mirrorUrl,
        ),
      );
      return null;
    }, [vidProvider]);

    return Stack(
      children: [
        //video player
        Consumer(
          builder: (context, ref, child) {
            // (ratio, playbackEpoch): the epoch rebinds the VideoPlayer to
            // the fresh controller after a quality/mirror swap even when
            // the new stream's aspect ratio is unchanged.
            final (ratio, _) = ref.watch(
              vidProvider.select((s) => (s.ratio, s.playbackEpoch)),
            );
            final showSettings = ref.watch(
              vidProvider.select((s) => s.showSettings),
            );
            final fitWidth =
                !DeviceUtil.isMobile && ref.watch(playerFitWidthProvider);
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              padding: EdgeInsets.only(
                right: showSettings
                    ? (DeviceUtil.isMobileLayout(context)
                          ? MediaQuery.of(context).size.width * 0.3
                          : 400.0)
                    : 0,
              ),
              child: SizedBox.expand(
                child: FittedBox(
                  fit: fitWidth ? BoxFit.fitWidth : BoxFit.contain,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    // only the proportion counts
                    height: 1000,
                    width:
                        1000 * (ratio == 0 ? screenRatio.aspectRatio : ratio),
                    child: VideoPlayer(
                      ref.read(vidProvider.notifier).vidController,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        //subtitle text
        Consumer(
          builder: (context, ref, child) {
            final showSettings = ref.watch(
              vidProvider.select((s) => s.showSettings),
            );
            return AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: 0,
              right: showSettings
                  ? (DeviceUtil.isMobileLayout(context)
                        ? MediaQuery.of(context).size.width * 0.3
                        : 400.0)
                  : 0,
              top: 0,
              bottom: 0,
              child: VideoPlayerSubtitle(vidProvider: vidProvider),
            );
          },
        ),
        //player controls ui
        Consumer(
          builder: (context, ref, child) {
            final showSettings = ref.watch(
              vidProvider.select((s) => s.showSettings),
            );
            return AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: 0,
              right: showSettings
                  ? (DeviceUtil.isMobileLayout(context)
                        ? MediaQuery.of(context).size.width * 0.3
                        : 400.0)
                  : 0,
              top: 0,
              bottom: 0,
              child: _VideoPlayer(
                vidPr: vidProvider,
                epProvider: epProvider,
                hasOriented: hasOriented,
                meta: meta,
                name: name,
                stageKey: stageKey,
                actions: actions,
              ),
            );
          },
        ),
        // Side Settings Menu
        Consumer(
          builder: (context, ref, child) {
            final showSettings = ref.watch(
              vidProvider.select((s) => s.showSettings),
            );
            final width = DeviceUtil.isMobileLayout(context)
                ? MediaQuery.of(context).size.width * 0.3
                : 400.0;
            return AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              top: 0,
              bottom: 0,
              right: showSettings ? 0 : -width,
              width: width,
              // off screen it takes no focus
              child: ExcludeFocus(
                excluding: !showSettings,
                child: TickerMode(
                  enabled: showSettings,
                  child: DeviceUtil.isMobile
                      ? SideSettingsMenu(
                          vidPr: vidProvider,
                          epProvdier: epProvider,
                          width: width,
                          meta: meta,
                        )
                      // dark beside the picture, like the bars
                      : PlayerTheme(
                          touch: false,
                          child: SideSettingsMenu(
                            vidPr: vidProvider,
                            epProvdier: epProvider,
                            width: width,
                            meta: meta,
                            stays: true,
                          ),
                        ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _VideoPlayer extends StatefulHookConsumerWidget {
  const _VideoPlayer({
    required this.vidPr,
    required this.epProvider,
    required this.hasOriented,
    required this.meta,
    required this.name,
    this.stageKey,
    this.actions,
  });
  final GlobalKey? stageKey;
  final WatchActions? actions;
  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final bool hasOriented;
  final ExtensionMeta meta;
  final String name;
  @override
  _VideoPlayerState createState() => _VideoPlayerState();
}

class _VideoPlayerState extends ConsumerState<_VideoPlayer> {
  /// The keyboard skip run on screen, if any.
  SeekBurst? _seekBurst;

  /// Applies one keyboard seek: the configured step, clamped to the stream,
  /// with the shared burst as feedback when the setting is on.
  void _keyboardSeek(bool forward) {
    final notifier = ref.read(widget.vidPr.notifier);
    final step = MiruSettings.getSettingSync<int>(SettingKey.playerSeekStep);
    final feedback = MiruSettings.getSettingSync<bool>(
      SettingKey.playerSeekFeedback,
    );
    final duration = ref.read(widget.vidPr).duration;
    final target =
        notifier.position + Duration(seconds: forward ? step : -step);
    notifier.seek(
      target < Duration.zero
          ? Duration.zero
          : (target > duration ? duration : target),
    );
    if (!feedback) return;
    setState(() {
      _seekBurst = SeekBurst.after(_seekBurst, forward: forward, step: step);
    });
  }

  void _onKey(KeyEvent value) {
    if (value is! KeyDownEvent) return;
    switch (value.logicalKey) {
      case LogicalKeyboardKey.space:
        ref.read(widget.vidPr.notifier).playOrPause();
      case LogicalKeyboardKey.arrowRight:
        _keyboardSeek(true);
      case LogicalKeyboardKey.arrowLeft:
        _keyboardSeek(false);
      default:
    }
  }

  void _saveProgress() {
    final playback = ref.read(widget.vidPr);
    ref
        .read(widget.epProvider.notifier)
        .saveWatched(playback.position, playback.duration);
  }

  void close() {
    if (!DeviceUtil.isMobile) {
      WindowManager.instance.getCurrent()?.isAlwaysOnTop = false;
      PlayerWindow.leave();
    }
    _saveProgress();
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final focusNode = useFocusNode();
    useEffect(
      () => ref.read(widget.epProvider.notifier).onBeforeSwitch(_saveProgress),
      [widget.vidPr],
    );
    final ep = ref.watch(widget.epProvider);
    useExternalPlayer(
      ref,
      vidPr: widget.vidPr,
      epProvider: widget.epProvider,
      title: ep.name,
      episodeName:
          ep.epGroup[ep.selectedGroupIndex].urls[ep.selectedEpisodeIndex].name,
    );
    if (!DeviceUtil.isMobile) {
      return DesktopPlayer(
        vidPr: widget.vidPr,
        epProvider: widget.epProvider,
        onClose: close,
        meta: widget.meta,
        stageKey: widget.stageKey,
        actions: widget.actions,
      );
    }
    return KeyboardListener(
      focusNode: focusNode,
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          if (_seekBurst case final burst?)
            Positioned.fill(
              child: PlayerSeekBurst(
                burst: burst,
                onDone: () => setState(() => _seekBurst = null),
              ),
            ),
          MobileGestureOverlay(
            vidPr: widget.vidPr,
            child: PlayerScaffold(
              vidPr: widget.vidPr,
              epProvider: widget.epProvider,
              hasOriented: widget.hasOriented,
              close: close,
            ),
          ),
          // over the footer card
          Positioned(
            left: 20,
            bottom: 128,
            child: ResumeOffer(
              vidPr: widget.vidPr,
              epProvider: widget.epProvider,
            ),
          ),
        ],
      ),
    );
  }
}
