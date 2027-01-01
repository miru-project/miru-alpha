import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/cast/dlna_cast_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/stream_failure_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/cast_sheet.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/external_player.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/resume_offer.dart';
import 'package:miru_alpha/ui/features/watch/widget/rotation_notice.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage_canvas.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_gesture.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_landscape_controls.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/seek_bar.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_theme.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/side_settings_menu.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/subtitle.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/ui/features/watch/widget/player_chrome_scrim.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/external_player.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';
import 'package:video_player/video_player.dart';

/// The top video canvas of the mobile watch page: the [VideoPlayer] surface,
/// subtitle overlay, gesture layer and the auto-hiding controls overlay from
/// the reference mock (back / title / captions, seek ±10 + play cluster,
/// scrubber + timestamps + fullscreen). Reuses the fullscreen player's
/// [MobileGestureOverlay], [SeekBar], [VideoPlayerSubtitle] and
/// [SideSettingsMenu] so both layouts share one behaviour set.
class WatchVideoViewport extends HookConsumerWidget {
  const WatchVideoViewport({
    super.key,
    required this.vidPr,
    required this.epProvider,
    required this.meta,
    required this.title,
    required this.episodeName,
    required this.videoType,
    required this.fullscreen,
    required this.onToggleFullscreen,
    required this.onClose,
    this.autoRotate,
    this.onToggleAutoRotate,
    this.onPullDown,
    this.rotationNotice,
    this.loadingCanvas,
    this.actions,
    this.surface,
  });

  /// Stands in for the engine's picture (catalog, tests).
  @visibleForTesting
  final Widget? surface;

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final ExtensionMeta meta;
  final String title;
  final String episodeName;
  final String videoType;
  final bool fullscreen;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onClose;

  /// Auto-rotation state + toggle for the sensor-driven fullscreen switch.
  /// The button renders only when the page passes [onToggleAutoRotate].
  final bool? autoRotate;
  final VoidCallback? onToggleAutoRotate;

  /// Swiping the picture down; null where the video can't float.
  final PlayerPullDown? onPullDown;

  /// Key of the page's loading picture, taken over until the video plays.
  final GlobalKey? loadingCanvas;

  /// The page's ways on from a failure; without them only the same stream.
  final WatchActions? actions;

  /// What auto rotation just did, while it is worth telling.
  final RotationNotice? rotationNotice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showControls = ref.watch(vidPr.select((s) => s.showControls));
    final showSettings = ref.watch(vidPr.select((s) => s.showSettings));
    final playerError = ref.watch(vidPr.select((s) => s.playerError));
    final asked = ref.watch(streamFailureProvider(vidPr));
    final failure = asked.isLoading ? null : asked.value;
    ref.listen(streamFailureProvider(vidPr), (_, next) {
      if (next.value?.cause == .file) actions?.onRetry?.call();
    });
    final player = ref.read(vidPr.notifier);
    final mirrors = otherMirrors(
      ref.watch(vidPr.select((s) => s.v2watch)),
      player.mirrorUrl,
    );
    final external = ref.watch(vidPr.select((s) => s.external));
    WatchStage stage(WatchFailure? failure) => WatchStage(
      meta: meta,
      episode: episodeName,
      step: .source,
      mirrors: mirrors,
      failure: failure,
      actions:
          actions ??
          (
            onRetry: () => player.retryWith(player.vidController.dataSource),
            onMirror: null,
          ),
    );

    // The engine is black from the first request to the first frame: the
    // loading picture stays until the video moves. Once only, seeking back to
    // the start is no loading; on a TV the picture is there, not here.
    final started = useRef(surface != null);
    started.value |= ref.watch(
      vidPr.select((s) => s.position > Duration.zero && !s.external),
    );
    started.value |= ref.watch(
      dlnaCastProvider.select((s) => s.castUrl != null),
    );

    final settingsWidth =
        // room for a finger-sized list, the picture keeps the larger part
        (MediaQuery.sizeOf(context).width * .4).clamp(300.0, 380.0) +
        (fullscreen ? MediaQuery.paddingOf(context).right : 0);

