import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/cast/dlna_cast_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/provider/watch/watch_pip_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/resolved_playback.dart';
import 'package:miru_alpha/ui/core/widget/eq_bars.dart';
import 'package:miru_alpha/ui/features/watch/widget/rotation_notice.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_canvas_frame.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_content_body.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_error_state.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_loading_state.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_video_viewport.dart';
import 'package:miru_alpha/ui/features/watch/watch_data.dart' as watch_data;
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/system_ui.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';
import 'package:miru_alpha/utils/watch/device_orientation.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:wakelock_plus/wakelock_plus.dart';

/// Portrait mobile watch page for bangumi content: a 16:9 video viewport on
/// top and the detail-page's content language below it — specs pills, prev /
/// next episode, tracker status, the episode list ([MobileDetailTile]) and
/// the metadata card. The desktop / reader paths keep using [WatchLoadEntry].
class MobileWatchPage extends StatefulHookConsumerWidget {
  const MobileWatchPage({super.key, required this.param, this.resumed});

  final WatchParams param;

  /// Set when the page takes its video back from the floating window.
  final WatchPipSession? resumed;

  @override
  ConsumerState<MobileWatchPage> createState() => _MobileWatchPageState();
}

class _MobileWatchPageState extends ConsumerState<MobileWatchPage> {
  late final EpisodeNotifierProvider epProvider;

  /// Kept for [dispose], where `ref` can no longer be used.
  late final DlnaCast _cast;
  late final WatchPip _pip;

  /// The player taken back; dropped with the episode it plays.
  WatchPipSession? _resumed;

