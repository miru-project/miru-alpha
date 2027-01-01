import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/cast_sheet.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/external_player.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/seek_bar.dart';
import 'package:miru_alpha/ui/features/watch/widget/player_chrome_scrim.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Landscape (fullscreen) mobile controls: the portrait chrome, widened.
/// Same visual language as the portrait viewport — "Now Playing" header
/// stack, dark-glass play/pause disc, meta chips row — laid out for the
/// wide canvas: header · prev/next episode skip buttons around the disc ·
/// scrubber + meta chips · transport dock. Mounted by [WatchVideoViewport]
/// when the viewport is fullscreen on the mobile layout; the portrait
/// viewport keeps its stacked overlay. While locked the whole chrome
/// collapses to the unlock pill.
class MobileLandscapeControls extends ConsumerWidget {
  const MobileLandscapeControls({
    super.key,
    required this.vidPr,
    required this.epProvider,
    required this.title,
    required this.episodeName,
    required this.videoType,
    required this.onToggleFullscreen,
    required this.onClose,
    this.autoRotate,
    this.onToggleAutoRotate,
  });

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final String title;
  final String episodeName;
  final String videoType;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onClose;

  /// Auto-rotation state + toggle (default off) for the header — the same
  /// arming switch the portrait overlay carries.
  final bool? autoRotate;
  final VoidCallback? onToggleAutoRotate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locked = ref.watch(vidPr.select((s) => s.locked));
    if (locked) {
      return PlayerUnlockButton(
        onPress: () => ref.read(vidPr.notifier).setLocked(false),
      );
    }

    // Watched, not read: the dock must rebuild when the episode changes.
    final epState = ref.watch(epProvider);
    final group = epState.epGroup.elementAtOrNull(epState.selectedGroupIndex);
    final epLength = group?.urls.length ?? 0;
    final epIndex = epState.selectedEpisodeIndex;
    final epGroupIndex = epState.selectedGroupIndex;

    return Stack(
      fit: StackFit.expand,
      children: [
        // taps on the scrim belong to the gestures below
        const IgnorePointer(child: PlayerChromeScrim(landscape: true)),
        // on the picture's middle, whatever the header and dock measure
        Center(
          child: _TransportCluster(
            vidPr: vidPr,
            onPrev: epIndex > 0
                ? () => ref
                      .read(epProvider.notifier)
                      .selectEpisode(epGroupIndex, epIndex - 1)
                : null,
            onNext: epIndex < epLength - 1
                ? () => ref
                      .read(epProvider.notifier)
                      .selectEpisode(epGroupIndex, epIndex + 1)
                : null,
          ),
        ),
        Padding(
          padding: landscapeInsets(context),
          child: Column(
            children: [
              _HeaderRow(
                vidPr: vidPr,
                title: title,
                episodeName: episodeName,
                videoType: videoType,
                onClose: onClose,
                autoRotate: autoRotate,
                onToggleAutoRotate: onToggleAutoRotate,
              ),
              const Spacer(),
              _BottomDock(
                vidPr: vidPr,
                epCount: epLength,
                onToggleFullscreen: onToggleFullscreen,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The cutout's inset on both sides, so the chrome stays centred on the
/// picture; the gesture bar's below.
EdgeInsets landscapeInsets(BuildContext context) {
  final p = MediaQuery.paddingOf(context);
  final side = math.max(p.left, p.right);
  return EdgeInsets.fromLTRB(side, 0, side, p.bottom);
}

/// Page edge of the header and dock. Glyphs stand on it, so a 44 button
/// starts [kLandscapeButtonEdge] in.
const kLandscapeEdge = 16.0;
const kLandscapeButtonEdge = 4.0;

/// The dock's two rows: seek bar over the chips (44 and 4 below).
const kLandscapeSeekRow = 32.0;
const kLandscapeDockRow = 48.0;

/// Top row: back · left-anchored title block · auto-rotate · cast.
/// (The lock lives on the portrait overlay only; the Episodes pane entry
/// moved down into the transport dock.)
class _HeaderRow extends ConsumerWidget {
  const _HeaderRow({
    required this.vidPr,
    required this.title,
    required this.episodeName,
    required this.videoType,
    required this.onClose,
    this.autoRotate,
    this.onToggleAutoRotate,
  });

  final VideoPlayerNotifierProvider vidPr;
  final String title;
  final String episodeName;
  final String videoType;
  final VoidCallback onClose;

  /// Auto-rotation state + toggle (default off): the same arming switch the
  /// portrait overlay carries.
  final bool? autoRotate;
  final VoidCallback? onToggleAutoRotate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            onPress: onClose,
            semanticLabel: 'common.back'.i18n,
            icon: const Icon(FLucideIcons.chevronLeft, size: 24),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: LandscapeTitle(
              title: title,
              episodeName: episodeName,
              videoType: videoType,
            ),
          ),
          // Auto-rotation toggle (default off): arms/disarms the sensor-driven
          // fullscreen switch — the lock button retired from this header. The
          // full 44px circle (not the portrait cluster's small variant) keeps
          // this header's touch-target rhythm.
          if (onToggleAutoRotate != null)
            PlayerAutoRotateButton(
              enabled: autoRotate ?? false,
              onPress: onToggleAutoRotate!,
            ),
          ExternalPlayerButton(
            vidPr: vidPr,
            title: title,
            episodeName: episodeName,
          ),
          PlayerCircleButton(
            onPress: () =>
                showDlnaCastSheet(context, vidPr: vidPr, title: title),
            semanticLabel: 'watch.cast'.i18n,
            icon: const Icon(FLucideIcons.cast, size: 22),
          ),
        ],
      ),
    );
  }
}

/// What plays: the show, the episode under it.
class LandscapeTitle extends StatelessWidget {
  const LandscapeTitle({
    super.key,
    required this.title,
    this.episodeName = '',
    this.videoType = '',
  });

  final String title;
  final String episodeName;
  final String videoType;

  @override
  Widget build(BuildContext context) {
    final type = context.theme.typography.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: type.md.copyWith(
            color: context.theme.colors.foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (episodeName.isNotEmpty || videoType.isNotEmpty)
          Row(
            children: [
              Flexible(
                child: Text(
                  episodeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.xs.copyWith(
                    color: context.theme.colors.foreground.withAlpha(217),
                  ),
                ),
              ),
              if (videoType.isNotEmpty) ...[
                const SizedBox(width: 8),
                PlayerTypeBadge(videoType: videoType),
              ],
            ],
          ),
      ],
    );
  }
}

/// Center: previous episode · dark-glass play/pause disc · next episode.
/// The ±10 seek buttons retired — double-tap gestures own seeking — and
/// episode nav moved here with the animate-ui skip jog (the skip buttons'
/// triangle x-jogs on press). The portrait disc (MorphIcon morph, hairline
/// border), sized fullscreen. A null callback disables the side (muted, no
/// jog) at the episode list's ends.
class _TransportCluster extends StatelessWidget {
  const _TransportCluster({
    required this.vidPr,
    required this.onPrev,
    required this.onNext,
  });

