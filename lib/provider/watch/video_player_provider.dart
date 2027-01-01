import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart' show PlatformException, rootBundle;
import 'package:logging/logging.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/cast/dlna_cast_bridge.dart';
import 'package:miru_alpha/provider/cast/dlna_cast_provider.dart';
import 'package:miru_alpha/provider/network_provider.dart';
import 'package:miru_alpha/ui/features/watch/watch_data.dart' as watch_data;
import 'package:miru_alpha/utils/watch/external_player.dart';
import 'package:miru_alpha/utils/watch/subtitle.dart';
import 'package:miru_alpha/utils/watch/subtitle_style.dart';
import 'package:miru_alpha/utils/watch/preferred_resolution.dart';
import 'package:miru_alpha/utils/watch/video_upscale.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:video_player/video_player.dart';
// The FVPControllerExtensions: setExternalSubtitle routes the subtitle into
// mdk's native (libass) renderer instead of the Dart software overlay.
import 'package:fvp/fvp.dart';

import 'package:material_ui/material_ui.dart';
part 'video_player_provider.g.dart';

/// Pushes the persisted subtitle style into [controller] via fvp's
/// extension setProperty.
///
/// The receiver must be statically typed: fvp's setProperty is an extension
/// method, invisible to dynamic dispatch — a dynamic call throws
/// NoSuchMethodError on every property. The per-property catch also keeps a
/// non-fvp platform (fvp's platform check throws there) a no-op so the
/// software overlay path still works.
///
/// [ownFile]: the cues come from a file next to the stream, not from inside it.
void applySubtitleStyleToEngine(
  VideoPlayerController controller, {
  bool ownFile = false,
}) {
  final style = SubtitleStyle.current();
  final properties = {
    ...style.toMdkProperties(),
    SubtitleProperty.delay:
        (style.delay + (ownFile ? _streamStart(controller) : 0))
            .toStringAsFixed(2),
  };
  for (final entry in properties.entries) {
    try {
      controller.setProperty(entry.key, entry.value);
    } catch (_) {
      // A single unsupported property must not skip the rest.
    }
  }
}

/// Seconds on the stream's own clock at 0:00 (often 1.4 or 10 for HLS).
/// mdk matches cues against that clock, the files count from 0:00.
double _streamStart(VideoPlayerController controller) {
  try {
    return (controller.getMediaInfo()?.startTime ?? 0) / 1000;
  } catch (_) {
    return 0;
  }
}

/// What the currently selected subtitle track is, as far as styling goes.
///
/// [unknown] covers the window before any track is loaded and after new media
/// arrives — the player cannot yet tell whether the engine will honour
/// `subtitle.*` for it.
enum SubtitleTrackKind { unknown, ass, text }

class VideoPlayerTickState {
  Duration duration;
  List<DurationRange> bufferedRange;
  final Duration position;
  final bool isPlaying;
  final double speed;
  final int selectedSubtitleIndex;
  final bool isShowSideBar;
  final List<ExtensionBangumiWatchSubtitle> subtitlesRaw;
  final List<Subtitle> subtitles;
  final bool isShowSubtitle;
  final String currentSubtitle;
  final bool showControls;
  final bool showSettings;

  /// The selected track's kind. [SubtitleTrackKind.ass] means the engine
  /// renders the file's own style and ignores `subtitle.*` colour/size/bold,
  /// so the style controls are gated and the ASS-only Customize switch is the
  /// way back to a styleable track.
  final SubtitleTrackKind subtitleTrackKind;

  /// The pane the settings surface opens on — the landscape meta chips
  /// deep-link here (mirror / resolution / subtitle / speed); 0 keeps the
  /// first tab. The docked panel keys its tabs on this value so a change
  /// re-selects the pane while the panel is already mounted.
  final int settingsTab;
  final bool locked;
  final Map<String, String> qualityMap;

  /// True while the quality ladder is still being fetched for an HLS master.
  /// The resolution pane shows a loading row in this window instead of "No
  /// quality options" — the ladder IS coming, it just hasn't landed yet.
  final bool qualityLoading;
  final double ratio;
  final pb_extension.ExtensionWatch? v2watch;

  /// The video engine's request failure (fvp): the stream server answered
  /// non-200 (403 expired link, 404 gone, timeouts) or the demuxer failed.
  ///surfaced verbatim on the viewport's video-request error card; `null`
  /// while playback is healthy. Retry re-requests the same URL, Switch
  /// Mirror re-requests another mirror's URL.
  final String? playerError;

  /// Bumped on every controller swap (quality / mirror switch): the video
  /// surface watches it so the `VideoPlayer` widget rebinds to the fresh
  /// controller even when the new stream's aspect ratio is unchanged.
  final int playbackEpoch;

  /// Desktop only, 0..1: a phone has its own volume keys.
  final double volume;
  final bool muted;

  /// A track is on; [selectedSubtitleIndex] alone keeps the last pick.
  final bool subtitleOn;

  /// From the settings; a pick in the player is for this video only.
  final VideoUpscale upscale;
  final String resolution;

