import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_landscape_controls.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_video_viewport.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The transient watch states' (loading / error) player chrome, built from
/// THE LOADED PLAYER'S atoms and geometry — the user directive: the watch
/// page is the product, so every transient state keeps tight to the normal
/// watch UI in portrait and landscape. Same scrim gradient, same top-bar
/// structure, same scrubber section, same chips and buttons; controls that
/// cannot work without a stream render dimmed and inert.

/// Shade behind the header and the dock, eased so no edge shows on a bright
/// picture; the middle stays clear. The bars take more of the short portrait
/// canvas.
class PlayerChromeScrim extends StatelessWidget {
  const PlayerChromeScrim({super.key, required this.landscape});

  final bool landscape;

  static const _top = [0xCC, 0xB3, 0x80, 0x40, 0x14, 0x00];
  static const _bottom = [0x00, 0x14, 0x40, 0x8C, 0xCC, 0xE0];

  @override
  Widget build(BuildContext context) {
    final (top, bottom) = landscape ? (.36, .48) : (.46, .54);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [
            for (var i = 0; i < 6; i++) top * i / 5,
            for (var i = 0; i < 6; i++) 1 - bottom + bottom * i / 5,
          ],
          colors: [
            for (final a in [..._top, ..._bottom]) Color.fromARGB(a, 0, 0, 0),
          ],
        ),
      ),
    );
  }
}

/// A dimmed, inert shell for a loaded-chrome control that cannot work
/// without a stream (cast, chips, fullscreen on the transient states).
class PlayerInertShell extends StatelessWidget {
  const PlayerInertShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AbsorbPointer(child: Opacity(opacity: 0.35, child: child)),
    );
  }
}

/// Portrait top row — the loaded chrome's exact structure (back · centered
/// "Now Playing"/title stack · cast), with the cast inert while no stream
/// plays. The transient states add no extra buttons: the loaded bar has
/// none to mirror.
class PlayerTopBarStandIn extends StatelessWidget {
  const PlayerTopBarStandIn({
    super.key,
    required this.title,
    required this.onBack,
  });

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(
        children: [
          PlayerCircleButton(
            onPress: onBack,
            semanticLabel: 'common.back'.i18n,
            icon: const Icon(FLucideIcons.chevronLeft, size: 20),
          ),
          const Expanded(child: PortraitTitle()),
          // The loaded row's trailing cluster 1:1: auto-rotation toggle
          // (resting = the off glyph) then cast — both inert while no
          // stream plays.
          PlayerInertShell(
            child: PlayerCircleButton(
              onPress: null,
              semanticLabel: '',
              icon: const Icon(FLucideIcons.smartphone, size: 20),
            ),
          ),
          PlayerInertShell(
            child: PlayerCircleButton(
              onPress: null,
              semanticLabel: '',
              icon: const Icon(FLucideIcons.cast, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

/// Portrait bottom bar — the loaded scrubber section's geometry 1:1
/// (16px touch box over the slim track, 1px gap, then the meta row with
/// the speed chip and the 28px fullscreen button), inert because no
/// stream exists yet.
class PlayerBottomBarStandIn extends StatelessWidget {
  const PlayerBottomBarStandIn({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 4),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: SizedBox(height: 24, child: Center(child: StandInTrack())),
          ),
          Row(
            children: [
              const PlayerTime('00:00 / --:--'),
              const Spacer(),
              PlayerInertShell(
                child: PlayerMetaChip(label: '1.0x', onPress: () {}),
              ),
              const PlayerInertShell(
                child: PlayerCircleButton(
                  onPress: null,
                  semanticLabel: '',
                  icon: Icon(FLucideIcons.maximize, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Landscape header — the loaded dock header's structure (back ·
/// left-anchored title block · cast), inert cast, no extra buttons.
class PlayerLandscapeHeaderStandIn extends StatelessWidget {
  const PlayerLandscapeHeaderStandIn({
    super.key,
    required this.title,
    required this.onBack,
    this.episodeName = '',
  });

  final String title;
  final String episodeName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        kLandscapeButtonEdge,
        8,
        kLandscapeButtonEdge,
        0,
      ),
      child: Row(
        children: [
          PlayerCircleButton(
            onPress: onBack,
            semanticLabel: 'common.back'.i18n,
            icon: const Icon(FLucideIcons.chevronLeft, size: 24),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: LandscapeTitle(title: title, episodeName: episodeName),
          ),
          // The loaded header's trailing cluster 1:1: auto-rotation (full
          // 44px rhythm in the dock header) then cast — both inert.
          PlayerInertShell(
            child: PlayerCircleButton(
              onPress: null,
              semanticLabel: '',
              icon: const Icon(FLucideIcons.smartphone, size: 22),
            ),
          ),
          PlayerInertShell(
            child: PlayerCircleButton(
              onPress: null,
              semanticLabel: '',
              icon: const Icon(FLucideIcons.cast, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

/// Landscape bottom dock — the loaded dock's transport rows with inert
/// controls: the flanking-timestamp scrubber row, then the play · spacer ·
/// chip · fullscreen cluster.
class PlayerLandscapeDockStandIn extends StatelessWidget {
  const PlayerLandscapeDockStandIn({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: kLandscapeEdge),
          child: Row(
            children: [
              PlayerTime('00:00'),
              SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: Center(child: StandInTrack()),
                ),
              ),
              SizedBox(width: 12),
              PlayerTime('--:--'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: kLandscapeEdge,
            right: kLandscapeButtonEdge,
            bottom: 4,
          ),
          child: Row(
            children: [
              const Spacer(),
              PlayerInertShell(
                child: PlayerMetaChip(label: '1.0x', onPress: () {}),
              ),
              const PlayerInertShell(
                child: PlayerCircleButton(
                  onPress: null,
                  semanticLabel: '',
                  icon: Icon(FLucideIcons.minimize, size: 22),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The slim seek line's stand-in — the SeekBar's resting geometry without
/// the widget (there is no player to bind).
class StandInTrack extends StatelessWidget {
  const StandInTrack({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(35),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
