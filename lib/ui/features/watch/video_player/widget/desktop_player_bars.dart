import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/player_keymap_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/window_drag_bar.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/external_player.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/play_pause_glyph.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_shortcuts_dialog.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_tip.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/resume_offer.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/seek_bar.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/external_player.dart';

String speedLabel(double s) => '${s % 1 == 0 ? s.toStringAsFixed(1) : s}x';

IconData volumeIcon(double level) => switch (level) {
  <= 0 => FLucideIcons.volumeX,
  < .5 => FLucideIcons.volume1,
  _ => FLucideIcons.volume2,
};

/// What the picture does now.
IconData fitIcon({required bool fitWidth}) =>
    fitWidth ? FLucideIcons.unfoldHorizontal : FLucideIcons.foldHorizontal;

/// Plays the episode [by] places away in the open group, if there is one.
void stepEpisode(WidgetRef ref, EpisodeNotifierProvider epProvider, int by) {
  final episodes = ref.read(epProvider.notifier);
  final next = episodes.selectedIndex + by;
  if (next < 0 || next >= episodes.epLength) return;
  episodes.selectEpisode(episodes.selectedGroupIndex, next);
}

/// Shade under the bars, so white reads on any picture.
BoxDecoration _shade({required bool top}) => BoxDecoration(
  gradient: LinearGradient(
    begin: top ? Alignment.topCenter : Alignment.bottomCenter,
    end: top ? Alignment.bottomCenter : Alignment.topCenter,
    colors: const [Color(0xD9000000), Color(0x99000000), Color(0x00000000)],
    stops: const [0, .55, 1],
  ),
);

/// Title, episode, way out at the far right. The empty part drags the window.
class DesktopPlayerHeader extends ConsumerWidget {
  const DesktopPlayerHeader({
    super.key,
    required this.epProvider,
    required this.onClose,
  });