  /// Another player has the stream: the engine is not started.
  final bool external;
  VideoPlayerTickState({
    this.position = Duration.zero,
    this.isPlaying = false,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.bufferedRange = const [],
    this.selectedSubtitleIndex = 0,
    this.isShowSideBar = false,
    this.subtitlesRaw = const [],
    this.subtitles = const [],
    this.isShowSubtitle = false,
    this.qualityMap = const {},
    this.qualityLoading = false,
    this.ratio = 0.0,
    this.currentSubtitle = '',
    this.showControls = false,
    this.showSettings = false,
    this.subtitleTrackKind = SubtitleTrackKind.unknown,
    this.settingsTab = 0,
    this.locked = false,
    this.v2watch,
    this.playerError,
    this.playbackEpoch = 0,
    this.volume = 1,
    this.muted = false,
    this.subtitleOn = false,
    this.upscale = VideoUpscale.off,
    this.resolution = PreferredResolution.none,
    this.external = false,
  });

  VideoPlayerTickState copyWith({
    VideoPlayerController? controller,
    Duration? position,
    bool? isPlaying,
    Duration? duration,
    double? speed,
    List<DurationRange>? buffered,
    int? selectedSubtitleIndex,
    bool? isOpenSideBar,
    bool? isShowSideBar,
    List<ExtensionBangumiWatchSubtitle>? subtitlesRaw,
    List<Subtitle>? subtitles,
    bool? isShowSubtitle,
    bool? showControls,
    bool? showSettings,
    SubtitleTrackKind? subtitleTrackKind,
    int? settingsTab,
    bool? locked,
    int? selectedGroupIndex,
    int? selectedEpisodeIndex,
    String? name,
    String? currentSubtitle,
    double? ratio,
    Map<String, String>? qualityMap,
    bool? qualityLoading,
    String? playerError,
    bool clearPlayerError = false,
    int? playbackEpoch,
    double? volume,
    bool? muted,
    bool? subtitleOn,
    VideoUpscale? upscale,
    String? resolution,
    bool? external,
    pb_extension.ExtensionWatch? v2watch,
  }) {
    return VideoPlayerTickState(
      position: position ?? this.position,
      isPlaying: isPlaying ?? this.isPlaying,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      bufferedRange: buffered ?? bufferedRange,
      selectedSubtitleIndex:
          selectedSubtitleIndex ?? this.selectedSubtitleIndex,
      isShowSideBar: isShowSideBar ?? this.isShowSideBar,
      subtitlesRaw: subtitlesRaw ?? this.subtitlesRaw,
      subtitles: subtitles ?? this.subtitles,
      isShowSubtitle: isShowSubtitle ?? this.isShowSubtitle,
      currentSubtitle: currentSubtitle ?? this.currentSubtitle,
      ratio: ratio ?? this.ratio,
      qualityMap: qualityMap ?? this.qualityMap,
      qualityLoading: qualityLoading ?? this.qualityLoading,
      showControls: showControls ?? this.showControls,
      showSettings: showSettings ?? this.showSettings,
      subtitleTrackKind: subtitleTrackKind ?? this.subtitleTrackKind,
      settingsTab: settingsTab ?? this.settingsTab,
      locked: locked ?? this.locked,
      // The error is CLEARABLE: clearPlayerError resets it (retry/switch
      // re-request the stream and a healthy tick must clear the card).
      playerError: clearPlayerError ? null : (playerError ?? this.playerError),
      playbackEpoch: playbackEpoch ?? this.playbackEpoch,
      volume: volume ?? this.volume,
      muted: muted ?? this.muted,
      subtitleOn: subtitleOn ?? this.subtitleOn,
      upscale: upscale ?? this.upscale,
      resolution: resolution ?? this.resolution,
      external: external ?? this.external,
      v2watch: v2watch ?? this.v2watch,
    );
  }
}

const videoExtensions = [
  "mp4",
  "webm",
  "ogg",
  "flv",
  "mov",
  "ts",
  "3gp",
  "avi",
  "wmv",
  "mkv",
  "mpg",
  "mpeg",
  "m4v",
  "mvp",
  "flac",
  "mp3",
  "wav",
  "m4a",
];