  @override
  void initState() {
    super.initState();
    epProvider = episodeProvider(widget.param);
    _cast = ref.read(dlnaCastProvider.notifier);
    _pip = ref.read(watchPipProvider.notifier);
    _resumed = widget.resumed;
    if (_resumed case final resumed?) {
      // after the first build: this page holds the player by then
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _cast.attachPlayer(ref.read(resumed.vidPr.notifier));
        _pip.giveBack();
      });
    }
    // The page is portrait-first like its loaded state: lock upright for
    // the whole session (loading included), fullscreen re-locks to the
    // landscape pair, dispose restores.
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    // the floating window keeps the screen on by itself
    if (!_pip.active) WakelockPlus.disable();
    AppSystemUi.surfaceOwned = false;
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    // Restore the app-wide mode: status bar hidden, bottom bar kept
    // (mirrors app_bootstrap.dart so the bar never reappears elsewhere).
    AppSystemUi.restore();
    // The DLNA cast experience is scoped to this watch session: source
    // switches (episode, quality, mirror) never touch it, but leaving the
    // page drops the renderer session and the discovered list.
    // Deferred: providers cannot change while the tree is being torn down.
    Future.microtask(_cast.reset);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final epNotifier = ref.watch(epProvider);
    if (epNotifier.epGroup.isEmpty) {
      return FScaffold(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('media.no_episodes_found'.i18n),
              const SizedBox(height: 12),
              FButton(
                variant: .outline,
                onPress: () => Navigator.of(context).maybePop(),
                child: Text('common.back'.i18n),
              ),
            ],
          ),
        ),
      );
    }

    final url = epNotifier
        .epGroup[epNotifier.selectedGroupIndex]
        .urls[epNotifier.selectedEpisodeIndex]
        .url;
    final meta = widget.param.meta;
    // The chosen fallback mirror (error state's "Switch Mirror") re-loads
    // the watch session; a new episode drops the override.
    final mirrorOverride = useState<String?>(null);
    final watchedUrl = useState(url);
    if (watchedUrl.value != url) {
      watchedUrl.value = url;
      mirrorOverride.value = null;
    }
    // Kept here, not with the loaded player: the next episode loads in the
    // orientation the last one played in.
    final fullscreen = useState(false);
    final hasEnteredFullscreen = useState(false);
    // Auto-rotation is OFF by default: the sensor-driven fullscreen switch
    // only arms when the user turns the viewport's refresh toggle on.
    final autoRotate = useState(false);
    final notice = useState<RotationNotice?>(null);

    // Fullscreen mode: landscape + immersive chrome; the viewport then owns
    // the whole screen and the content below is dropped from the tree.
    useEffect(() {
      if (fullscreen.value) {
        hasEnteredFullscreen.value = true;
        // Fullscreen owns the system-UI mode: the app-wide auto-rehide
        // (app_bootstrap didChangeMetrics) must stand down while the
        // immersiveSticky bars are wanted.
        AppSystemUi.surfaceOwned = true;
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        if (hasEnteredFullscreen.value) {
          AppSystemUi.surfaceOwned = false;
          // Same app-wide mode as app_bootstrap.dart: status bar hidden,
          // bottom bar kept.
          AppSystemUi.restore();
        }
        // Portrait state locks the window upright: the sensor below drives
        // the fullscreen switch, so the page never renders its content
        // Column sideways during the rotation gesture.
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      }
      return null;
    }, [fullscreen.value]);

    // Rotating the device switches fullscreen by itself — but only while
    // the user's auto-rotation toggle (viewport chrome, default off) has
    // armed the sensor. Sensor-based (see listenDeviceOrientation): the
    // fullscreen window lock stops window-rotation events, so
    // MediaQuery.orientation cannot drive the switch back.
    useEffect(() {
      if (!DeviceUtil.isMobile) return null;
      if (!autoRotate.value) return null;
      final sub = listenDeviceOrientation((landscape) {
        if (fullscreen.value != landscape) {
          fullscreen.value = landscape;
          notice.value = RotationNotice(RotationChange.turned);
          if (context.mounted) context.theme.hapticFeedback.selectionClick();
        }
      });
      return () => sub.cancel();
    }, [autoRotate.value]);

    // Desktop windows have no orientation sensor: the window shape IS the
    // orientation. Mirror it so a landscape window gets the fullscreen-style
    // landscape layout (video fills the window, docked panel) instead of the
    // portrait content column — the same switch the sensor drives on mobile.
    final landscapeNow =
        MediaQuery.widthOf(context) > MediaQuery.heightOf(context);
    useEffect(() {
      if (DeviceUtil.isMobile) return null;
      if (fullscreen.value != landscapeNow) {
        fullscreen.value = landscapeNow;
      }
      return null;
    }, [landscapeNow]);

    // Tells what auto rotation did, for a moment.
    useEffect(() {
      if (notice.value == null) return null;
      final timer = Timer(RotationNotice.stay, () => notice.value = null);
      return timer.cancel;
    }, [notice.value]);
    final screen = _WatchScreen(
      fullscreen: fullscreen,
      autoRotate: autoRotate.value,
      notice: notice.value,
      onToggleAutoRotate: () {
        autoRotate.value = !autoRotate.value;
        notice.value = RotationNotice(
          autoRotate.value ? RotationChange.on : RotationChange.off,
        );
      },
    );

    if (_resumed?.url != url || mirrorOverride.value != null) _resumed = null;
    final resumed = _resumed;
    // Session injection: the single watch session loads on entry and on
    // every episode / mirror change — the family re-key it replaces.
    useEffect(() {
      if (resumed != null) return null;
      final session = ref.read(watchSessionProvider.notifier);
      Future.microtask(
        () => session.load(
          watchUrl: url,
          detailUrl: widget.param.detailUrl,
          meta: meta,
          mirrorUrl: mirrorOverride.value,
        ),
      );
      return null;
    }, [url, mirrorOverride.value]);
    final snapshot = ref.watch(watchSessionProvider);
    if (resumed != null) {
      return _MobileWatchLoaded(
        key: ObjectKey(resumed),
        param: widget.param,
        result: resumed.result,
        vidPr: resumed.vidPr,
        url: url,
        screen: screen,
      );
    }

    // Back leaves fullscreen first here too, like over a loaded video.
    Widget waiting(Widget child) => PopScope(
      canPop: !(fullscreen.value && DeviceUtil.isMobile),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) fullscreen.value = false;
      },
      child: child,
    );
    return snapshot.when(
      loading: () => waiting(
        WatchLoadingState(
          param: widget.param,
          epProvider: epProvider,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      ),
      error: (error, trace) => waiting(
        WatchErrorState(
          param: widget.param,
          epProvider: epProvider,
          error: error,
          trace: trace,
          onBack: () => Navigator.of(context).maybePop(),
          onRetry: () => ref.read(watchSessionProvider.notifier).retry(),
          onSelectMirror: (mirrorUrl) => mirrorOverride.value = mirrorUrl,
        ),
      ),
      data: (value) => _MobileWatchLoaded(
        param: widget.param,
        result: value,
        url: url,
        screen: screen,
      ),
    );
  }
}