  final EpisodeNotifierProvider epProvider;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FThemeData(:colors, :typography) = context.theme;
    final ep = ref.watch(epProvider);
    final group = ep.epGroup[ep.selectedGroupIndex];
    return DecoratedBox(
      decoration: _shade(top: true),
      child: WindowDragBar(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 28),
          child: Row(
            children: [
              Expanded(
                child: IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ep.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.lg.copyWith(
                          color: colors.foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${group.title} · ${group.urls[ep.selectedEpisodeIndex].name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.sm.copyWith(
                          color: const Color(0xCCFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PlayerTip(
                'common.back'.i18n,
                below: true,
                child: FButton.icon(
                  variant: .ghost,
                  semanticsLabel: 'common.back'.i18n,
                  onPress: onClose,
                  child: const Icon(FLucideIcons.chevronDown, size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DesktopPlayerFooter extends ConsumerWidget {
  const DesktopPlayerFooter({
    super.key,
    required this.vidPr,
    required this.epProvider,
    required this.fullscreen,
    required this.onAction,
  });

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final bool fullscreen;

  /// The same path the keys take.
  final ValueChanged<PlayerAction> onAction;

  /// Below this the volume slider goes; its button, keys and wheel stay.
  static const _wide = 680.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(vidPr.select((s) => s.isPlaying));
    final speed = ref.watch(vidPr.select((s) => s.speed));
    final volume = ref.watch(vidPr.select((s) => s.muted ? 0.0 : s.volume));
    // the panel's tabs: episodes, (mirrors), resolution, subtitles, speed
    final subtitlePane = ref.watch(
      vidPr.select((s) => (s.v2watch?.groups.isNotEmpty ?? false) ? 3 : 2),
    );
    final fitWidth = ref.watch(playerFitWidthProvider);
    final ep = ref.watch(epProvider);
    final external = ExternalPlayer.current();
    final episodes = ref.read(epProvider.notifier);
    final player = ref.read(vidPr.notifier);

    Widget button(
      IconData icon,
      PlayerAction action, {
      String? label,
      bool enabled = true,
    }) => _BarButton(
      action: action,
      label: label,
      onPress: enabled ? () => onAction(action) : null,
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween(begin: .6, end: 1.0).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(icon, key: ValueKey(icon), size: 18),
      ),
    );

    return DecoratedBox(
      decoration: _shade(top: false),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 36, 20, 10),
        child: LayoutBuilder(
          builder: (context, box) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // part of the bar: comes and goes with it
              Align(
                alignment: Alignment.centerLeft,
                child: ResumeOffer(vidPr: vidPr, epProvider: epProvider),
              ),
              _HoverTime(
                vidPr: vidPr,
                child: SizedBox(height: 20, child: SeekBar(vidPr: vidPr)),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  button(
                    FLucideIcons.skipBack,
                    .previousEpisode,
                    enabled: episodes.selectedIndex > 0,
                  ),
                  _BarButton(
                    action: .playPause,
                    onPress: () => onAction(.playPause),
                    child: PlayPauseGlyph(playing: playing, size: 18),
                  ),
                  button(
                    FLucideIcons.skipForward,
                    .nextEpisode,
                    enabled: episodes.selectedIndex < episodes.epLength - 1,
                  ),
                  const SizedBox(width: 8),
                  button(
                    volumeIcon(volume),
                    .mute,
                    label: volume == 0 ? 'player_keys.unmute'.i18n : null,
                  ),
                  if (box.maxWidth >= _wide)
                    _VolumeSlider(value: volume, onChanged: player.setVolume),
                  const SizedBox(width: 12),
                  Expanded(child: _Time(vidPr: vidPr)),
                  _BarButton(
                    label: 'watch.speed'.i18n,
                    onPress: () => player.togglePane(subtitlePane + 1),
                    child: Text(speedLabel(speed)),
                  ),
                  _BarButton(
                    label: 'watch.tab_subtitle'.i18n,
                    onPress: () => player.togglePane(subtitlePane),
                    child: const Icon(FLucideIcons.captions, size: 18),
                  ),
                  button(FLucideIcons.listVideo, .episodes),
                  if (external != .off)
                    _BarButton(
                      label: externalPlayerLabel(external),
                      onPress: () => openExternalPlayer(
                        player,
                        external,
                        ep.name,
                        ep
                            .epGroup[ep.selectedGroupIndex]
                            .urls[ep.selectedEpisodeIndex]
                            .name,
                      ),
                      child: const Icon(
                        FLucideIcons.squareArrowOutUpRight,
                        size: 18,
                      ),
                    ),
                  button(FLucideIcons.keyboard, .shortcuts),
                  // the icon shows what a press does
                  button(
                    fitIcon(fitWidth: !fitWidth),
                    .fitWidth,
                    label: fitWidth ? 'player_keys.fit_whole'.i18n : null,
                  ),
                  button(
                    fullscreen ? FLucideIcons.minimize : FLucideIcons.maximize,
                    .fullscreen,
                    label: fullscreen ? 'watch.exit_fullscreen'.i18n : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Named on hover, with the key that does the same.
class _BarButton extends ConsumerWidget {
  const _BarButton({
    required this.onPress,
    required this.child,
    this.action,
    this.label,
  });

  final PlayerAction? action;

  /// Null = the action's own name.
  final String? label;
  final VoidCallback? onPress;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = label ?? playerActionLabel(action!);
    final key = action == null
        ? null
        : ref.watch(playerKeymapProvider.select((keys) => keys[action]));
    return PlayerTip(
      name,
      shortcut: key?.label,
      child: FButton.icon(
        variant: .ghost,
        semanticsLabel: name,
        onPress: onPress,
        child: child,
      ),
    );
  }
}

class _Time extends ConsumerWidget {
  const _Time({required this.vidPr});

  final VideoPlayerNotifierProvider vidPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(vidPr.select((s) => s.position.inSeconds));
    final duration = ref.watch(vidPr.select((s) => s.duration));
    return Text(
      '${playerTime(Duration(seconds: position))} / ${playerTime(duration)}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.theme.typography.body.sm.copyWith(
        color: context.theme.colors.foreground,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = context.theme.colors.foreground;
    return SizedBox(
      width: 88,
      height: 24,
      child: Material(
        color: Colors.transparent,
        child: SliderTheme(
          data: SliderThemeData(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            trackHeight: 3,
            activeTrackColor: color,
            inactiveTrackColor: const Color(0x4DFFFFFF),
            thumbColor: color,
            overlayColor: Colors.transparent,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 5,
              elevation: 0,
              pressedElevation: 0,
            ),
          ),
          child: Slider(
            value: value,
            onChanged: onChanged,
            semanticFormatterCallback: (v) =>
                '${'player_keys.volume'.i18n} ${(v * 100).round()}%',
          ),
        ),
      ),
    );
  }
}

/// The time under the pointer, above the seek bar.
class _HoverTime extends HookConsumerWidget {
  const _HoverTime({required this.vidPr, required this.child});

  final VideoPlayerNotifierProvider vidPr;
  final Widget child;

  static const _label = 72.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = useState<double?>(null);
    final duration = ref.watch(vidPr.select((s) => s.duration));
    return LayoutBuilder(
      builder: (context, box) => MouseRegion(
        onHover: (event) => at.value = event.localPosition.dx,
        onExit: (_) => at.value = null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            if (at.value case final x? when duration > Duration.zero)
              Positioned(
                left: (x - _label / 2).clamp(0, box.maxWidth - _label),
                bottom: 20,
                width: _label,
                child: IgnorePointer(
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xE6000000),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          playerTime(
                            duration * (x / box.maxWidth).clamp(0.0, 1.0),
                          ),
                          style: context.theme.typography.body.xs.copyWith(
                            color: Colors.white,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
