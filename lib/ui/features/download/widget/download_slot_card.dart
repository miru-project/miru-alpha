import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// One download occupying a concurrency slot: cover, unit, live progress and
/// the pause/cancel pair.
class DownloadSlotCard extends StatelessWidget {
  const DownloadSlotCard({
    super.key,
    required this.item,
    required this.onPause,
    required this.onCancel,
  });

  final DownloadSlotItem item;
  final VoidCallback onPause;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.coverUrl.isEmpty)
              DownloadCoverPlaceholder(width: 44, height: 64, title: item.title)
            else
              ImageWidget(
                imageUrl: item.coverUrl,
                width: 44,
                height: 64,
                borderRadius: 4,
                errChild: DownloadCoverPlaceholder(
                  width: 44,
                  height: 64,
                  title: item.title,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The title owns its row: the percent used to share it,
                  // which truncated long series titles to a dozen characters.
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.xs,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.unitLabel} · ${item.extLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SmallBadge(label: item.formatLabel, dense: true),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FDeterminateProgress(value: item.progress),
                  // The track and the meta line read as one block at 4px:
                  // the percentage sat on the bar's own baseline. 8px gives
                  // the track its own band and lets the numbers below be
                  // scanned without mistaking them for bar labels.
                  const SizedBox(height: 8),
                  // Paused keeps the muted meta colour: the play glyph is the
                  // state signifier, and the theme has no amber ramp whose text
                  // clears contrast on the light theme.
                  Row(
                    children: [
                      // The progress pair and the percent together: the
                      // percent IS part of the progress reading, and the
                      // old three-column row squeezed the pair into an
                      // ellipsis ("248 / 384 segm...") at 330px to make
                      // room for a separate percent column.
                      Expanded(
                        child: Text(
                          item.paused
                              ? 'download.paused_slot_held'.i18n
                              : '${item.metaText} '
                                    '${(item.progress * 100).round()}%',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ),
                      // The transfer rate and the ETA, when they are known.
                      // The backend's progress row carries neither, so the
                      // app measures them from the stream ticks. They answer
                      // the question a downloader actually asks — "is this
                      // moving, and how long do I wait?" — which a bare
                      // progress bar does not.
                      if (!item.paused && item.rateText.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        Text(
                          item.etaText.isEmpty
                              ? item.rateText
                              : '${item.rateText} · ${item.etaText}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Column(
              children: [
                FButton.icon(
                  variant: .outline,
                  size: .sm,
                  style: kDownloadIconButtonStyle,
                  onPress: onPause,
                  // The glyph alone says nothing to a screen reader, and an
                  // unlabeled icon button is a mis-tap hazard: the two
                  // buttons in this column sit within thumb reach of each
                  // other, one of them destructive.
                  semanticsLabel:
                      (item.paused
                              ? 'download.resume_slot'.i18n
                              : 'download.pause_slot'.i18n)
                          .fill({'title': item.title}),
                  child: Icon(
                    item.paused ? FLucideIcons.play : FLucideIcons.pause,
                    size: 16,
                  ),
                ),
                // The gap is BETWEEN THE TAP BOXES. The two buttons are
                // stacked, and at 12px their boxes still touched (the live
                // dump showed the pause box ending at y=349 and the cancel
                // box starting at y=350 — the forui icon button's box is
                // the full 44px plus a 1px border). So a thumb reaching
                // for "cancel" could land on "pause" or the reverse.
                //
                // Cancel throws away the bytes already fetched, so it gets
                // its own space: 16px clears the boxes themselves.
                const SizedBox(height: 16),
                FButton.icon(
                  variant: .ghost,
                  size: .sm,
                  style: kDownloadIconButtonStyle,
                  onPress: onCancel,
                  semanticsLabel: 'download.cancel_slot'.i18n.fill({
                    'title': item.title,
                  }),
                  child: const Icon(FLucideIcons.x, size: 16),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