@riverpod
class VideoPlayerNotifier extends _$VideoPlayerNotifier
    implements DlnaPlayerSurface {
  static final _log = Logger('${logger.name}.player');
  late VideoPlayerController vidController;
  late final Size defaultSize;
  VideoPlayerController get videoPlayerController => vidController;

  /// The watch result's HTTP headers (Referer/User-Agent/…): the DLNA cast
  /// hands them to the ffmpeg engine so the source fetch passes the same
  /// gates the local player passes.
  Map<String, String> _streamHeaders = const {};

  /// The family's torrent / local-file source: quality switches are
  /// meaningless for them (no HLS manifest to resolve).
  ExtensionBangumiWatchTorrent? _familyTorrent;
  String? _familyLocalPath;

  /// Headers for the currently loaded stream, empty when none.
  Map<String, String> get streamHeaders => _streamHeaders;

  @override
  VideoPlayerTickState build(
    String? mediaUrl, {
    Map<String, String>? headers,
    Size? initialRatio,
    ExtensionBangumiWatchTorrent? torrent,
    String? localPath,
    Map<String, String> qualityMap = const {},
  }) {
    // However playback starts (button, key, cast, a new stream): the timer may
    // have run out while it could not hide.
    listenSelf((before, now) {
      if (now.showControls && now.isPlaying && before?.isPlaying != true) {
        _armHide();
      }
    });
    defaultSize = initialRatio ?? const Size(0, 0);
    _streamHeaders = headers ?? const {};
    _familyTorrent = torrent;
    _familyLocalPath = localPath;
    // Register the simplified player surface: the cast session forwards app
    // actions and echoes renderer transport state back onto this notifier.
    ref.read(dlnaCastProvider.notifier).attachPlayer(this);
    String streamUrl = mediaUrl ?? '';
    vidController = _getController(
      streamUrl,
      headers ?? const {},
      torrent,
      localPath,
    );
    final initialState = VideoPlayerTickState(
      showControls: false,
      ratio: vidController.value.aspectRatio,
      qualityMap: qualityMap,
      upscale: VideoUpscale.current(),
      resolution: PreferredResolution.current,
      external:
          ExternalPlayer.current() != .off && !DlnaCastBridge.instance.active,
      volume: DeviceUtil.isMobile
          ? 1
          : (MiruSettings.getSetting<double>(SettingKey.playerVolume) ?? 1)
                .clamp(0.0, 1.0),
    );

    Future.microtask(() => _init(mediaUrl, headers ?? const {}, qualityMap));
    return initialState;
  }

  /// Re-pushes the persisted subtitle style into the running engine. Called by
  /// the Player settings pane after a write; the software overlay re-reads the
  /// same values on its own rebuild.
  void applySubtitleStyle() {
    _log.info(
      'applySubtitleStyle color=${SubtitleStyle.current().toMdkProperties()[SubtitleProperty.color]} '
      'controller=${vidController.hashCode} init=${vidController.value.isInitialized}',
    );
    applySubtitleStyleToEngine(vidController, ownFile: state.subtitleOn);
  }

  /// Re-loads the current subtitle track — used when the "customize" switch
  /// flips so an ASS track swaps between its raw (fidelity) and converted
  /// (styleable srt) form.
  void reloadSubtitleTrack() {
    final subs = state.subtitlesRaw;
    final idx = state.selectedSubtitleIndex;
    if (subs.isNotEmpty && idx >= 0 && idx < subs.length) {
      setSubSelectedIndex(idx);
    }
  }

  /// Injects the session data the shell resolved — the watch protobuf and the
  /// subtitle list — after the element exists. Family arguments are hashed
  /// into provider identity, so protobufs must never ride the family key;
  /// they belong to the open page, not to a keyed element.
  void setSession({
    List<ExtensionBangumiWatchSubtitle>? subtitlesRaw,
    pb_extension.ExtensionWatch? v2watch,
    String? mirrorUrl,
  }) {
    if (!ref.mounted) return;
    final nextSubtitles =
        subtitlesRaw ?? const <ExtensionBangumiWatchSubtitle>[];
    if (listEquals(state.subtitlesRaw, nextSubtitles) &&
        state.v2watch == v2watch) {
      return;
    }
    if (state.v2watch != v2watch) _mirrorUrl = mirrorUrl;
    state = state.copyWith(subtitlesRaw: nextSubtitles, v2watch: v2watch);
  }

  VideoPlayerController _getController(
    String url,
    Map<String, String> headers,
    ExtensionBangumiWatchTorrent? torrent,
    String? localPath,
  ) {
    if (localPath != null) {
      return VideoPlayerController.file(File(localPath));
    }
    if (torrent != null) {
      for (var file in torrent.files) {
        final ext = file.split('.').last;
        if (videoExtensions.contains(ext)) {
          url =
              '${CoreNetwork.baseUrl}/torrent/data/${torrent.infoHash}/${Uri.encodeComponent(file)}';
          break;
        }
      }
    }
    return VideoPlayerController.networkUrl(
      Uri.parse(url),
      httpHeaders: headers,
    );
  }

  Timer? _hideTimer;
  int prevTime = 0;

  /// A scrub (seekbar drag / swipe seek) is in flight: the chrome auto-hide
  /// holds off so the bar cannot fade out mid-drag.
  bool _scrubbing = false;

  /// Seek target awaiting engine arrival (see [_updatePosition]): mdp/mdk
  /// keeps reporting the pre-seek position through the whole HLS rebuffer,
  /// so echoing it back snapped the thumb and time label backwards after
  /// release. Display holds the target until the engine lands.
  Duration? _seekTarget;
  DateTime _seekAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Engine position within this band of [_seekTarget] counts as landed.
  static const _seekArrivalBand = Duration(milliseconds: 900);

  /// Watchdog: never hold the displayed target longer than this.
  static const _seekHoldCap = Duration(seconds: 6);

  void setShowControls(bool v) {
    _hideTimer?.cancel();
    state = state.copyWith(showControls: v);
    if (v) {
      // Auto-hide only while playing: a paused surface keeps its controls —
      // the play/pause affordance stays visible (the reference mock does the
      // same). Pausing cancels this via the tap path re-showing controls.
      _armHide();
    }
  }

  void _armHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (state.isPlaying && !_scrubbing) {
        state = state.copyWith(showControls: false);
      }
    });
  }

  /// Scrub session marker (seekbar drag start/end). While active the
  /// auto-hide is suspended; on end the 3s timer re-arms like a fresh
  /// control reveal.
  void setScrubbing(bool v) {
    if (_scrubbing == v || !ref.mounted) return;
    _scrubbing = v;
    _hideTimer?.cancel();
    if (!v && state.showControls && state.isPlaying) {
      _armHide();
    }
  }

  /// Screen lock (landscape mobile): a locked surface swallows playback
  /// gestures. The chrome becomes the unlock pill, shown at once so the way
  /// back is seen before it fades.
  void setLocked(bool v) {
    state = state.copyWith(locked: v);
    setShowControls(true);
  }

  void _init(
    String? url,
    Map<String, String> headers,
    Map<String, String> familyQualityMap,
  ) {
    ref.onDispose(() {
      _hideTimer?.cancel();
      _saveVolume();
      final controller = vidController;
      controller.removeListener(_updatePosition);
      // the last page can go while the controller is still notifying
      scheduleMicrotask(controller.dispose);
      if (torrent?.infoHash.isNotEmpty ?? false) {
        MiruGrpcClient.downloadClient.deleteTorrent(
          proto.DeleteTorrentRequest()..infoHash = torrent!.infoHash,
        );
      }
    });
    if (!state.external) _start();
    if (torrent != null || url == null || localPath != null) {
      return;
    }
    if (familyQualityMap.isNotEmpty) {
      // The manifest was already fetched + parsed before the player was
      // created (the master collapsed to its first variant there) — reuse
      // it instead of re-fetching the same URL. V2 arrives here: the ladder
      // is ready before the first frame, which is why V2 never shows a
      // loading resolution pane.
      state = state.copyWith(qualityMap: familyQualityMap);
      return;
    }
    // V1 has no mirror step, so the ladder is fetched here — and the pane
    // must say so. `qualityLoading` is what separates "still fetching" from
    // "this source genuinely has one file"; without it the resolution tab
    // renders "No quality options" while the request is in flight, which
    // reads as a broken source.
    state = state.copyWith(qualityLoading: true);
    resolvePlayback(url, headers)
        .then((source) {
          state = state.copyWith(
            qualityMap: source.qualityMap,
            qualityLoading: false,
          );
        })
        .catchError((Object e) {
          // A failed ladder fetch is not a failed stream: the player keeps
          // playing the url it already has, and the pane falls back to the
          // single-file message rather than spinning forever.
          _log.warning('quality ladder fetch failed: $e');
          state = state.copyWith(qualityLoading: false);
        });
  }

  /// Where [_start] goes on.
  Duration _from = Duration.zero;

  /// The engine's first touch of the stream.
  void _start() {
    vidController.initialize().then(
      (_) {
        vidController.addListener(_updatePosition);
        vidController.setVolume(state.muted ? 0 : state.volume);
        vidController.play();
        // mdk applies subtitle.* properties only once the player is initialized;
        // a setProperty before init (the build-time call) is a silent no-op, so
        // the persisted style is pushed here — this is what makes the colour/
        // size survive a restart instead of rendering libass defaults.
        _log.info(
          'post-init applySubtitleStyle color=${SubtitleStyle.current().toMdkProperties()[SubtitleProperty.color]}',
        );
        applySubtitleStyleToEngine(vidController, ownFile: state.subtitleOn);
        _applyUpscale();

        state = state.copyWith(
          isPlaying: true,
          duration: vidController.value.duration,
          buffered: vidController.value.buffered,
        );
        if (_from > Duration.zero) seek(_from);
      },
      onError: (Object error, StackTrace stack) {
        // nothing listens to the controller yet: said here or never
        _log.warning('video open failed', error, stack);
        if (!ref.mounted) return;
        state = state.copyWith(
          playerError:
              vidController.value.errorDescription ?? _openError(error),
        );
      },
    );
  }

  List<double> get speedList => const [
    0.25,
    0.5,
    0.75,
    1.0,
    1.25,
    1.5,
    2.0,
    3.0,
  ];

  /// Clears the video-request error card (a fresh re-request is starting).
  void clearPlayerError() {
    state = state.copyWith(clearPlayerError: true);
  }

  /// Quality / mirror / retry switch. The target URL is resolved first (a
  /// mirror can hand back a multi-variant master — collapse it to one
  /// variant like the initial load; a known variant url skips the fetch),
  /// the fresh controller is built BESIDE the running one and swapped in
  /// only after it is ready; the old controller is disposed post-frame so
  /// the surface never renders a dead controller.
  ///
  /// The same episode goes on where it was; [fromStart] for another one.
  static String _openError(Object error) =>
      (error is PlatformException ? error.message : null) ?? '$error';

  /// False for a torrent or a file: they have no other stream to open.
  bool get canReopen => _familyTorrent == null && _familyLocalPath == null;

  /// Opens [url] after an error, which goes meanwhile and comes back when
  /// this one fails too.
  Future<void> retryWith(String url) async {
    if (!canReopen) return;
    state = state.copyWith(clearPlayerError: true);
    try {
      await changeVideoQuality(url);
    } catch (error, stack) {
      _log.warning('retry failed', error, stack);
      if (ref.mounted) state = state.copyWith(playerError: _openError(error));
    }
  }

  Future<void> changeVideoQuality(String url, {bool fromStart = false}) async {
    _seekTarget = null;
    if (_familyTorrent != null || _familyLocalPath != null) return;
    final ticket = ++_switchTicket;
    final knownVariant = state.qualityMap.containsValue(url);
    final src = knownVariant
        ? (qualityMap: state.qualityMap, playbackUrl: url)
        : await resolvePlayback(url, _streamHeaders);
    if (!ref.mounted || ticket != _switchTicket) return;
    final old = vidController;
    final fresh = VideoPlayerController.networkUrl(
      Uri.parse(src.playbackUrl),
      // Keep the stream headers: a fresh controller without them drops the
      // Referer/User-Agent the source gates on, and the cast engine (fed
      // the same headers) would then send requests the local player never
      // does.
      httpHeaders: _streamHeaders,
    );
    if (!await _open(fresh, ticket, fromStart: fromStart)) return;
    old.removeListener(_updatePosition);
    vidController = fresh;
    fresh.addListener(_updatePosition);
    if (fromStart) {
      // another video: back to the settings
      state = state.copyWith(
        upscale: VideoUpscale.current(),
        resolution: PreferredResolution.current,
      );
    }
    _carryOver(fresh);
    fresh.play();
    state = state.copyWith(
      playbackEpoch: state.playbackEpoch + 1,
      isPlaying: true,
      duration: fresh.value.duration,
      buffered: fresh.value.buffered,
      ratio: fresh.value.aspectRatio,
      qualityMap: src.qualityMap,
      clearPlayerError: true,
    );
    if (state.subtitleOn) reloadSubtitleTrack();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old.dispose();
    });
  }

  /// Speed, volume and upscaling live on the controller: a fresh one starts
  /// without.
  void _carryOver(VideoPlayerController fresh) {
    fresh.setPlaybackSpeed(state.speed);
    fresh.setVolume(state.muted ? 0 : state.volume);
    _applyUpscale();
  }

  /// The controller that has a shader; others need no turning off.
  VideoPlayerController? _upscaled;

  /// This video only, like [setResolution]: the settings hold the default.
  void setUpscale(VideoUpscale upscale) {
    state = state.copyWith(upscale: upscale);
    _applyUpscale();
  }

  void setResolution(String resolution) {
    state = state.copyWith(resolution: resolution);
    _applyUpscale();
  }

  /// Null = this video is sharper than the screen.
  UpscalePlan? upscalePlan(String resolution) => VideoUpscale.plan(
    vidController.value.size,
    WidgetsBinding.instance.platformDispatcher.views.first.display.size,
    resolution: resolution,
    rotates: DeviceUtil.isMobile,
  );

  /// Counts the picks: only the last one may land.
  int _upscaleTicket = 0;

  Future<void> _applyUpscale() async {
    if (!VideoUpscale.supported) return;
    final ticket = ++_upscaleTicket;
    final controller = vidController;
    final upscale = state.upscale;
    final plan = upscalePlan(state.resolution);
    final assets = plan == null
        ? const <String>[]
        : upscale.assets(plan.doublings);
    if (assets.isEmpty && _upscaled != controller) return;
    try {
      final files = await Future.wait(assets.map(rootBundle.loadString));
      // picked again, switched or closed while the files loaded
      if (!ref.mounted ||
          controller != vidController ||
          ticket != _upscaleTicket) {
        return;
      }
      final glsl = files.isEmpty ? null : files.join('\n');
      _upscaled = glsl == null ? null : controller;
      await controller.setShader(
        glsl,
        width: plan?.size.width.toInt() ?? 0,
        height: plan?.size.height.toInt() ?? 0,
      );
    } catch (e) {
      // plays on as it was
      _log.warning('upscale ${upscale.name} failed: $e');
    }
  }

  /// Controller listener: pushes the player's value into Riverpod state.
  ///
  /// mdk fires many notifications per second (one per frame tick), and every
  /// push here rebuilds every watcher of this provider — pushing all of them
  /// is the transport's lag. Only meaningful deltas are pushed instead:
  /// 250ms position granularity (the scrubber still drags locally at full
  /// rate via its own useState), plus any discrete flag change.
  void _updatePosition() {
    final v = vidController.value;
    // Seek in flight: hold the displayed target (the user's release point)
    // until the engine actually lands — echoing the engine's stale
    // pre-seek position snapped the thumb backwards mid-rebuffer. Only
    // non-position fields move during the hold; errors still surface.
    if (_seekTarget != null) {
      final arrived = (v.position - _seekTarget!).abs() <= _seekArrivalBand;
      if (!arrived && DateTime.now().difference(_seekAt) < _seekHoldCap) {
        final errorNow = v.hasError ? v.errorDescription : null;
        if (v.isPlaying == state.isPlaying &&
            v.duration == state.duration &&
            v.aspectRatio == state.ratio &&
            errorNow == state.playerError &&
            _sameBuffered(v.buffered, state.bufferedRange)) {
          return;
        }
        state = state.copyWith(
          isPlaying: v.isPlaying,
          duration: v.duration,
          buffered: v.buffered,
          ratio: v.aspectRatio,
          playerError: errorNow,
          clearPlayerError: !v.hasError,
        );
        return;
      }
      _seekTarget = null;
    }
    final positionMoved =
        (v.position - state.position).abs() >=
        const Duration(milliseconds: 250);
    final playStateChanged = v.isPlaying != state.isPlaying;
    final errorNow = v.hasError ? v.errorDescription : null;
    final errorChanged = errorNow != state.playerError;
    if (!positionMoved &&
        !playStateChanged &&
        !errorChanged &&
        v.duration == state.duration &&
        v.aspectRatio == state.ratio &&
        _sameBuffered(v.buffered, state.bufferedRange)) {
      return;
    }
    state = state.copyWith(
      position: v.position,
      isPlaying: v.isPlaying,
      duration: v.duration,
      buffered: v.buffered,
      currentSubtitle: getCurrentSubtitle(),
      ratio: v.aspectRatio,
      // The video engine's request failure (the stream server answering
      // 403/404/5xx, expired signed links, demuxer failures) — video_player
      // reports it on the controller value; surface it verbatim for the
      // video-request error card. A healthy value clears it.
      playerError: errorNow,
      clearPlayerError: !v.hasError,
    );
  }

  /// Whether the two buffered ranges carry identical start/end points.
  bool _sameBuffered(List<DurationRange> a, List<DurationRange> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].start != b[i].start || a[i].end != b[i].end) return false;
    }
    return true;
  }

  void changeSubtitle(int index) {
    state = state.copyWith(selectedSubtitleIndex: index);
  }

  @override
  void play() {
    if (state.external) return;
    vidController.play();
    state = state.copyWith(isPlaying: true);
    // Cast session live: the local play is the master action — mirror it.
    DlnaCastBridge.instance.pipePlay();
  }

  void playOrPause() {
    if (state.isPlaying) {
      pause();
      return;
    }
    play();
  }

  @override
  void pause() {
    vidController.pause();
    state = state.copyWith(isPlaying: false);
    DlnaCastBridge.instance.pipePause();
  }

  void seek(Duration position) {
    if (state.external) return;
    state = state.copyWith(position: position);
    _seekTarget = position;
    _seekAt = DateTime.now();
    vidController.seekTo(position);
    DlnaCastBridge.instance.pipeSeek(position);
  }

  void seekBy(int seconds) {
    final target = state.position + Duration(seconds: seconds);
    final end = state.duration;
    seek(
      target < Duration.zero
          ? Duration.zero
          : (end > Duration.zero && target > end ? end : target),
    );
  }

  // --- DlnaPlayerSurface (the simplified player the cast session drives) ---

  @override
  Duration get position => state.position;

  @override
  Duration? get duration => state.duration;

  @override
  bool get playing => state.isPlaying;

  @override
  void seekTo(Duration position) => seek(position);

  @override
  Future<void> load(String source) async {
    // Episode/source switch — same machinery as a quality switch: a fresh
    // controller on the new source; the cast session re-pushes it.
    changeVideoQuality(source, fromStart: true);
  }

  @override
  void syncTransport({required bool playing, required Duration position}) {
    // RENDERER→app echo: apply without re-forwarding (no pipe* calls here).
    state = state.copyWith(isPlaying: playing, position: position);
    if (playing) {
      vidController.play();
    } else {
      vidController.pause();
    }
    vidController.seekTo(position);
  }

  void setSpeed(double speed) {
    vidController.setPlaybackSpeed(speed);
    state = state.copyWith(speed: speed);
  }

  /// One step along [speedList].
  void stepSpeed(int by) {
    final at = speedList.indexWhere((s) => s >= state.speed);
    setSpeed(speedList[(at + by).clamp(0, speedList.length - 1)]);
  }

  Timer? _volumeTimer;

  /// Heard but not stored yet; `state` can't be read on dispose.
  double? _unsavedVolume;

  /// Any change is heard: it also unmutes.
  void setVolume(double volume) {
    final next = volume.clamp(0.0, 1.0);
    vidController.setVolume(next);
    state = state.copyWith(volume: next, muted: false);
    // a drag or a held key is one write
    _unsavedVolume = next;
    _volumeTimer?.cancel();
    _volumeTimer = Timer(const Duration(milliseconds: 500), _saveVolume);
  }

  void _saveVolume() {
    _volumeTimer?.cancel();
    final volume = _unsavedVolume;
    if (volume == null) return;
    _unsavedVolume = null;
    MiruSettings.setSettingSync(
      SettingKey.playerVolume,
      volume.toStringAsFixed(2),
    );
  }

  void toggleMute() {
    final muted = !state.muted;
    vidController.setVolume(muted ? 0 : state.volume);
    state = state.copyWith(muted: muted);
  }

  /// Turns the picked track on or off; null = nothing to show.
  bool? toggleSubtitle() {
    if (state.subtitlesRaw.isEmpty) return null;
    if (state.subtitleOn) {
      closeSubtitle();
    } else {
      setSubSelectedIndex(
        state.selectedSubtitleIndex.clamp(0, state.subtitlesRaw.length - 1),
      );
    }
    return state.subtitleOn;
  }

  void setSubtitles(List<Subtitle> subtitles, int index) {
    state = state.copyWith(subtitles: subtitles, selectedSubtitleIndex: index);
  }

  String getCurrentSubtitle() {
    final subtitle = state.subtitles.firstWhere(
      (subtitle) =>
          state.position >= subtitle.start && state.position <= subtitle.end,
      orElse: () =>
          Subtitle(start: Duration.zero, end: Duration.zero, text: ''),
    );
    return subtitle.text;
  }

  void setSubSelectedIndex(int index) {
    final subUrl = state.subtitlesRaw[index].url;
    _log.info(
      'setSubSelectedIndex $index customize=${MiruSettings.getSetting<bool>(SettingKey.subtitleCustomized) ?? false} url=$subUrl',
    );
    state = state.copyWith(
      selectedSubtitleIndex: index,
      isShowSubtitle: false,
      subtitleOn: true,
    );
    _drawSubtitle(true);
    // Customize switch ON: convert the track to SRT (text) so mdk honours
    // subtitle.* color/size/font — mdk ignores them on ASS. The converter
    // passes non-ASS text through unchanged, so this is safe for srt/vtt too;
    // the extension check is skipped because proxy URLs hide the real suffix.
    final customize =
        MiruSettings.getSetting<bool>(SettingKey.subtitleCustomized) ?? false;
    state = state.copyWith(
      subtitleTrackKind: SubtitleUtil.isAss(subUrl)
          ? SubtitleTrackKind.ass
          : SubtitleTrackKind.text,
    );
    if (customize) {
      _loadConvertedSrt(subUrl, index);
      return;
    }
    try {
      vidController.setExternalSubtitle(
        MiruRequest.proxyUrl(subUrl).toString(),
      );
      // mdk discards style set before the external track exists ("pending
      // style changes being discarded"), so re-push after the track is loaded
      // — otherwise the first cue renders with libass defaults and later
      // setProperty calls look like no-ops.
      applySubtitleStyleToEngine(vidController, ownFile: state.subtitleOn);
      state = state.copyWith(subtitles: const []);
      return;
    } catch (_) {
      // Not the fvp platform — software overlay fallback below.
    }
    // Fetch with the stream's headers: the subtitle CDN gates on the same
    // Referer/User-Agent the video source does — a bare URL request 403s.
    SubtitleUtil.parseVttSubtitles(subUrl, headers: _streamHeaders).then((
      value,
    ) {
      setSubtitles(value, index);
    });
  }

  /// Fetches an ASS track, strips its styling to SRT, writes it to a temp
  /// file, and loads that so `subtitle.*` color/size take effect. mdk's
  /// setMedia does not accept a `data:` URI, so a temp file is used. Falls
  /// back to the raw track (and the software overlay) on any failure.
  Future<void> _loadConvertedSrt(String subUrl, int index) async {
    try {
      final raw = await MiruRequest.get(
        subUrl,
        options: Options(headers: _streamHeaders),
      );
      final text = raw is String ? raw : raw.toString();
      final srt = SubtitleUtil.assToSrt(text);
      _log.info(
        'converted track: ${text.length} chars -> ${srt.length} srt, isAss=${SubtitleUtil.isAss(subUrl)}',
      );
      final dir = await Directory.systemTemp.createTemp('miru_sub');
      final file = File('${dir.path}/sub.srt');
      await file.writeAsString(srt);
      _log.info('loading converted srt: ${file.path}');
      vidController.setExternalSubtitle(file.path);
      applySubtitleStyleToEngine(vidController, ownFile: state.subtitleOn);
      // The track decodes asynchronously; a one-shot apply right after
      // setExternalSubtitle races the load and colour/alignment set before the
      // track is ready are dropped (italic, set by a later change, sticks).
      // Re-apply once the decoder has had time to attach.
      Future.delayed(const Duration(milliseconds: 400), () {
        if (vidController.value.isInitialized) {
          applySubtitleStyleToEngine(vidController, ownFile: state.subtitleOn);
        }
      });
      return;
    } catch (_) {
      // Conversion failed — fall through to the raw track / overlay.
    }
    try {
      vidController.setExternalSubtitle(
        MiruRequest.proxyUrl(subUrl).toString(),
      );
      applySubtitleStyleToEngine(vidController, ownFile: state.subtitleOn);
      Future.delayed(const Duration(milliseconds: 400), () {
        if (vidController.value.isInitialized) {
          applySubtitleStyleToEngine(vidController, ownFile: state.subtitleOn);
        }
      });
    } catch (_) {
      SubtitleUtil.parseVttSubtitles(subUrl, headers: _streamHeaders).then((
        value,
      ) {
        setSubtitles(value, index);
      });
    }
  }

  /// Cues mdk has already read stay on screen without the track.
  void _drawSubtitle(bool on) {
    try {
      vidController.setProperty('subtitle', on ? '1' : '0');
    } catch (_) {}
  }

  void closeSubtitle() {
    // Stop the native (libass) render too: mdk keeps drawing the active
    // external subtitle track until it is disabled. No-op when the fvp
    // platform is not the engine (the Dart overlay needs no teardown).
    try {
      vidController.setSubtitleTracks(const []);
    } catch (_) {}
    _drawSubtitle(false);
    state = state.copyWith(
      isShowSubtitle: false,
      subtitleOn: false,
      subtitles: const [],
    );
  }

  void initSubtitle(List<ExtensionBangumiWatchSubtitle>? subtitles) {
    state = state.copyWith(
      subtitleOn: false,
      subtitlesRaw: subtitles,
      isShowSubtitle: false,
      selectedSubtitleIndex: 0,
      subtitles: const [],
      subtitleTrackKind: SubtitleTrackKind.unknown,
    );
  }

  void putVideoDefaultRatio(Size size) {
    defaultSize = size;
  }

  int get length => state.subtitles.length;
  List<Subtitle> get subtitles => state.subtitles;
  int get selectedIndex => state.selectedSubtitleIndex;

  void toggleSettings() {
    state = state.copyWith(showSettings: !state.showSettings);
  }

  /// Same pane again closes it.
  void togglePane(int tab) {
    if (state.showSettings && state.settingsTab == tab) {
      toggleSettings();
    } else {
      openSettings(tab);
    }
  }

  /// Opens the settings surface on a specific pane — the landscape meta
  /// chips deep-link (mirror / resolution / subtitle / speed) instead of
  /// dumping the user on the first tab.
  void openSettings(int tab) {
    state = state.copyWith(settingsTab: tab, showSettings: true);
  }

  /// The mirror on screen: the last one picked, else the source's default.
  String? get mirrorUrl {
    final watch = state.v2watch;
    return _mirrorUrl ?? (watch == null ? null : pickMirror(watch, null)?.url);
  }

  String? _mirrorUrl;

  /// Throws when the mirror does not open; the old stream then plays on.
  Future<void> switchMirror(
    String packageName,
    pb_extension.ExtensionMirror mirror,
  ) async {
    final ticket = ++_switchTicket;
    final result = await MiruCoreEndpoint.mirror(packageName, mirror.url);
    if (result is! pb_extension.ExtensionBangumiWatch) {
      throw StateError('mirror ${mirror.name} has no video');
    }
    // A mirror's url may be a multi-variant master — collapse it to one
    // variant like the initial load. The same fetch also carries the
    // variant map (no second manifest GET).
    final src = await resolvePlayback(result.url, result.headers);
    if (!ref.mounted || ticket != _switchTicket) return;
    final fresh = _getController(
      src.playbackUrl,
      result.headers,
      watch_data.torrentOf(result),
      null,
    );
    if (!await _open(fresh, ticket)) return;
    _seekTarget = null;
    _mirrorUrl = mirror.url;
    // The cast engine is fed streamHeaders — keep it in step with the
    // headers the new controller actually uses, so both engines send the
    // same requests after a mirror switch.
    _streamHeaders = result.headers;
    final playing = state.isPlaying;
    final old = vidController;
    old.removeListener(_updatePosition);
    vidController = fresh;
    fresh.addListener(_updatePosition);
    _carryOver(fresh);
    if (playing) fresh.play();
    state = state.copyWith(
      playbackEpoch: state.playbackEpoch + 1,
      duration: fresh.value.duration,
      isPlaying: playing,
      ratio: fresh.value.aspectRatio,
      qualityMap: src.qualityMap,
      clearPlayerError: true,
    );
    initSubtitle(result.subtitles);
    // The old controller stays the bound surface until this state write
    // rebuilds the video consumer; dispose it after that frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  bool _opened = false;

  /// True once: the stream is new and another player's.
  bool takeExternal() {
    if (!state.external || _opened) return false;
    return _opened = true;
  }

  /// The engine takes the stream back, from where the other player left it.
  void playHere() {
    if (!state.external) return;
    state = state.copyWith(external: false, position: Duration.zero);
    _start();
  }

  /// Goes on in [player], and here from where it stopped. Throws when it
  /// does not open; the video then plays here. [from]: instead of the start.
  Future<void> openExternal(
    ExternalPlayer player,
    String title, {
    Duration? from,
  }) async {
    final playing = state.isPlaying;
    final on = state.subtitleOn ? state.selectedSubtitleIndex : 0;
    final subtitles = state.subtitlesRaw;
    if (from != null) _from = from;
    if (playing) pause();
    try {
      final stopped = await player.open(
        ExternalVideo(
          title: title,
          url: vidController.dataSource,
          path: _familyLocalPath,
          headers: _streamHeaders,
          subtitles: [
            for (final (i, it) in [
              ...subtitles.indexed,
            ].sorted((a, b) => (b.$1 == on ? 1 : 0) - (a.$1 == on ? 1 : 0)))
              (
                name: [
                  it.title,
                  it.language,
                  '${i + 1}',
                ].firstWhere((name) => name.isNotEmpty),
                url: it.url,
              ),
          ],
          position: state.external ? _from : state.position,
        ),
      );
      if (stopped == null || !ref.mounted) return;
      if (!state.external) return seek(stopped.position);
      _from = stopped.position;
      // both, or the history would count against nothing
      if (stopped.duration > Duration.zero) {
        state = state.copyWith(
          position: stopped.position,
          duration: stopped.duration,
        );
      }
    } catch (_) {
      if (ref.mounted) {
        playHere();
        if (playing) play();
      }
      rethrow;
    }
  }

  /// Counts the stream switches: only the last one picked may land.
  int _switchTicket = 0;

  /// Readies [fresh] at the current place while the old stream plays on.
  /// False = the page closed or a later pick won; [fresh] is gone then.
  Future<bool> _open(
    VideoPlayerController fresh,
    int ticket, {
    bool fromStart = false,
  }) async {
    try {
      await fresh.initialize();
      if (ref.mounted && ticket == _switchTicket) {
        final place = fromStart ? Duration.zero : state.position;
        if (place > Duration.zero && place < fresh.value.duration) {
          await fresh.seekTo(place);
        }
        if (ref.mounted && ticket == _switchTicket) {
          vidController.pause();
          return true;
        }
      }
    } catch (_) {
      fresh.dispose();
      rethrow;
    }
    fresh.dispose();
    return false;
  }
}
