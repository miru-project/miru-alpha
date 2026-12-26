import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// "Resume 08:32": the video starts at the beginning, going to the saved
/// place is the viewer's choice, from before it or from past it. Comes and
/// goes with the controls; once taken it only returns before that place.
class ResumeOffer extends ConsumerWidget {
  const ResumeOffer({
    super.key,
    required this.vidPr,
    required this.epProvider,
    this.compact = false,
  });

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;

  /// Text alone, to stay clear of the play disc on the small picture.
  final bool compact;

  /// This close, a jump would change nothing.
  static const _near = Duration(seconds: 5);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(epProvider);
    ref.watch(historyPageProvider.select((s) => s.history));
    final episode = ref.read(epProvider.notifier);
    final place = episode.resumePlace;
    final shown = ref.watch(
      vidPr.select(
        (s) =>
            place != null &&
            s.showControls &&
            s.duration > place &&
            (s.position < place - _near ||
                (s.position > place + _near && !episode.resumed)) &&
            s.playerError == null &&
            !s.locked &&
            !s.showSettings,
      ),
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: shown
          ? PlayerMetaChip(
              icon: compact ? null : FLucideIcons.history,
              label: 'watch.resume_from'.fill({'time': playerTime(place!)}),
              onPress: () {
                episode.resumed = true;
                ref.read(vidPr.notifier).seek(place);
              },
            )
          : const SizedBox.shrink(),
    );
  }
}
