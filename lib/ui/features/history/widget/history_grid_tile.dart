import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/history/widget/history_row.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/cover_island.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// Grid twin of [HistoryRow], built to answer "where was I" without words
/// that repeat on every tile: the island's glyph + number is the episode or
/// chapter, the bar is how far in. Tap resumes; long-press lists the rest.
class HistoryGridTile extends StatelessWidget {
  const HistoryGridTile({
    super.key,
    required this.item,
    required this.width,
    required this.onResume,
    required this.actions,
  });

  final History item;
  final double width;
  final VoidCallback onResume;
  final List<ContextMenuAction> Function() actions;

  static const _coverRatio = 1.5;
  static const _gap = 8.0;

  /// Cell height at [width]: cover, two title lines.
  static double extentFor(BuildContext context, double width) {
    final body = context.theme.typography.body;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle s) =>
        (scaler.scale(s.fontSize ?? 14) * (s.height ?? 1.5)).ceilToDouble();
    return width * _coverRatio + _gap + line(body.xs) * 2 + 4;
  }

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    final progress = historyProgress(item);
    final finished = isHistoryFinished(item);
    return ContextMenuRegion(
      label: item.title,
      // The title sits under the cover, which is what lifts.
      showLabel: true,
      actions: actions,
      builder: (context, open) => FTappable(
        onPress: onResume,
        onLongPress: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ContextMenuTarget(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                children: [
                  DownloadCover(
                    url: item.cover ?? '',
                    title: item.title,
                    width: width,
                    height: width * _coverRatio,
                  ),
                  // Same corner as Favorites' badge.
                  Positioned(
                    top: 6,
                    left: 6,
                    right: 6,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        // Spoken in full: the glyph and bar say nothing aloud.
                        label: [
                          historyEpisodeName(item),
                          ?historyProgressLabel(item),
                        ].join(', '),
                        excludeSemantics: true,
                        child: CoverIsland(
                          icon: finished
                              ? FLucideIcons.check
                              : extensionTypeIcon(item.extensionType),
                          label: historyEpisodeNumber(item),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                  if (progress > 0 && !finished)
                    Positioned(
                      left: 6,
                      right: 6,
                      bottom: 6,
                      child: FDeterminateProgress(
                        value: progress,
                        // Same hairline as the row.
                        style: const .delta(
                          constraints: BoxConstraints.tightFor(height: 3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: _gap),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: body.xs.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
