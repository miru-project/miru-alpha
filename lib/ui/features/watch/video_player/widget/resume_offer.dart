import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_hud.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/saved_place.dart';

/// "Resume 08:32": the video starts at the beginning, going back to the saved
/// place is the viewer's choice. Stands on its own for a while, then comes
/// and goes with the controls for the first minute.
class ResumeOffer extends HookConsumerWidget {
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

  static const stay = Duration(seconds: 10);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(epProvider);
    ref.watch(historyPageProvider.select((s) => s.history));
    final place = savedPlace(ref.read(epProvider.notifier).savedRow);
    final open = ref.watch(
      vidPr.select(
        (s) =>
            place != null &&
            s.duration > place &&
            s.position < kLookingIn &&
            s.position < place - const Duration(seconds: 5) &&
            s.playerError == null &&
            !s.locked &&
            !s.showSettings,
      ),
    );
    final controls = ref.watch(vidPr.select((s) => s.showControls));

    final fresh = useState(true);
    useEffect(() {
      if (!open) return null;
      final timer = Timer(stay, () => fresh.value = false);
      return timer.cancel;
    }, [open]);

    final shown = open && (fresh.value || controls);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: shown
          ? PlayerMetaChip(
              icon: compact ? null : FLucideIcons.history,
              label: 'watch.resume_from'.fill({'time': playerTime(place!)}),
              onPress: () => ref.read(vidPr.notifier).seek(place),
            )
          : const SizedBox.shrink(),
    );
  }
}