/// How the page shows its video, whichever episode that is.
class _WatchScreen {
  const _WatchScreen({
    required this.fullscreen,
    required this.autoRotate,
    required this.notice,
    required this.onToggleAutoRotate,
  });

  final ValueNotifier<bool> fullscreen;
  final bool autoRotate;
  final RotationNotice? notice;
  final VoidCallback onToggleAutoRotate;
}

class _MobileWatchLoaded extends HookConsumerWidget {
  const _MobileWatchLoaded({
    super.key,
    required this.param,
    required this.result,
    required this.url,
    required this.screen,
    this.vidPr,
  });

  final WatchParams param;
  final WatchResult result;
  final String url;
  final _WatchScreen screen;

  /// The running player, when there is one already.
  final VideoPlayerNotifierProvider? vidPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = param.meta;
    final epProvider = episodeProvider(param);
    final isDownload = result.data is proto.Download;
    final downloadData = isDownload ? result.data as proto.Download : null;
    final bangumi = isDownload
        ? null
        : watch_data.toBangumiWatch(
            watch_data.unwrapAll(result.data, param.type),
          );

    final torrent = watch_data.torrentOf(bangumi);

    // Multi-variant masters collapse to one variant BEFORE the player is
    // created (see [useResolvedPlayback]); torrent/local skips the resolve.
    final resolveUrl =
        (vidPr == null && downloadData?.savePath == null && torrent == null)
        ? bangumi?.url
        : null;
    final resolved = useResolvedPlayback(
      resolveUrl,
      bangumi?.headers ?? const {},
    );
    if (resolveUrl != null && resolved == null) {
      // One manifest round-trip (~300ms): black canvas instead of letting
      // mdk probe every variant of the master playlist.
      return const SizedBox.expand(child: ColoredBox(color: Colors.black));
    }

    final vidProvider =
        vidPr ??
        videoPlayerProvider(
          resolved?.playbackUrl ?? bangumi?.url,
          headers: bangumi?.headers,
          torrent: torrent,
          localPath: downloadData?.savePath,
          qualityMap: resolved?.qualityMap ?? const {},
        );

    // Session data off-band: the family key stays scalars — the watch
    // protobuf and the subtitle list belong to the open page, not to a keyed
    // element (see VideoPlayerNotifier.setSession).
    useEffect(() {
      final notifier = ref.read(vidProvider.notifier);
      Future.microtask(
        () => notifier.setSession(
          subtitlesRaw: bangumi?.subtitles,
          v2watch: result.v2watch,
        ),
      );
      return null;
    }, [vidProvider]);

    useEffect(
      () => ref
          .read(epProvider.notifier)
          .onBeforeSwitch(() => _saveProgress(ref, vidProvider)),
      [vidProvider],
    );

