import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_actions.dart';

/// "3 days ago · 13m left": one line, so every row is as tall. Progress stands
/// out from the rest.
class EpisodeMetaLine extends StatelessWidget {
  const EpisodeMetaLine({
    super.key,
    required this.date,
    required this.history,
    required this.dl,
    required this.selected,
    required this.video,
    this.current = false,
  });

  final String date;
  final History? history;
  final EpisodeDownload dl;
  final bool selected;

  /// Watched, else read.
  final bool video;

  /// The episode Play continues with; the one that gets the accent.
  final bool current;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final h = history;
    final finished = h != null && isHistoryFinished(h);
    final inProgress = h != null && !finished && historyProgress(h) > 0;
    final download = episodeDownloadLabel(dl);
    final parts = [
      if (date.isNotEmpty) TextSpan(text: date),
      if (finished)
        TextSpan(text: video ? 'detail.watched'.i18n : 'detail.read_done'.i18n),
      if (inProgress)
        TextSpan(
          text: historyProgressLabel(h),
          style: TextStyle(
            color: current ? colors.primaryInk : colors.foreground,
          ),
        ),
      if (download != null)
        TextSpan(
          text: download,
          style: TextStyle(
            color: dl.phase == EpisodeDownloadPhase.failed
                ? colors.destructive
                : null,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0) const TextSpan(text: ' · '),
            part,
          ],
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.theme.typography.body.xs.copyWith(
        color: selected ? colors.foreground : colors.mutedForeground,
      ),
    );
  }
}
