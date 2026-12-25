import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/animted_icon/morph/morph.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';

/// Shared atoms for the player control overlays (portrait viewport, landscape
/// mobile viewport, fullscreen desktop chrome). One definition per control so
/// the two mobile overlays can never drift apart.

/// Glass of the transport discs, dark enough for white on a bright picture.
const kPlayerDisc = Color(0xB3000000);
const kPlayerDiscPressed = Color(0xE6000000);

/// Icon button on the canvas: forui's ghost, 44. The scrims behind the header
/// and dock carry the contrast, so it needs no disc.
class PlayerCircleButton extends StatelessWidget {
  const PlayerCircleButton({
    super.key,
    required this.onPress,
    required this.semanticLabel,
    required this.icon,
  });

  final VoidCallback? onPress;
  final String semanticLabel;
  final Widget icon;

  @override
  Widget build(BuildContext context) => FButton.icon(
    variant: .ghost,
    onPress: onPress,
    semanticsLabel: semanticLabel,
    child: icon,
  );
}

/// "03:21" on the canvas; digits keep their width.
class PlayerTime extends StatelessWidget {
  const PlayerTime(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    style: context.theme.typography.body.xs.copyWith(
      color: context.theme.colors.foreground,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

/// The way out of the locked canvas, the only control on it.
class PlayerUnlockButton extends StatelessWidget {
  const PlayerUnlockButton({super.key, required this.onPress});

  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => Center(
    child: FButton(
      variant: .secondary,
      mainAxisSize: .min,
      onPress: onPress,
      prefix: const Icon(FLucideIcons.lockOpen),
      child: Text('watch.unlock_screen'.i18n),
    ),
  );
}

/// Seek ±10s button (icon with the "10" counter under it).
class PlayerSeekButton extends StatefulWidget {
  const PlayerSeekButton({
    super.key,
    required this.onPress,
    required this.forward,
    this.small = false,
  });

  final VoidCallback onPress;
  final bool forward;
  final bool small;

  @override
  State<PlayerSeekButton> createState() => _PlayerSeekButtonState();
}

/// The ±10s seek control: the mock's two-triangle fast-forward/rewind glyph
/// with the skip amount under it. On press the glyph does a small bounce in
/// the seek direction (the animate-ui FastForward x-oscillation) while the
/// "+10s" time pops above the button and fades — the user asked for the
/// animated icon ALONG WITH the skipped time, so both play per tap.
class _PlayerSeekButtonState extends State<PlayerSeekButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  void _handlePress() {
    widget.onPress();
    _burst.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final forward = widget.forward;
    return Semantics(
      label: forward ? 'watch.seek_forward'.i18n : 'watch.seek_back'.i18n,
      button: true,
      child: Stack(
        // The "+10s" burst floats ABOVE the button, outside its bounds —
        // the default hard clip would shear it.
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // The skipped-time feedback: plain fade-in / fade-out (user
          // directive — no bounce, no rise).
          Positioned(
            top: -26,
            child: AnimatedBuilder(
              animation: _burst,
              builder: (context, _) {
                if (_burst.isCompleted) return const SizedBox.shrink();
                final t = _burst.value;
                final opacity = (t < 0.3 ? t / 0.3 : (1 - t) / 0.7).clamp(
                  0.0,
                  1.0,
                );
                return Opacity(
                  opacity: opacity,
                  child: Text(
                    forward ? '+10s' : '-10s',
                    style: TextStyle(
                      color: Colors.white.withAlpha(235),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                );
              },
            ),
          ),
          FButton.icon(
            variant: .ghost,
            onPress: _handlePress,
            style: .delta(
              decoration: .delta([
                .base(
                  .boxDelta(
                    color: Colors.black.withAlpha(90),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                .match(
                  {.hovered, .pressed},
                  .boxDelta(
                    color: Colors.white.withAlpha(35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ]),
              // icon + "10" stack must fit the 44px circle: shrink the ghost
              // padding, or the box grows to 44x56 and the pill goes oval.
              iconContentStyle: .delta(
                constraints: BoxConstraints(
                  minWidth: widget.small ? 36 : 44,
                  minHeight: widget.small ? 36 : 44,
                ),
                padding: EdgeInsetsGeometryDelta.value(
                  EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                ),
              ),
            ),
            child: IconTheme.merge(
              data: const IconThemeData(color: Colors.white),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    forward ? FLucideIcons.fastForward : FLucideIcons.rewind,
                    size: widget.small ? 14 : 16,
                  ),
                  Text(
                    '10',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: widget.small ? 6 : 7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The skip prev/next control (lucide skip-back/forward): on press the icon
/// x-jogs 2 grid-px toward the skip direction and settles — the animate-ui
/// SkipForward/SkipBack choreography (`x: [0,±2,0]`, 500ms easeInOut),
/// rendered as a font-[Icon] translate so the glyph stays as crisp as the
/// rest of the chrome icons. A null [onPress] leaves its place empty.
class PlayerSkipButton extends HookWidget {
  const PlayerSkipButton({
    super.key,
    required this.onPress,
    required this.forward,
    required this.semanticLabel,
    this.small = false,
    this.size = 14,
  });

  final VoidCallback? onPress;
  final bool forward;
  final String semanticLabel;
  final bool small;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = forward ? FLucideIcons.skipForward : FLucideIcons.skipBack;
    final jog = useAnimationController(
      duration: const Duration(milliseconds: 500),
    );
    final enabled = onPress != null;
    final box = small ? 36.0 : 48.0;

    // the list's end: keep the place, show nothing
    if (!enabled) return SizedBox.square(dimension: box);

    return Semantics(
      label: semanticLabel,
      button: true,
      child: FButton.icon(
        variant: .ghost,
        onPress: () {
          onPress!();
          jog.forward(from: 0);
        },
        // The circle-button deltas verbatim (hover/press faint-white veil,
        // never the forui ghost's grey slab).
        style: .delta(
          decoration: .delta([
            .base(
              .boxDelta(
                color: kPlayerDisc,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            .match(
              {.hovered, .pressed},
              .boxDelta(
                color: kPlayerDiscPressed,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ]),
          iconContentStyle: .delta(
            // the box alone sizes it
            padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
            constraints: BoxConstraints(minWidth: box, minHeight: box),
          ),
        ),
        child: AnimatedBuilder(
          animation: jog,
          builder: (context, _) {
            // 2 of the 24-grid units, scaled to the rendered icon.
            final dx =
                _pulse(jog.value, 2.0) / 24 * size * (forward ? 1.0 : -1.0);
            return IconTheme.merge(
              data: IconThemeData(color: Colors.white),
              child: Transform.translate(
                offset: Offset(dx, 0),
                child: Icon(icon, size: size),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// animate-ui keyframe ping `[0, amp, 0]` under easeInOut; 0 outside (0,1).
double _pulse(double phase, double amp) {
  final t = phase.clamp(0.0, 1.0);
  if (t <= 0.0 || t >= 1.0) return 0.0;
  final e = Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);
  return amp * e;
}

/// The primary play/pause anchor on the video — the mock's dark glass
/// disc: near-black fill, white glyph, hairline white border that
/// brightens on hover/press. Sized per surface — 64px in fullscreen,
/// 48px in the compact portrait viewport. The glyph is the lucide font's
/// own svg geometry (runtime-extracted from the packed forui_lucide font,
/// see MorphGlyphs) morphing play<->pause on a snappy spring; while the
/// extraction is in flight the plain icon renders (same look, cached
/// after the first resolve).
class PlayerPlayPauseDisc extends HookWidget {
  const PlayerPlayPauseDisc({
    super.key,
    required this.isPlaying,
    required this.onPress,
    this.box = 64,
    this.iconSize = 30,
  });

  final bool isPlaying;
  final VoidCallback onPress;
  final double box;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final glyphs = useFuture(
      useMemoized(
        () => Future.wait([
          MorphGlyphs.icon(FLucideIcons.play),
          MorphGlyphs.icon(FLucideIcons.pause),
        ]),
      ),
    );
    final extracted = glyphs.data;
    final glyph = extracted == null
        ? null
        : isPlaying
        ? extracted[1]
        : extracted[0];
    return Semantics(
      label: 'media.video_player.play'.i18n,
      button: true,
      child: FButton.icon(
        variant: .ghost,
        onPress: onPress,
        style: .delta(
          decoration: .delta([
            .base(
              .boxDelta(
                color: kPlayerDisc,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            .match(
              {.hovered, .pressed},
              .boxDelta(
                color: kPlayerDiscPressed,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ]),
          iconContentStyle: .delta(
            constraints: BoxConstraints(minWidth: box, minHeight: box),
          ),
        ),
        child: glyph == null
            ? Icon(
                isPlaying ? FLucideIcons.pause : FLucideIcons.play,
                size: iconSize,
                color: Colors.white,
              )
            : MorphIcon(
                icon: glyph,
                size: iconSize,
                color: Colors.white,
                spring: SpringPreset.snappy,
              ),
      ),
    );
  }
}

/// Auto-rotation toggle for the player chrome: lucide's phone (off) morphs
/// into the turning screen (on) through [MorphIcon] — the same
/// runtime-extracted font geometry + snappy spring as the play/pause disc.
/// Not refresh-cw: over a video that reads as "reload".
/// While the glyph extraction is in flight the plain off icon renders
/// (the default state).
class PlayerAutoRotateButton extends HookWidget {
  const PlayerAutoRotateButton({
    super.key,
    required this.enabled,
    required this.onPress,
  });

  final bool enabled;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final glyphs = useFuture(
      useMemoized(
        () => Future.wait([
          MorphGlyphs.icon(FLucideIcons.smartphone),
          MorphGlyphs.icon(FLucideIcons.rotateCwSquare),
        ]),
      ),
    );
    final extracted = glyphs.data;
    final glyph = extracted == null
        ? null
        : enabled
        ? extracted[1]
        : extracted[0];
    final color = enabled ? context.theme.colors.primaryInk : Colors.white;
    return PlayerCircleButton(
      onPress: onPress,
      semanticLabel:
          (enabled ? 'watch.auto_rotation_on' : 'watch.auto_rotation_off').i18n,
      icon: glyph == null
          ? Icon(
              enabled ? FLucideIcons.rotateCwSquare : FLucideIcons.smartphone,
              size: 22,
              color: color,
            )
          : MorphIcon(
              icon: glyph,
              size: 22,
              color: color,
              spring: SpringPreset.snappy,
            ),
    );
  }
}

/// Tiny stream-type badge ("HLS" / "MP4") beside the episode label — an
/// [FBadge] with an emerald overlay delta.
class PlayerTypeBadge extends StatelessWidget {
  const PlayerTypeBadge({super.key, required this.videoType});

  final String videoType;

  @override
  Widget build(BuildContext context) {
    return FBadge(
      variant: .secondary,
      style: .delta(
        decoration: .boxDelta(
          color: const Color(0x1400FF88),
          border: Border.all(color: const Color(0x5310B981)),
          borderRadius: BorderRadius.circular(4),
        ),
        labelTextStyle: TextStyleDelta.delta(
          color: const Color(0xFF6EE7B7),
          fontSize: 9,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        padding: EdgeInsetsGeometryDelta.value(
          const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        ),
      ),
      child: Text(videoType),
    );
  }
}

/// One option of the control row ("1080p", "EN", "Episodes 12"): forui's xs
/// secondary button inside a 44 target.
class PlayerMetaChip extends StatelessWidget {
  const PlayerMetaChip({
    super.key,
    required this.label,
    required this.onPress,
    this.icon,
    this.count,
  });

  final String label;
  final VoidCallback onPress;
  final IconData? icon;
  final int? count;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: onPress,
    child: SizedBox(
      height: 44,
      child: Center(
        widthFactor: 1,
        child: FButton(
          variant: .secondary,
          size: .sm,
          mainAxisSize: .min,
          onPress: onPress,
          prefix: icon == null ? null : Icon(icon),
          suffix: count == null
              ? null
              : Text(
                  '$count',
                  style: context.theme.typography.body.xs.copyWith(
                    color: context.theme.colors.mutedForeground,
                  ),
                ),
          child: Text(label),
        ),
      ),
    ),
  );
}

/// The meta row's settings chips — mirror · quality · subtitle · speed —
/// rendered by BOTH mobile overlays through this one atom. Each chip hides
/// when the stream carries no such data, and every chip deep-links into the
/// settings surface on its own pane (the portrait bottom sheet, the
/// landscape docked panel).
class PlayerSettingsChips extends ConsumerWidget {
  const PlayerSettingsChips({
    super.key,
    required this.vidPr,
    required this.baseTab,
    required this.onOpenTab,
  });

  final VideoPlayerNotifierProvider vidPr;

  /// Tab index of the first non-Episodes pane: 0 on the portrait sheet
  /// (Episodes dropped), 1 on the docked fullscreen panel (Episodes first).
  final int baseTab;

  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qualityMap = ref.watch(vidPr.select((s) => s.qualityMap));
    final subtitles = ref.watch(vidPr.select((s) => s.subtitlesRaw));
    final subIndex = ref.watch(vidPr.select((s) => s.selectedSubtitleIndex));
    final v2watch = ref.watch(vidPr.select((s) => s.v2watch));
    final speed = ref.watch(vidPr.select((s) => s.speed));
    final playingUrl = ref.read(vidPr.notifier).vidController.dataSource;

    final hasMirrors = v2watch != null && v2watch.groups.isNotEmpty;
    final mirrorTab = hasMirrors ? baseTab : null;
    final resolutionTab = hasMirrors ? baseTab + 1 : baseTab;
    final subtitleTab = resolutionTab + 1;
    final speedTab = subtitleTab + 1;

    // The active stream's labels, matched the same way the settings panes
    // mark their selected tiles (by controller URL).
    String? qualityLabel;
    for (final entry in qualityMap.entries) {
      if (entry.value == playingUrl) qualityLabel = entry.key;
    }
    // always there: timing and look can be set before a track exists
    var subtitleLabel = 'CC';
    if (subtitles.isNotEmpty) {
      final lang = subtitles[subIndex.clamp(0, subtitles.length - 1)].language
          .trim();
      // some sources name no language
      if (lang.isNotEmpty) {
        subtitleLabel = (lang.length > 2 ? lang.substring(0, 2) : lang)
            .toUpperCase();
      }
    }
    String? mirrorLabel;
    if (hasMirrors) {
      for (final group in v2watch.groups) {
        for (final mirror in group.mirrors) {
          if (mirror.url == playingUrl) mirrorLabel = mirror.name;
        }
      }
      // v2 sources always surface a mirror chip — the playing group's title.
      mirrorLabel ??= v2watch.groups.first.title;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // portrait has no room for it; the sheet's first tab is the mirrors
          if (mirrorLabel != null && baseTab > 0) ...[
            PlayerMetaChip(
              label: mirrorLabel,
              onPress: () => onOpenTab(mirrorTab!),
            ),
            const SizedBox(width: 6),
          ],
          if (qualityLabel != null) ...[
            PlayerMetaChip(
              label: qualityLabel,
              onPress: () => onOpenTab(resolutionTab),
            ),
            const SizedBox(width: 6),
          ],
          PlayerMetaChip(
            label: subtitleLabel,
            onPress: () => onOpenTab(subtitleTab),
          ),
          const SizedBox(width: 6),
          PlayerMetaChip(
            label: _speedLabel(speed),
            onPress: () => onOpenTab(speedTab),
          ),
        ],
      ),
    );
  }

  static String _speedLabel(double speed) =>
      '${speed % 1 == 0 ? speed.toStringAsFixed(1) : speed}x';
}
