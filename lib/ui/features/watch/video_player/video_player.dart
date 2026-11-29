import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_gesture.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_scaffold.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/side_settings_menu.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/subtitle.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/resolved_playback.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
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
  }) : value = null,
       torrent = null,
       mediaUrl = null,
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
  }) : localPath = null;

  final ExtensionBangumiWatch? value;
  final String name;
  final ExtensionMeta meta;
  final String? mediaUrl;
  final EpisodeNotifierProvider epProvider;
  final bool hasOriented;
  final ExtensionBangumiWatchTorrent? torrent;
  final String? localPath;
  final pb_extension.ExtensionWatch? v2watch;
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
    // The resolve takes one manifest fetch (~300ms): keep the canvas black
    // instead of opening the master playlist.
    if (resolveUrl != null && resolved == null) {
      return const SizedBox.expand(child: ColoredBox(color: Colors.black));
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
              child: Center(
                child: AspectRatio(
                  aspectRatio: ratio == 0
                      ? screenRatio.width / screenRatio.height
                      : ratio,
                  child: VideoPlayer(
                    ref.read(vidProvider.notifier).vidController,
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
              child: SideSettingsMenu(
                vidPr: vidProvider,
                epProvdier: epProvider,
                width: width,
                meta: meta,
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
  });
  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final bool hasOriented;
  final ExtensionMeta meta;
  final String name;
  @override
  _DesktopVideoPlayerState createState() => _DesktopVideoPlayerState();
}

class _DesktopVideoPlayerState extends ConsumerState<_VideoPlayer> {
  /// The seek burst currently on screen, re-keyed per key press so the
  /// animation replays. Null while no keyboard seek is showing feedback.
  ({bool forward, int stamp})? _seekBurst;

  void _updateTimer() {
    // delegate to provider
    ref.read(widget.vidPr.notifier).setShowControls(true);
  }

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
      _seekBurst = (
        forward: forward,
        stamp: DateTime.now().microsecondsSinceEpoch,
      );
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

  @override
  void initState() {
    super.initState();
  }

  void close() {
    if (!DeviceUtil.isMobile) {
      WindowManager.instance.getCurrent()?.isAlwaysOnTop = false;
    }
    final playback = ref.read(widget.vidPr);
    ref
        .read(widget.epProvider.notifier)
        .saveHistory(
          progress: playback.position.inSeconds,
          totalProgress: playback.duration.inSeconds,
        );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final focusNode = useFocusNode();
    return KeyboardListener(
      focusNode: focusNode,
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          if (_seekBurst case final burst?)
            Positioned.fill(
              child: Align(
                alignment: burst.forward
                    ? Alignment(0.62, 0)
                    : Alignment(-0.62, 0),
                child: PlayerSeekBurst(
                  key: ValueKey('keyboard-seek-${burst.stamp}'),
                  forward: burst.forward,
                  seconds: MiruSettings.getSettingSync<int>(
                    SettingKey.playerSeekStep,
                  ),
                ),
              ),
            ),
          if (DeviceUtil.isMobile)
            MobileGestureOverlay(
              vidPr: widget.vidPr,
              child: PlayerScaffold(
                vidPr: widget.vidPr,
                epProvider: widget.epProvider,
                hasOriented: widget.hasOriented,
                close: close,
              ),
            )
          else
            MouseRegion(
              onHover: (event) {
                _updateTimer();
              },
              child: PlayerScaffold(
                vidPr: widget.vidPr,
                epProvider: widget.epProvider,
                hasOriented: widget.hasOriented,
                close: close,
              ),
            ),
        ],
      ),
    );
  }
}
