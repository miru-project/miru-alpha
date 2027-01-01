import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/player_keymap_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/desktop_player_bars.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/desktop_player_status.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_seek_burst.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_shortcuts_dialog.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_theme.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_window.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Mouse and keyboard over the video: click plays or pauses, double-click is
/// fullscreen, the wheel is volume, keys come from [playerKeymapProvider].
class DesktopPlayer extends ConsumerStatefulWidget {
  const DesktopPlayer({
    super.key,
    required this.vidPr,
    required this.epProvider,
    required this.onClose,
    required this.meta,
    this.stageKey,
    this.actions,
  });

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final VoidCallback onClose;
  final ExtensionMeta meta;
  final GlobalKey? stageKey;
  final WatchActions? actions;

  @override
  ConsumerState<DesktopPlayer> createState() => _DesktopPlayerState();
}

typedef _Hud = ({IconData icon, String label, double? level});

class _DesktopPlayerState extends ConsumerState<DesktopPlayer> {
  static const _jump = 30;
  static const _volumeStep = .05;

  bool _started = false;
  SeekBurst? _burst;
  _Hud? _hud;
  Timer? _hudTimer;
  DateTime _lastClick = DateTime(0);
  FocusScopeNode? _scope;

  VideoPlayerNotifier get _player => ref.read(widget.vidPr.notifier);
  VideoPlayerTickState get _state => ref.read(widget.vidPr);

  @override
  void initState() {
    super.initState();
    // ahead of a focused button: Space must not press it
    FocusManager.instance.addEarlyKeyEventHandler(_onKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _player.setShowControls(true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = FocusScope.of(context);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    _hudTimer?.cancel();
    super.dispose();
  }

  /// Not under a dialog or another page, not while typing.
  bool get _listening {
    final focus = FocusManager.instance.primaryFocus;
    final scope = _scope;
    if (focus == null || scope == null) return true;
    if (focus.context?.findAncestorWidgetOfExactType<EditableText>() != null) {
      return false;
    }
    return focus == scope ||
        focus.ancestors.contains(scope) ||
        scope.ancestors.contains(focus);
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyUpEvent || !mounted || !_listening) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) return _back();
    final action = ref
        .read(playerKeymapProvider.notifier)
        .actionOf(.pressed(event.logicalKey));
    if (action == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent || action.repeats) _run(action);
    return KeyEventResult.handled;
  }

