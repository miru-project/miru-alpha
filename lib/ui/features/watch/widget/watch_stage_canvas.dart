import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/ui/core/widget/eq_bars.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/desktop_player_bars.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/mobile_landscape_controls.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_theme.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_canvas_frame.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_content_body.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';

/// [stage] in the phone's video box, upright or full screen, with a way back.
class WatchStageCanvas extends StatelessWidget {
  const WatchStageCanvas({
    super.key,
    required this.stage,
    required this.title,
    required this.episodeName,
    required this.onBack,
  });

  final WatchStage stage;

  /// Shown in landscape only: upright, the page below says it.
  final String title;
  final String episodeName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => PlayerTheme(
    child: Builder(
      builder: (context) => ColoredBox(
        color: context.theme.colors.background,
        child: LayoutBuilder(
          builder: (context, box) {
            // upright: the heading itself leads back
            if (box.maxHeight < 280) return stage.withBack(onBack);
            return Padding(
              padding: landscapeInsets(context),
              child: Stack(
                fit: .expand,
                children: [
                  Padding(
                    // clear of the header
                    padding: const EdgeInsets.only(top: 44),
                    child: stage,
                  ),
                  Align(
                    alignment: .topLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        spacing: 4,
                        children: [
                          PlayerCircleButton(
                            onPress: onBack,
                            semanticLabel: 'common.back'.i18n,
                            icon: const Icon(
                              FLucideIcons.chevronLeft,
                              size: 20,
                            ),
                          ),
                          Expanded(
                            child: LandscapeTitle(
                              title: title,
                              episodeName: episodeName,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// The phone's watch page before there is a player: the stage in the video's
/// place, the page's own content below it.
class WatchPendingPage extends ConsumerWidget {
  const WatchPendingPage({
    super.key,
    required this.param,
    required this.epProvider,
    required this.stage,
    required this.onBack,
    this.fullscreen = false,
    this.canvasKey,
  });

  final WatchParams param;
  final EpisodeNotifierProvider epProvider;
  final WatchStage stage;
  final VoidCallback onBack;

  /// The page is full screen; a tablet on its side else keeps the page.
  final bool fullscreen;
  final Key? canvasKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ep = ref.watch(epProvider);
    final urls = ep.epGroup[ep.selectedGroupIndex].urls;
    final failure = stage.failure;
    // the real constraints: a window's shape is its orientation
    return LayoutBuilder(
      builder: (context, box) {
        final canvas = WatchStageCanvas(
          key: canvasKey,
          stage: stage,
          title: param.name,
          episodeName: episodeLineAt(urls, ep.selectedEpisodeIndex),
          onBack: onBack,
        );
        final full =
            box.maxWidth > box.maxHeight &&
            (fullscreen || !DeviceUtil.isTwoPane(context));
        if (full) return canvas;
        return ColoredBox(
          color: context.theme.colors.background,
          child: WatchPageFrame(
            canvas: canvas,
            body: (part) => EqBarsPlayback(
              playing: false,
              child: WatchContentBody(
                part: part,
                param: param,
                epProvider: epProvider,
                activeStatus: failure == null ? null : EpisodeTileStatus.failed,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The desktop's: [stage] over the whole window, under the player's header.
class WatchStageWindow extends StatelessWidget {
  const WatchStageWindow({
    super.key,
    required this.stage,
    required this.epProvider,
    required this.onClose,
  });

  final Widget stage;
  final EpisodeNotifierProvider epProvider;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => PlayerTheme(
    touch: false,
    child: Builder(
      builder: (context) => ColoredBox(
        color: context.theme.colors.background,
        child: Stack(
          fit: .expand,
          children: [
            stage,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: DesktopPlayerHeader(
                epProvider: epProvider,
                onClose: onClose,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
