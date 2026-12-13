import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// One episode of an offline series, in whichever state it is: saved on disk,
/// mid-download, waiting in the queue, or a link that expired and needs a
/// source switch.
///
/// The ROW is the tap target (the same convention as the mobile episode list's
/// [MobileDetailTile]): tapping opens/plays the episode. The only trailing
/// control is the destructive trash — a play button beside it was a second
/// 44px target one mis-tap away from a delete.
class OfflineEpisodeRow extends StatelessWidget {
  const OfflineEpisodeRow({
    super.key,
    required this.index,
    required this.episode,
    required this.selectMode,
    required this.selected,
    required this.onSelect,
    required this.onPlay,
    required this.onPause,
    required this.onSwitchSource,
    required this.onDelete,
  });

  /// Position inside the reorderable list; the drag handle binds to it.
  final int index;
  final OfflineEpisodeItem episode;
  final bool selectMode;
  final bool selected;
  final VoidCallback onSelect;

  /// The row's tap action: open/play for a downloaded episode, switch source
  /// for an expired one. A queued/downloading episode's tap is a no-op (its
  /// state is managed from the queue controls, not from the row).
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onSwitchSource;
  final VoidCallback onDelete;

  /// The action a row tap performs, or null when the row has none.
  ///
  /// SELECT MODE OVERRIDES THE STATE ACTION: a tap must toggle the row's
  /// selection, never play it — the checkbox is only 44px, and a tap on the
  /// title playing the episode while the reader is in "delete several"
  /// mode is exactly the mis-tap this mode exists to prevent.
  VoidCallback? get _tapAction {
    if (selectMode) return onSelect;
    return switch (episode.state) {
      OfflineEpisodeState.downloaded => onPlay,
      OfflineEpisodeState.expired => onSwitchSource,
      OfflineEpisodeState.downloading || OfflineEpisodeState.queued => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final expired = episode.state == OfflineEpisodeState.expired;
    return tapWrapper(
      Padding(
        // Vertical only: the episodes card is full-bleed (no own horizontal
        // padding), so the row content sits at the 16px page gutter instead
        // of stacking 12 more on top of it.
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (selectMode)
              _EpisodeCheckbox(selected: selected, onToggle: onSelect)
            else
              // The episode badge leads every row, queued ones included: the
              // design puts the drag handle on the right, next to the delete
              // button, so the queued row still says which episode it is.
              //
              // The badge carries the bare ordinal ("01"), the same shape the
              // mobile detail page uses in its prefix box. "Ep 01" spelled the
              // unit out twice on a row whose title already sits next to it,
              // and the detail page's convention is the app's convention.
              _EpisodeNumBadge(num: episode.badgeLabel),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The TITLE outranks the specs line: this list's scan target
                  // is the episode name, and title/specs at the same 12px
                  // size read as one uniform grey column. body.sm + w600
                  // gives the title the dominant ink; specs stay xs2 muted
                  // below.
                  Text(
                    selectMode
                        ? '${episode.badgeLabel} · ${episode.title}'
                        : episode.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: expired
                          ? colors.error
                          : colors.foreground.withAlpha(216),
                    ),
                  ),
                  if (episode.state == OfflineEpisodeState.downloading) ...[
                    const SizedBox(height: 6),
                    FDeterminateProgress(value: episode.progress),
                  ],
                  const SizedBox(height: 2),
                  // Two tiers: the SPECS line carries the technical facts, and
                  // the WATCHED state rides as a badge beside the title.
                  // Appending "Watched" to the specs string buried the state
                  // behind three separators of technical text, so a scanned
                  // column of episode rows read as one uniform grey line.
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _specs(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            color: expired
                                ? colors.error
                                : colors.mutedForeground,
                          ),
                        ),
                      ),
                      if (episode.watched) ...[
                        const SizedBox(width: 6),
                        SmallBadge(
                          dense: true,
                          label: 'download.watched'.i18n,
                          labelColor: colors.mutedForeground,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // The destructive trash keeps a thumb-safe gap from the title.
            const SizedBox(width: 8),
            if (!selectMode) ...[
              // The drag handle takes the trailing slot on a queued row: it has
              // nothing to play or resume, and the design puts the grip beside
              // the delete button.
              if (episode.state == OfflineEpisodeState.queued)
                ReorderableDragStartListener(
                  index: index,
                  child: SizedBox(
                    width: 44,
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
              FButton.icon(
                variant: .ghost,
                size: .sm,
                style: downloadIconButtonStyle(context.theme.style),
                onPress: onDelete,
                semanticsLabel: 'download.delete_episode'.i18n.fill({
                  'ep': episode.num,
                }),
                child: Icon(
                  FLucideIcons.trash2,
                  size: 16,
                  color: colors.mutedForeground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The whole-row tap handler. Rows without a tap action (queued /
  /// downloading) absorb the tap so it does not fall through.
  ///
  /// Wrapped in a GestureDetector rather than making the widget an FTile: the
  /// reorderable list needs the row's existing shape, and the tap behaviour is
  /// the only thing the episode-list convention contributes.
  Widget tapWrapper(Widget child) {
    final action = _tapAction;
    if (action == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: action,
      child: child,
    );
  }

  /// The technical facts line. The WATCHED state is NOT part of it: it rides
  /// as a badge, so the two can be scanned independently.
  ///
  /// The SOURCE is not repeated here either: the series header already names
  /// it ("Miruro +1 source"), so every row spelling it again was pure
  /// redundancy -- and it pushed the size off the end of the line, so the
  /// number the reader actually wanted ("368 MB") got cut.
  String _specs() {
    // The format is NOT repeated here: every episode of a series shares
    // the series' format, and the summary card above already carries it in
    // its own badge. So a column of rows repeated "MP4" on every line,
    // which was noise AND what pushed the size to the row's edge.
    //
    // A page-list chapter's progress is a PAGE count (the backend counts
    // the pages it fetched), so the row prints that pair with its own unit
    // instead of formatting it as bytes. A video row's progress is bytes.
    final pageProgress = episode.pagesTotal > 0
        ? formatDownloadProgress(
            episode.pagesDone,
            episode.pagesTotal,
            episode.mediaType,
          )
        : null;
    return switch (episode.state) {
      OfflineEpisodeState.downloaded => formatBytes(episode.savedBytes),
      OfflineEpisodeState.downloading =>
        '${pageProgress ?? formatProgressBytes(episode.savedBytes, episode.totalBytes)} · ${(episode.progress * 100).round()}%',
      OfflineEpisodeState.queued =>
        '${'download.queued_waiting'.i18n} · ${pageProgress ?? formatBytes(episode.totalBytes)}',
      OfflineEpisodeState.expired =>
        '${'download.link_expired'.i18n} · ${pageProgress ?? formatBytes(episode.totalBytes)}',
    };
  }
}

/// The episode's ordinal, in the app's badge vocabulary.
///
/// forui FIRST: this is [SmallBadge] -- the app's [FBadge] wrapper -- not a
/// hand-rolled container. The SizedBox only pins the badge to the design's
/// square footprint (44 x 32); the badge itself, its surface, its radius
/// and its label all come from the primitive.
class _EpisodeNumBadge extends StatelessWidget {
  const _EpisodeNumBadge({required this.num});

  final String num;

  @override
  Widget build(BuildContext context) {
    return SquareBadge(label: num, size: 32);
  }
}

class _EpisodeCheckbox extends StatelessWidget {
  const _EpisodeCheckbox({required this.selected, required this.onToggle});

  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: FCheckbox(
          value: selected,
          semanticsLabel: 'common.select'.i18n,
          onChange: (_) => onToggle(),
        ),
      ),
    );
  }
}
