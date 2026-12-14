import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// One episode of an offline series, in whichever state it is: saved on disk,
/// mid-download, waiting in the queue, or a link that expired and needs a
/// source switch.
///
/// The ROW is the app's [MiruTile] (leading · title/subtitle · trailing) with
/// the hairline as the row's OWN footer — the reorderable list gives every
/// child the same extent, so a separate divider child is stretched into an
/// empty band. The trailing slot carries the state's action plus the
/// destructive trash, mirroring the design's row: play for a saved episode,
/// pause/resume for a live one, the drag grip for a waiting one, Switch for an
/// expired one.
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
    this.dragEnabled = false,
    this.showDivider = false,
  });

  /// Position inside the reorderable list; the drag handle binds to it.
  final int index;
  final OfflineEpisodeItem episode;
  final bool selectMode;
  final bool selected;
  final VoidCallback onSelect;

  /// The row's play action: open/play for a downloaded episode, switch source
  /// for an expired one.
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onSwitchSource;
  final VoidCallback onDelete;

  /// Whether the queued rows may be dragged right now.
  ///
  /// The design gates the grip to the Queue tab: outside it a waiting row
  /// shows a muted clock instead, so the handle never promises a reorder the
  /// list will not perform.
  final bool dragEnabled;

  /// Draws the hairline UNDER this row (the row's own footer, never a list
  /// child — see the class doc).
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final expired = episode.state == OfflineEpisodeState.expired;
    final content = MiruTile(
      // Vertical only: the episodes card is full-bleed (no own horizontal
      // padding), so the row content sits at the page gutter instead of
      // stacking more on top of it.
      padding: const EdgeInsets.symmetric(vertical: 10),
      leading: selectMode
          ? _EpisodeCheckbox(selected: selected, onToggle: onSelect)
          // The episode badge leads every row, queued ones included: the
          // design puts the drag handle on the right, next to the delete
          // button, so a queued row still says which episode it is.
          //
          // The badge carries the bare ordinal ("01"), the same shape the
          // mobile detail page uses in its prefix box.
          : _EpisodeNumBadge(num: episode.badgeLabel),
      title: Text(
        selectMode
            ? '${episode.badgeLabel} · ${episode.title}'
            : episode.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: typography.body.sm.copyWith(
          fontWeight: FontWeight.w600,
          color: expired ? colors.error : colors.foreground.withAlpha(216),
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (episode.state == OfflineEpisodeState.downloading) ... [
            const SizedBox(height: 6),
            FDeterminateProgress(value: episode.progress),
          ],
          // Two tiers: the SPECS line carries the technical facts, and the
          // WATCHED state rides as a badge beside the title.
          Row(
            children: [
              Expanded(
                child: Text(
                  _specs(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.xs2.copyWith(
                    color: expired ? colors.error : colors.mutedForeground,
                  ),
                ),
              ),
              if (episode.watched) ... [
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
      // The hairline is the ROW's footer, inset to the text column: the
      // reorderable list gives every child the same extent, so a divider as a
      // list child is stretched into a full empty band.
      below: showDivider
          ? Padding(
              padding: const EdgeInsets.only(left: 52, right: 16, top: 10),
              child: Container(height: 1, color: colors.border),
            )
          : null,
      trailing: selectMode ? null : _trailing(context),
    );

    final row = expired
        // An expired link is the one row state that must be findable at a
        // glance: a 2px error rule down its left edge, no fill.
        ? DecoratedBox(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: colors.error, width: 2)),
            ),
            child: content,
          )
        : content;

    // A watched episode is done: the row dims to it without hiding its
    // controls, the same read the design gives it.
    final watched = episode.watched
        ? Opacity(opacity: 0.75, child: row)
        : row;

    // SELECT MODE makes the whole row the tap target; outside it the trailing
    // controls are the only affordances, so a stray tap never fires an action.
    if (!selectMode) return watched;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSelect,
      child: watched,
    );
  }

  /// The state's action beside the trash: play, pause/resume, Switch, or the
  /// drag grip a waiting row carries.
  Widget _trailing(BuildContext context) {
    final colors = context.theme.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        switch (episode.state) {
          OfflineEpisodeState.downloaded => _iconButton(
            context,
            icon: FLucideIcons.play,
            semanticsLabel: 'download.play_episode'.i18n.fill({
              'ep': episode.num,
            }),
            onPress: onPlay,
          ),
          OfflineEpisodeState.downloading => _iconButton(
            context,
            icon: episode.paused ? FLucideIcons.play : FLucideIcons.pause,
            semanticsLabel: episode.paused
                ? 'download.resume_ep'.i18n.fill({'ep': episode.num})
                : 'download.pause_episode'.i18n.fill({'ep': episode.num}),
            onPress: onPause,
            muted: episode.paused,
          ),
          OfflineEpisodeState.queued => dragEnabled
              // The queued row's grab band, not just the glyph: the drag
              // listener's hit area defers to its children, so the spacer
              // around the icon delivered no pointer-down. An OPAQUE
              // GestureDetector makes the whole THUMB-SIZED band the drag
              // target (no callbacks, so no recognizer competes).
              ? ReorderableDragStartListener(
                  index: index,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      width: 56,
                      height: 44,
                      child: Center(
                        child: Icon(
                          FLucideIcons.gripVertical,
                          size: 20,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                  ),
                )
              : _clock(context),
          OfflineEpisodeState.expired => FButton(
            variant: .destructive,
            size: .sm,
            onPress: onSwitchSource,
            child: Text('download.switch_source'.i18n),
          ),
        },
        _iconButton(
          context,
          icon: FLucideIcons.trash2,
          semanticsLabel: 'download.delete_episode'.i18n.fill({
            'ep': episode.num,
          }),
          onPress: onDelete,
          muted: true,
        ),
      ],
    );
  }

  Widget _iconButton(
    BuildContext context, {
    required IconData icon,
    required String semanticsLabel,
    required VoidCallback onPress,
    bool muted = false,
  }) {
    final colors = context.theme.colors;
    return FButton.icon(
      variant: .ghost,
      size: .sm,
      style: downloadIconButtonStyle(context.theme.style),
      onPress: onPress,
      semanticsLabel: semanticsLabel,
      child: Icon(
        icon,
        size: 16,
        color: muted ? colors.mutedForeground : colors.foreground,
      ),
    );
  }

  /// The waiting row's placeholder outside the Queue tab: the reorder lives
  /// there, so here the slot says "waiting" instead of promising a drag.
  Widget _clock(BuildContext context) {
    final colors = context.theme.colors;
    return ExcludeSemantics(
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Icon(
            FLucideIcons.clock,
            size: 16,
            color: colors.mutedForeground.withAlpha(128),
          ),
        ),
      ),
    );
  }

  /// The technical facts line. The WATCHED state is NOT part of it: it rides
  /// as a badge, so the two can be scanned independently.
  ///
  /// The unit is not a style choice: the backend counts a DIFFERENT thing per
  /// media type (bytes for MP4, segments for HLS, pages for manga), and the
  /// formatter reads the media type to pick the word.
  String _specs() {
    return switch (episode.state) {
      OfflineEpisodeState.downloaded => formatBytes(episode.savedBytes),
      OfflineEpisodeState.downloading =>
        '${formatDownloadProgress(episode.savedBytes, episode.totalBytes, episode.mediaType)} · ${(episode.progress * 100).round()}%',
      OfflineEpisodeState.queued =>
        '${'download.queued_waiting'.i18n} · ${formatDownloadTotal(episode.totalBytes, episode.mediaType)}',
      OfflineEpisodeState.expired =>
        '${'download.link_expired'.i18n} · ${formatDownloadTotal(episode.totalBytes, episode.mediaType)}',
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