  final VideoPlayerNotifierProvider vidPr;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final isPlaying = ref.watch(vidPr.select((s) => s.isPlaying));
        final notifier = ref.read(vidPr.notifier);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlayerSkipButton(
              key: const ValueKey('skip-prev'),
              onPress: onPrev,
              forward: false,
              semanticLabel: 'watch.prev_episode'.i18n,
              size: 24,
            ),
            const SizedBox(width: 32),
            PlayerPlayPauseDisc(
              isPlaying: isPlaying,
              onPress: notifier.playOrPause,
              box: 64,
              iconSize: 30,
            ),
            const SizedBox(width: 32),
            PlayerSkipButton(
              key: const ValueKey('skip-next'),
              onPress: onNext,
              forward: true,
              semanticLabel: 'watch.next_episode'.i18n,
              size: 24,
            ),
          ],
        );
      },
    );
  }
}

/// Bottom: scrubber between its times, then Episodes, the settings chips and
/// exit fullscreen. No play button: the centre disc is the one.
class _BottomDock extends ConsumerWidget {
  const _BottomDock({
    required this.vidPr,
    required this.epCount,
    required this.onToggleFullscreen,
  });

  final VideoPlayerNotifierProvider vidPr;
  final int epCount;
  final VoidCallback onToggleFullscreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(vidPr.select((s) => s.position));
    final duration = ref.watch(vidPr.select((s) => s.duration));
    final notifier = ref.read(vidPr.notifier);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kLandscapeEdge),
          child: Row(
            children: [
              PlayerTime(playerTime(position)),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: kLandscapeSeekRow,
                  child: SeekBar(vidPr: vidPr),
                ),
              ),
              const SizedBox(width: 12),
              PlayerTime(playerTime(duration)),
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
              // every option of the row is a chip; each opens its own pane
              PlayerMetaChip(
                icon: FLucideIcons.listVideo,
                label: 'media.episodes'.i18n,
                count: epCount,
                onPress: () => notifier.openSettings(0),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PlayerSettingsChips(
                    vidPr: vidPr,
                    baseTab: 1,
                    onOpenTab: notifier.openSettings,
                  ),
                ),
              ),
              PlayerCircleButton(
                onPress: onToggleFullscreen,
                semanticLabel: 'watch.exit_fullscreen'.i18n,
                icon: const Icon(FLucideIcons.minimize, size: 22),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
