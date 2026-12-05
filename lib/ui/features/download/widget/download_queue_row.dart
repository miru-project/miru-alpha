import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// One queued batch inside the hub's Up Next list: drag handle for priority,
/// rank badge, the batch's identity and a remove action.
class DownloadQueueRow extends StatelessWidget {
  const DownloadQueueRow({
    super.key,
    required this.index,
    required this.batch,
    required this.onRemove,
    this.rank,
    this.preview = false,
  });

  /// 0-based position in the queue; the badge shows `#1` for the first row.
  final int index;

  /// Renders the row as a PREVIEW rather than as a queue entry.
  ///
  /// The hub's "Up Next" section is a READ-ONLY preview of the queue: the
  /// user is not reordering anything there, and the whole queue is one
  /// tap away. So the preview drops the drag handle — 36px of grip plus
  /// the rank badge plus the gap took 76px of the 330px row before the
  /// text started, which is why the subtitle truncated to "2 episo...".
  final bool preview;

  /// The row's 0-based position in the WHOLE queue, when the list is a
  /// filtered slice of it. The badge reads this instead of [index], so
  /// filtering by media type does not renumber the queue underneath the user.
  final int? rank;

  final DownloadQueueBatch batch;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // The drag handle is the QUEUE's control. The hub's preview
          // drops it, which gives the text 36px back.
          if (!preview)
            ReorderableDragStartListener(
              index: index,
              child: SizedBox(
                width: 36,
                height: 44,
                child: Center(
                  child: Icon(
                    FLucideIcons.gripVertical,
                    size: 16,
                    color: colors.mutedForeground,
                  ),
                ),
              ),
            ),
          // forui FIRST: the rank is a badge, so it is SmallBadge -- the app's
          // FBadge wrapper -- not a hand-rolled container. The SizedBox only
          // pins it to the design's square footprint (28 x 28).
          SquareBadge(label: '#${(rank ?? index) + 1}', size: 28),
          SizedBox(width: preview ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  batch.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.xs.copyWith(color: colors.foreground),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        // The mock's queue row reads "18 episodes · 6.4 GB ·
                        // 2 sources": the count in its own unit, the batch's
                        // size, then the source label.
                        //
                        // The size carries ITS OWN unit: a manga batch's
                        // total is a page count, so "240 B" would be wrong.
                        '${downloadUnitLabel(batch.category, batch.count)}'
                        ' · ${batch.sizeLabel.isEmpty ? formatBytes(batch.sizeBytes) : batch.sizeLabel}'
                        ' · ${batch.extLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.xs2.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // The STATE badge, before the format.
                    //
                    // This row is also the hub's "Up Next" preview, and
                    // there a paused batch and a queued batch looked
                    // identical — the user had to open the queue to learn
                    // that an item was not going to start on its own.
                    // The state is what the row is about, so it leads.
                    //
                    // The badge is FLEXIBLE: in a narrow row the state and
                    // the format badge together were wider than the space
                    // left for the text and the Row overflowed. The state
                    // badge keeps its place; the FORMAT badge is the one
                    // that gives ground, because the format is the less
                    // important of the two.
                    if (batch.issues > 0)
                      Flexible(
                        child: SmallBadge(
                          label: batch.issues == 1
                              ? 'download.batch_issues_one'.i18n
                              : 'download.batch_issues'.i18n.fill({
                                  'count': '${batch.issues}',
                                }),
                          dense: true,
                          labelColor: colors.error,
                        ),
                      )
                    else if (batch.paused)
                      Flexible(
                        child: SmallBadge(
                          label: 'download.batch_paused'.i18n,
                          dense: true,
                        ),
                      ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: SmallBadge(label: batch.formatLabel, dense: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // The remove button sits at the row's edge, so it keeps the 8px
          // gap from the text column rather than the 4px it used to.
          const SizedBox(width: 8),
          FButton.icon(
            variant: .ghost,
            size: .sm,
            style: kDownloadIconButtonStyle,
            onPress: onRemove,
            semanticsLabel: 'download.remove_from_queue'.i18n.fill({
              'title': batch.title,
            }),
            child: Icon(
              FLucideIcons.x,
              size: 16,
              color: colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}