  KeyEventResult _back() {
    if (PlayerWindow.isFullscreen) {
      _fullscreen();
    } else if (_state.showSettings) {
      _player.toggleSettings();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _run(PlayerAction action) {
    // nothing plays here to act on
    if (_state.external &&
        !const {
          PlayerAction.previousEpisode,
          PlayerAction.nextEpisode,
          PlayerAction.fullscreen,
          PlayerAction.shortcuts,
        }.contains(action)) {
      return;
    }
    final step = MiruSettings.getSettingSync<int>(SettingKey.playerSeekStep);
    switch (action) {
      case .playPause:
        _playPause();
      case .seekBack:
        _seek(-step);
      case .seekForward:
        _seek(step);
      case .jumpBack:
        _seek(-_jump);
      case .jumpForward:
        _seek(_jump);
      case .previousEpisode:
        stepEpisode(ref, widget.epProvider, -1);
      case .nextEpisode:
        stepEpisode(ref, widget.epProvider, 1);
      case .speedDown:
        _speed(() => _player.stepSpeed(-1));
      case .speedUp:
        _speed(() => _player.stepSpeed(1));
      case .speedReset:
        _speed(() => _player.setSpeed(1));
      case .volumeUp:
        _volume(_volumeStep);
      case .volumeDown:
        _volume(-_volumeStep);
      case .mute:
        _player.toggleMute();
        _showVolume();
      case .fullscreen:
        _fullscreen();
      case .fitWidth:
        _fitWidth();
      case .subtitles:
        _subtitles();
      case .episodes:
        _player.togglePane(0);
      case .shortcuts:
        showPlayerShortcutsDialog(context);
    }
  }

  /// Where the pointer last counted as moved.
  Offset? _pointer;

  /// A resting mouse still trembles: that must not hold the bars.
  void _onHover(PointerHoverEvent event) {
    final from = _pointer;
    if (from != null && (event.position - from).distance < 4) return;
    _pointer = event.position;
    _player.setShowControls(true);
  }

  void _playPause() {
    _player.playOrPause();
    _player.setShowControls(true);
  }

  void _seek(int seconds) {
    _player.seekBy(seconds);
    _player.setShowControls(true);
    if (!MiruSettings.getSettingSync<bool>(SettingKey.playerSeekFeedback)) {
      return;
    }
    setState(
      () => _burst = SeekBurst.after(
        _burst,
        forward: seconds > 0,
        step: seconds.abs(),
      ),
    );
  }

  void _speed(VoidCallback change) {
    change();
    _show((
      icon: FLucideIcons.gauge,
      label: speedLabel(_state.speed),
      level: null,
    ));
  }

  void _volume(double by) {
    _player.setVolume(_state.volume + by);
    _showVolume();
  }

  void _showVolume() {
    final level = _state.muted ? 0.0 : _state.volume;
    _show((
      icon: volumeIcon(level),
      label: '${(level * 100).round()}%',
      level: level,
    ));
  }

  void _subtitles() {
    final on = _player.toggleSubtitle();
    _show((
      icon: on == true ? FLucideIcons.captions : FLucideIcons.captionsOff,
      label: switch (on) {
        null => 'watch.no_subtitles',
        true => 'player_keys.subtitles_on',
        false => 'player_keys.subtitles_off',
      }.i18n,
      level: null,
    ));
  }

  void _fitWidth() {
    ref.read(playerFitWidthProvider.notifier).toggle();
    final on = ref.read(playerFitWidthProvider);
    _show((
      icon: fitIcon(fitWidth: on),
      label: (on ? 'player_keys.fit_width' : 'player_keys.fit_whole').i18n,
      level: null,
    ));
  }

  void _fullscreen() => setState(PlayerWindow.toggleFullscreen);

  void _show(_Hud hud) {
    _hudTimer?.cancel();
    setState(() => _hud = hud);
    _hudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _hud = null);
    });
  }

  /// Acts at once; a second click undoes it and goes fullscreen, so a single
  /// click never waits to see whether another follows.
  void _click() {
    final now = DateTime.now();
    final double = now.difference(_lastClick) < kDoubleTapTimeout;
    _lastClick = double ? DateTime(0) : now;
    _playPause();
    if (double) _fullscreen();
  }

  @override
  Widget build(BuildContext context) {
    // the window answers later: its new size brings the right icon
    MediaQuery.sizeOf(context);
    // once: seeking back to the start is no loading
    _started |= ref.watch(
      widget.vidPr.select((s) => s.position > Duration.zero && !s.external),
    );
    final external = ref.watch(widget.vidPr.select((s) => s.external));
    final failed = ref.watch(widget.vidPr.select((s) => s.playerError != null));
    // no picture: the header stays as the way out, the rest has nothing to do
    final pending = !_started || failed || external;
    final shown =
        ref.watch(widget.vidPr.select((s) => s.showControls)) || pending;
    return PlayerTheme(
      touch: false,
      child: MouseRegion(
        cursor: shown ? MouseCursor.defer : SystemMouseCursors.none,
        onHover: _onHover,
        // a drag sends no hover
        child: Listener(
          onPointerMove: (_) => _player.setShowControls(true),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                onPointerSignal: (event) {
                  if (event is! PointerScrollEvent ||
                      event.scrollDelta.dy == 0) {
                    return;
                  }
                  _volume(
                    event.scrollDelta.dy < 0 ? _volumeStep : -_volumeStep,
                  );
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: _click,
                ),
              ),
              DesktopPlayerStatus(
                vidPr: widget.vidPr,
                meta: widget.meta,
                stageKey: widget.stageKey,
                epProvider: widget.epProvider,
                title: ref.watch(widget.epProvider.select((e) => e.name)),
                episode: ref.watch(
                  widget.epProvider.select(
                    (e) => episodeLineAt(
                      e.epGroup[e.selectedGroupIndex].urls,
                      e.selectedEpisodeIndex,
                    ),
                  ),
                ),
                actions: widget.actions,
              ),
              if (_burst case final burst?)
                IgnorePointer(
                  child: PlayerSeekBurst(
                    burst: burst,
                    onDone: () => setState(() => _burst = null),
                  ),
                ),
              IgnorePointer(
                child: Align(
                  alignment: const Alignment(0, -.7),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: _hud == null
                        ? const SizedBox.shrink()
                        : PlayerHud(
                            icon: Icon(_hud!.icon),
                            label: _hud!.label,
                            level: _hud!.level,
                          ),
                  ),
                ),
              ),
              IgnorePointer(
                ignoring: !shown,
                child: ExcludeFocus(
                  excluding: !shown,
                  child: AnimatedOpacity(
                    opacity: shown ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Column(
                      children: [
                        DesktopPlayerHeader(
                          epProvider: widget.epProvider,
                          onClose: widget.onClose,
                        ),
                        const Spacer(),
                        if (!pending)
                          DesktopPlayerFooter(
                            vidPr: widget.vidPr,
                            epProvider: widget.epProvider,
                            fullscreen: PlayerWindow.isFullscreen,
                            onAction: _run,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
