import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_landscape_controls.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/watch/external_player.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';

String externalPlayerLabel(ExternalPlayer player) => player == .other
    ? 'watch.open_external_other'.i18n
    : 'watch.open_external'.fill({'name': player.title});

Future<void> openExternalPlayer(
  VideoPlayerNotifier video,
  ExternalPlayer player,
  String title,
  String episodeName, {
  Duration? from,
}) async {
  try {
    await video.openExternal(
      player,
      [title, episodeName].where((it) => it.isNotEmpty).join(' · '),
      from: from,
    );
  } on ExternalPlayerMissing {
    showSimpleToast(
      player == .other
          ? 'watch.external_none'.i18n
          : 'watch.external_missing'.fill({'name': player.title}),
      2,
    );
  } catch (e) {
    logger.warning('external player ${player.id} failed: $e');
    showSimpleToast('watch.external_failed'.fill({'name': player.title}), 2);
  }
}

/// Each stream goes to the chosen player as soon as its address is known, at
/// the saved place.
void useExternalPlayer(
  WidgetRef ref, {
  required VideoPlayerNotifierProvider vidPr,
  required EpisodeNotifierProvider epProvider,
  required String title,
  required String episodeName,
}) {
  final external = ref.watch(vidPr.select((s) => s.external));
  useEffect(() {
    if (!external) return null;
    // after the page gave the subtitles
    Future.microtask(() {
      if (!ref.context.mounted) return;
      final video = ref.read(vidPr.notifier);
      if (!video.takeExternal()) return;
      // left meanwhile: Android opens nothing from the background
      if (Platform.isAndroid &&
          WidgetsBinding.instance.lifecycleState != .resumed) {
        return;
      }
      openExternalPlayer(
        video,
        ExternalPlayer.current(),
        title,
        episodeName,
        from: ref.read(epProvider.notifier).resumePlace,
      );
    });
    return null;
  }, [vidPr, external]);
}

/// In place of the picture while another player has it, laid out as the
/// player's own controls.
class ExternalCanvas extends ConsumerWidget {
  const ExternalCanvas({
    super.key,
    required this.vidPr,
    required this.epProvider,
    required this.title,
    required this.episodeName,
    this.onMirror,
    this.onBack,
  });

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final String title;
  final String episodeName;
  final ValueChanged<String>? onMirror;

  /// Null where a header has the way back.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = ref.read(vidPr.notifier);
    final player = ExternalPlayer.current();
    final (position, duration) = ref.watch(
      vidPr.select((s) => (s.position, s.duration)),
    );
    final mirrors = otherMirrors(
      ref.watch(vidPr.select((s) => s.v2watch)),
      video.mirrorUrl,
    );
    final label = player == .other
        ? 'watch.continue_external_other'.i18n
        : 'watch.continue_external'.fill({'name': player.title});
    void open() => openExternalPlayer(video, player, title, episodeName);
    final pick = onMirror;
    final chips = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (pick != null && mirrors.isNotEmpty)
          WatchMirrorButton(
            mirrors: mirrors,
            onPick: pick,
            builder: (toggle) => PlayerMetaChip(
              icon: FLucideIcons.layers,
              label: 'watch.tab_mirror'.i18n,
              onPress: toggle,
            ),
          ),
        PlayerMetaChip(
          icon: FLucideIcons.play,
          label: 'watch.play_here'.i18n,
          onPress: video.playHere,
        ),
      ],
    );
    final time = position > Duration.zero
        ? PlayerTime('${playerTime(position)} / ${playerTime(duration)}')
        : null;
    final cover = ref.read(epProvider.notifier).imageUrl;
    return LayoutBuilder(
      builder: (context, box) {
        // the phone's upright box: the bottom row is where the player has it
        final compact = box.maxHeight < 280;
        return ColoredBox(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cover.isNotEmpty)
                ExcludeSemantics(
                  child: ClipRect(
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: 24,
                        sigmaY: 24,
                        tileMode: TileMode.clamp,
                      ),
                      child: ImageWidget(
                        imageUrl: cover,
                        fit: BoxFit.cover,
                        borderRadius: 0,
                        errChild: const SizedBox(),
                        loadingChild: const SizedBox(),
                      ),
                    ),
                  ),
                ),
              // white text reads on any cover
              const ColoredBox(color: Color(0xA6000000)),
              Padding(
                padding: landscapeInsets(context),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Miru's own chosen meanwhile: only playing here
                          if (player != .off)
                            _OpenButton(label: label, onPress: open),
                          if (!compact) ...[
                            if (time != null) ...[
                              const SizedBox(height: 4),
                              time,
                            ],
                            const SizedBox(height: 12),
                            chips,
                          ],
                        ],
                      ),
                    ),
                    if (onBack case final back?)
                      Positioned(
                        left: 4,
                        top: 4,
                        child: PlayerCircleButton(
                          onPress: back,
                          semanticLabel: 'common.back'.i18n,
                          icon: const Icon(FLucideIcons.chevronLeft, size: 20),
                        ),
                      ),
                    if (compact)
                      Positioned(
                        left: kLandscapeEdge,
                        right: kLandscapeEdge,
                        bottom: 4,
                        child: Row(
                          spacing: 12,
                          children: [
                            ?time,
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: chips,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The disc and its name, one target.
class _OpenButton extends StatelessWidget {
  const _OpenButton({required this.label, required this.onPress});

  final String label;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: onPress,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        PlayerDisc(
          label: label,
          onPress: onPress,
          box: 56,
          // light: there may be no picture behind it
          color: const Color(0x33FFFFFF),
          pressedColor: const Color(0x4DFFFFFF),
          child: const Icon(
            FLucideIcons.squareArrowOutUpRight,
            size: 24,
            color: Colors.white,
          ),
        ),
        ExcludeSemantics(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.theme.typography.body.sm.copyWith(
              color: context.theme.colors.foreground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

/// On the phone's player; nothing while the setting is off.
class ExternalPlayerButton extends ConsumerWidget {
  const ExternalPlayerButton({
    super.key,
    required this.vidPr,
    required this.title,
    required this.episodeName,
    this.size = 22,
  });

  final VideoPlayerNotifierProvider vidPr;
  final String title;
  final String episodeName;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ExternalPlayer.current();
    if (player == .off) return const SizedBox.shrink();
    return PlayerCircleButton(
      onPress: () => openExternalPlayer(
        ref.read(vidPr.notifier),
        player,
        title,
        episodeName,
      ),
      semanticLabel: externalPlayerLabel(player),
      icon: Icon(FLucideIcons.squareArrowOutUpRight, size: size),
    );
  }
}