    final fullscreen = screen.fullscreen;
    final videoType = (bangumi?.type ?? '').toUpperCase();
    final epState = ref.watch(epProvider);
    // on a TV the picture is there, not here
    final casting = ref.watch(
      dlnaCastProvider.select((s) => s.castUrl != null),
    );
    final healthy = ref.watch(
      vidProvider.select(
        (s) => s.duration > Duration.zero && s.playerError == null,
      ),
    );
    ref.watch(settingsRevisionProvider);
    final canFloat =
        MiruSettings.getSettingSync<bool>(SettingKey.playerPip) &&
        healthy &&
        !casting &&
        !fullscreen.value;
    final pip = ref.read(watchPipProvider.notifier);
    WatchPipSession floating() => WatchPipSession(
      param: param,
      result: result,
      vidPr: vidProvider,
      url: url,
    );
    // The window has the picture: pulled off, or on its way back.
    final lent = ref.watch(
      watchPipProvider.select((s) => s?.vidPr == vidProvider),
    );
    // A pull cannot outlive what allowed it: an error, a cast, a rotation or
    // the page going takes the finger's drag away without its end.
    useEffect(() {
      if (!canFloat) Future.microtask(() => pip.dropPull(vidProvider));
      return null;
    }, [canFloat, vidProvider]);
    useEffect(
      () =>
          () => Future.microtask(() => pip.dropPull(vidProvider)),
      [vidProvider],
    );
    // Back, system or chevron, goes up one level: panel, fullscreen, page. A
    // desktop window is fullscreen by its shape, there back leaves the page.
    return PopScope(
      canPop: !(fullscreen.value && DeviceUtil.isMobile),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _saveProgress(ref, vidProvider);
          if (canFloat) pip.float(floating());
          return;
        }
        final player = ref.read(vidProvider);
        final notifier = ref.read(vidProvider.notifier);
        if (player.locked) {
          notifier.setShowControls(true);
        } else if (player.showSettings) {
          notifier.toggleSettings();
        } else {
          fullscreen.value = false;
        }
      },
      child: ColoredBox(
        color: context.theme.colors.background,
        child: fullscreen.value
            ? WatchVideoViewport(
                vidPr: vidProvider,
                epProvider: epProvider,
                meta: meta,
                title: param.name,
                episodeName: _episodeLabel(epState),
                videoType: videoType,
                fullscreen: true,
                onToggleFullscreen: () => fullscreen.value = false,
                onClose: () => Navigator.of(context).maybePop(),
                autoRotate: screen.autoRotate,
                onToggleAutoRotate: screen.onToggleAutoRotate,
                rotationNotice: screen.notice,
              )
            : Column(
                children: [
                  // No page app bar: the canvas' own top row is the header.
                  WatchCanvasFrame(
                    child: Opacity(
                      opacity: lent ? 0 : 1,
                      child: WatchVideoViewport(
                        vidPr: vidProvider,
                        epProvider: epProvider,
                        meta: meta,
                        title: param.name,
                        episodeName: _episodeLabel(epState),
                        videoType: videoType,
                        fullscreen: false,
                        onToggleFullscreen: () => fullscreen.value = true,
                        onPullDown: canFloat
                            ? (
                                start: (at) => pip.pullStart(floating(), at),
                                move: pip.pullTo,
                                end: (velocity) {
                                  if (pip.pullEnd(velocity)) {
                                    Navigator.of(context).maybePop();
                                  }
                                },
                              )
                            : null,
                        onClose: () => Navigator.of(context).maybePop(),
                        autoRotate: screen.autoRotate,
                        onToggleAutoRotate: screen.onToggleAutoRotate,
                        rotationNotice: screen.notice,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _PullFade(
                      pull: pip.pull,
                      child: EqBarsPlayback(
                        playing: ref.watch(
                          vidProvider.select((s) => s.isPlaying),
                        ),
                        child: WatchContentBody(
                          param: param,
                          epProvider: epProvider,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String _episodeLabel(EpisodeNotifierState ep) => episodeLineAt(
    ep.epGroup.elementAtOrNull(ep.selectedGroupIndex)?.urls,
    ep.selectedEpisodeIndex,
  );

  void _saveProgress(WidgetRef ref, VideoPlayerNotifierProvider vidPr) {
    final playback = ref.read(vidPr);
    ref
        .read(episodeProvider(param).notifier)
        .saveWatched(playback.position, playback.duration);
  }
}

/// The page gives way as its picture is pulled off.
class _PullFade extends StatelessWidget {
  const _PullFade({required this.pull, required this.child});

  final ValueListenable<WatchPipPull?> pull;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: pull,
    builder: (context, now, child) {
      final gone = now == null
          ? 0.0
          : (now.to.dy - now.from.dy) / (MediaQuery.heightOf(context) * .35);
      return AnimatedOpacity(
        opacity: 1 - gone.clamp(0.0, .85),
        duration: Duration(milliseconds: now == null ? 250 : 0),
        child: child,
      );
    },
    child: child,
  );
}