    // Half-covered controls beside the panel read as broken: it replaces them.
    final panelOpen = fullscreen && showSettings;
    final chrome = showControls && !panelOpen;

    return PlayerTheme(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Colors.black),
            // video surface; makes room for the panel
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: 0,
              top: 0,
              bottom: 0,
              right: panelOpen ? settingsWidth : 0,
              child: Consumer(
                builder: (context, ref, _) {
                  // (ratio, playbackEpoch): the epoch rebinds the VideoPlayer to
                  // the fresh controller after a quality/mirror swap even when
                  // the new stream's aspect ratio is unchanged.
                  final (ratio, _) = ref.watch(
                    vidPr.select((s) => (s.ratio, s.playbackEpoch)),
                  );
                  return Center(
                    child: AspectRatio(
                      aspectRatio: ratio == 0 ? 16 / 9 : ratio,
                      child:
                          surface ??
                          VideoPlayer(ref.read(vidPr.notifier).vidController),
                    ),
                  );
                },
              ),
            ),
            // subtitle cue
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: 0,
              // Only the fullscreen player docks the settings panel; the
              // portrait page opens it as a bottom sheet (see the source
              // pill), so the cue never shifts there.
              right: showSettings && fullscreen ? settingsWidth : 0,
              top: 0,
              bottom: 0,
              child: VideoPlayerSubtitle(vidProvider: vidPr),
            ),
            // gestures + auto-hiding controls
            MobileGestureOverlay(
              vidPr: vidPr,
              onPullDown: onPullDown,
              controls: AnimatedOpacity(
                opacity: chrome ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: IgnorePointer(
                  ignoring: !chrome,
                  child: fullscreen && DeviceUtil.isMobileLayout(context)
                      ? MobileLandscapeControls(
                          vidPr: vidPr,
                          epProvider: epProvider,
                          title: title,
                          episodeName: episodeName,
                          videoType: videoType,
                          onToggleFullscreen: onToggleFullscreen,
                          onClose: onClose,
                          autoRotate: autoRotate,
                          onToggleAutoRotate: onToggleAutoRotate,
                        )
                      : _ControlsOverlay(
                          page: context,
                          vidPr: vidPr,
                          epProvider: epProvider,
                          meta: meta,
                          title: title,
                          episodeName: episodeName,
                          videoType: videoType,
                          fullscreen: fullscreen,
                          onToggleFullscreen: onToggleFullscreen,
                          onClose: onClose,
                          autoRotate: autoRotate,
                          onToggleAutoRotate: onToggleAutoRotate,
                          canFloat: onPullDown != null,
                          showTitle: rotationNotice == null,
                        ),
                ),
              ),
            ),
            RotationNoticeHud(notice: rotationNotice, landscape: fullscreen),
            // over the seek bar, clear of the discs
            Positioned(
              left:
                  kLandscapeEdge +
                  (fullscreen ? landscapeInsets(context).left : 0),
              bottom: fullscreen
                  ? landscapeInsets(context).bottom +
                        kLandscapeSeekRow +
                        kLandscapeDockRow
                  : 68,
              child: ConstrainedBox(
                // upright, only the room beside the play disc
                constraints: BoxConstraints(
                  maxWidth: fullscreen
                      ? double.infinity
                      : MediaQuery.widthOf(context) / 2 -
                            28 -
                            4 -
                            kLandscapeEdge,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: ResumeOffer(
                    vidPr: vidPr,
                    epProvider: epProvider,
                    compact: !fullscreen,
                  ),
                ),
              ),
            ),
            // over the controls: they have nothing to control yet. One view
            // from the first request on, so its line slides to the error too.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, ?current],
              ),
              child: external
                  ? ExternalCanvas(
                      vidPr: vidPr,
                      epProvider: epProvider,
                      title: title,
                      episodeName: episodeName,
                      onMirror: actions?.onMirror,
                      onBack: onClose,
                    )
                  : started.value && playerError == null
                  ? const SizedBox.shrink()
                  : WatchStageCanvas(
                      key: started.value
                          ? const ValueKey('stopped')
                          : loadingCanvas,
                      title: title,
                      episodeName: episodeName,
                      onBack: onClose,
                      stage: stage(failure),
                    ),
            ),
            // side settings panel — fullscreen only (the portrait page opens
            // the same content as a bottom sheet from the source pill; the
            // panel could not fit the ~230px 16:9 box).
            if (panelOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: ref.read(vidPr.notifier).toggleSettings,
                ),
              ),
            if (fullscreen)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                top: 0,
                bottom: 0,
                right: showSettings ? 0 : -settingsWidth,
                width: settingsWidth,
                child: TickerMode(
                  enabled: showSettings,
                  child: SideSettingsMenu(
                    vidPr: vidPr,
                    epProvdier: epProvider,
                    width: settingsWidth,
                    meta: meta,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The mock's control rows. Text sits on the raw video canvas, so colours
/// are explicit whites on scrims rather than theme tokens.
class _ControlsOverlay extends ConsumerWidget {
  const _ControlsOverlay({
    required this.page,
    required this.vidPr,
    required this.epProvider,
    required this.meta,
    required this.title,
    required this.episodeName,
    required this.videoType,
    required this.fullscreen,
    required this.onToggleFullscreen,
    required this.onClose,
    this.autoRotate,
    this.onToggleAutoRotate,
    this.canFloat = false,
    this.showTitle = true,
  });

  /// Sheets open from here: they keep the app's theme, not the canvas's.
  final BuildContext page;
  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final ExtensionMeta meta;
  final String title;
  final String episodeName;
  final String videoType;
  final bool fullscreen;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onClose;
  final bool? autoRotate;
  final VoidCallback? onToggleAutoRotate;

  /// Closing sends the video to the floating window.
  final bool canFloat;

  /// Off while the rotation notice stands in its place.
  final bool showTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(vidPr.select((s) => s.isPlaying));
    final position = ref.watch(vidPr.select((s) => s.position));
    final duration = ref.watch(vidPr.select((s) => s.duration));
    final locked = ref.watch(vidPr.select((s) => s.locked));
    final notifier = ref.read(vidPr.notifier);

    // Sheet tab order: [Mirrors], Resolution, Subtitle, Speed (Episodes tab
    // dropped in portrait — the base page already lists episodes); the
    // shared chips row computes the deep-link indices from baseTab 0.
    void openSettings(int tab) => showPlayerSettingsSheet(
      page,
      vidPr: vidPr,
      epProvider: epProvider,
      meta: meta,
      initialTab: tab,
      showEpisodes: false,
    );

    // While locked the whole chrome collapses to the unlock pill (the same
    // contract the landscape controls follow): the gesture layer swallows
    // playback gestures, and a tap re-shows the chrome — which is just the
    // pill — so there is always a way back.
    if (locked) {
      return PlayerUnlockButton(onPress: () => notifier.setLocked(false));
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // taps on the scrim belong to the gestures below
        const IgnorePointer(child: PlayerChromeScrim(landscape: false)),
        SafeArea(
          top: !fullscreen,
          bottom: false,
          // The mock's condensed portrait chrome: top row + seek section =
          // ~107 fixed (the episode-pill row is gone — the header meta below
          // the canvas carries that context), and the center play disc floats
          // as a Stack layer so it can never re-introduce a Column overflow.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final canvasH = constraints.maxHeight;
              // The play disc floats as a Stack layer, never a Column child —
              // an in-flow cluster was the RenderFlex overflow. It is plainly
              // CENTERED: with the pill row gone the chrome is symmetric
              // (top row 54 above, seek section 53 below), so the canvas
              // midpoint sits mid-band on every device. The old fixed 224px
              // threshold hid the disc on Android phones: the status-bar
              // SafeArea inset (~35px) shrinks the LayoutBuilder budget to
              // ~194px even though the canvas itself is ~229px.
              final showDisc = canvasH >= 170;
              final discSize = canvasH >= 206 ? 56.0 : 44.0;
              // StackFit.expand is load-bearing: with a plain Stack, the only
              // non-positioned child (the disc) sizes the Stack — the whole
              // chrome collapsed into a 56x84 corner once before.
              return Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Column(
                      children: [
                        // top row: back · centered title stack (Now Playing / show
                        // name) · cast. The mock keeps the chrome left/right actions and
                        // pushes the title to the center, so the episode pill and the
                        // subtitle/lock chips move to the video's own overlay row.
                        Padding(
                          // glyphs of the 44 buttons stand on the 16 gutter
                          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                          child: Row(
                            children: [
                              PlayerCircleButton(
                                onPress: onClose,
                                semanticLabel: canFloat
                                    ? 'watch.pip'.i18n
                                    : 'common.back'.i18n,
                                icon: Icon(
                                  canFloat
                                      ? FLucideIcons.chevronDown
                                      : FLucideIcons.chevronLeft,
                                  size: canFloat ? 24 : 20,
                                ),
                              ),
                              // the show and episode are named right below
                              Expanded(
                                child: AnimatedOpacity(
                                  opacity: showTitle ? 1 : 0,
                                  duration: const Duration(milliseconds: 150),
                                  child: PortraitTitle(
                                    after: ExternalPlayer.current() == .off
                                        ? 2
                                        : 3,
                                  ),
                                ),
                              ),
                              // Auto-rotation toggle: arms/disarms the
                              // sensor-driven fullscreen switch (default off).
                              if (onToggleAutoRotate != null)
                                PlayerAutoRotateButton(
                                  enabled: autoRotate ?? false,
                                  onPress: onToggleAutoRotate!,
                                ),
                              ExternalPlayerButton(
                                vidPr: vidPr,
                                title: title,
                                episodeName: episodeName,
                                size: 20,
                              ),
                              // Cast affordance: opens the DLNA renderer
                              // picker (SSDP search on the local network,
                              // dlna_dart). The portrait mock's trailing
                              // action.
                              PlayerCircleButton(
                                onPress: () => showDlnaCastSheet(
                                  page,
                                  vidPr: vidPr,
                                  title: title,
                                ),
                                semanticLabel: 'watch.cast'.i18n,
                                icon: const Icon(FLucideIcons.cast, size: 20),
                              ),
                            ],
                          ),
                        ),
                        // The mock's portrait canvas is deliberately spare:
                        // top bar, center disc, bottom scrubber. The group
                        // and mirror chips ride the scrubber row (selection
                        // without leaving the player); subtitle/quality
                        // chips appear when the stream carries them.
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(left: 16, right: 4),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: SizedBox(
                                  height: 24,
                                  child: SeekBar(vidPr: vidPr),
                                ),
                              ),
                              Row(
                                children: [
                                  PlayerTime(
                                    '${playerTime(position)} / ${playerTime(duration)}',
                                  ),
                                  const SizedBox(width: 12),
                                  // The mock's meta row: mirror · subtitle ·
                                  // quality · speed chips (shared atom with the
                                  // landscape dock), each deep-linking into the
                                  // settings sheet, then the fullscreen toggle.
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: PlayerSettingsChips(
                                        vidPr: vidPr,
                                        baseTab: 0,
                                        onOpenTab: openSettings,
                                      ),
                                    ),
                                  ),
                                  PlayerCircleButton(
                                    onPress: onToggleFullscreen,
                                    semanticLabel: 'watch.fullscreen'.i18n,
                                    icon: const Icon(
                                      FLucideIcons.maximize,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // The floating center play button: a Stack layer above the
                  // chrome column, plainly centered — with the pill row gone
                  // the chrome is symmetric (top row 54 / seek section 53), so
                  // the canvas midpoint clears both bars on every device
                  // (worst case H=194: 25px to the title, 16px to the seek).
                  if (showDisc)
                    Align(
                      child: PlayerPlayPauseDisc(
                        isPlaying: isPlaying,
                        onPress: notifier.playOrPause,
                        box: discSize,
                        iconSize: discSize * 0.46,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The portrait canvas' heading, shared with the loading and error screens.
class PortraitTitle extends StatelessWidget {
  const PortraitTitle({super.key, this.after = 2});

  /// Buttons after it; one stands before.
  final int after;

  @override
  Widget build(BuildContext context) => Padding(
    // keeps it on the middle
    padding: EdgeInsets.only(left: 44.0 * (after - 1)),
    child: Text(
      'watch.now_playing'.i18n,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.theme.typography.body.sm.copyWith(
        color: context.theme.colors.foreground,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
