import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// One episode of an offline series, in whichever state it is: saved on disk,
/// mid-download, waiting in the queue, or a link that expired and needs a
/// source switch.
///
/// The ROW is the app's [MiruTile] (leading · title/subtitle · trailing) with
/// the hairline as the row's OWN footer — the reorderable list gives every
/// child the same extent, so a separate divider child is stretched into an
/// empty band. The whole row is the tap target (tap-to-watch), and the
/// trailing slot carries exactly ONE button — the state's own action: delete
/// for a saved episode (no source to switch, it is already on disk),
/// pause/resume for a live one, the waiting cue (or Queue-tab drag grip) for
/// a queued one, Switch source for an expired one.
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
    this.onEnterSelect,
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

  /// Long-press sheet's "Select": enters selection mode with this row
  /// picked (the platform's long-press-to-select convention).
  final VoidCallback? onEnterSelect;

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
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      leading: selectMode
          ? _EpisodeCheckbox(selected: selected, onToggle: onSelect)
          // The design's "Ep 01" chip: forui's badge as a fixed square, so
          // every row's text starts on the same column.
          : SquareBadge(
              label: episode.badgeLabel,
              size: 32,
              variant: expired
                  ? FBadgeVariant.destructive
                  : FBadgeVariant.secondary,
            ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              // In select mode the checkbox takes the ordinal chip's slot,
              // so the ordinal moves into the title.
              selectMode
                  ? '${episode.badgeLabel} · ${episode.title}'
                  : episode.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.sm.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.foreground,
              ),
            ),
          ),
          if (episode.watched) ...[
            const SizedBox(width: 4),
            Icon(FLucideIcons.circleCheck, size: 14, color: colors.primary),
          ],
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 2),
          Text(
            _metaLine(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.xs2.copyWith(
              color: expired ? colors.error : colors.mutedForeground,
            ),
          ),
        ],
      ),
      trailing: selectMode ? null : _status(context),
    );

    // Every state keeps ONE row height: the progress bar rides in the
    // tile's bottom padding (under the text column) instead of adding a
    // line, so the list never jumps when a download starts or finishes.
    final banded = episode.state == OfflineEpisodeState.downloading
        ? Stack(
            children: [
              content,
              PositionedDirectional(
                start: 56,
                end: 12,
                bottom: 4,
                child: SizedBox(
                  height: 3,
                  // A paused bar is dimmed so it never reads as moving.
                  child: Opacity(
                    opacity: episode.paused ? 0.35 : 1,
                    child: FDeterminateProgress(value: episode.progress),
                  ),
                ),
              ),
            ],
          )
        : content;
    // Selected rows carry the secondary surface, not just a tick.
    final tinted = selectMode && selected
        ? ColoredBox(color: colors.secondary, child: banded)
        : banded;

    // A full-width hairline under every row but the last — the tile
    // group's own divider, drawn here because the rows live inside ONE
    // ReorderableListView child of the group.
    final row = showDivider
        ? DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: tinted,
          )
        : tinted;

    final watched = episode.watched ? Opacity(opacity: 0.75, child: row) : row;

    // The WHOLE tile is the target (mobile convention): tap runs the row's
    // primary action, long-press opens every action, swipe left deletes.
    // No per-row icon buttons — seven bare trash cans were seven chances
    // to delete by mistake, and they crowded the title.
    // FTappable (not a bare GestureDetector) for forui's pressed/focus
    // feedback; the bounce is off so a long list doesn't wobble.
    final tappable = FTappable(
      style: .delta(motion: .delta(bounceTween: FTappableMotion.noBounceTween)),
      semanticsLabel: '${episode.badgeLabel} ${episode.title}',
      selected: selectMode && selected,
      onPress: selectMode
          ? onSelect
          : episode.state == OfflineEpisodeState.queued
          ? () => _showActions(context)
          : _primaryAction,
      onLongPress: selectMode ? null : () => _showActions(context),
      child: watched,
    );
    if (selectMode || dragEnabled) return tappable;
    return Dismissible(
      key: ValueKey('dismiss-${episode.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: colors.destructive,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(FLucideIcons.trash2, color: colors.destructiveForeground),
      ),
      // The host removes the row (with an undo toast); the list rebuilds
      // from data, so the dismissible itself never commits the removal.
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: tappable,
    );
  }

  /// What a tap does, by state — the trailing glyph advertises it.
  void _primaryAction() => switch (episode.state) {
    OfflineEpisodeState.downloaded => onPlay(),
    OfflineEpisodeState.downloading => onPause(),
    OfflineEpisodeState.expired => onSwitchSource(),
    OfflineEpisodeState.queued => null,
  };

  void _showActions(BuildContext context) {
    // "Episode 7", not the raw "#7" ordinal.
    final ep = 'media.episode_number'.i18n.fill({
      'n': int.tryParse(episode.badgeLabel)?.toString() ?? episode.badgeLabel,
    });
    showActionsSheet(
      context: context,
      title: '${episode.badgeLabel} · ${episode.title}',
      actions: [
        if (episode.state == OfflineEpisodeState.downloaded)
          SheetAction(
            label: 'download.play_episode'.i18n.fill({'ep': ep}),
            icon: FLucideIcons.play,
            onPress: onPlay,
          ),
        if (episode.state == OfflineEpisodeState.downloading)
          SheetAction(
            label: episode.paused
                ? 'download.resume_ep'.i18n.fill({'ep': ep})
                : 'download.pause_episode'.i18n.fill({'ep': ep}),
            icon: episode.paused ? FLucideIcons.play : FLucideIcons.pause,
            onPress: onPause,
          ),
        if (episode.state == OfflineEpisodeState.expired)
          SheetAction(
            label: 'download.switch_source'.i18n,
            icon: FLucideIcons.refreshCw,
            onPress: onSwitchSource,
          ),
        if (onEnterSelect != null)
          SheetAction(
            label: 'common.select'.i18n,
            icon: FLucideIcons.squareCheck,
            onPress: onEnterSelect!,
          ),
        SheetAction(
          label: 'download.delete_episode'.i18n.fill({'ep': ep}),
          icon: FLucideIcons.trash2,
          onPress: onDelete,
          destructive: true,
        ),
      ],
    );
  }

  /// A passive status glyph (not a button): it tells what a tap will do —
  /// ▷ play, ⏸/▷ pause/resume, ⟳ fix the source, 🕒 waiting. A queued row
  /// in the Queue tab shows its drag handle instead, the one control that
  /// cannot be a tap.
  Widget _status(BuildContext context) {
    final colors = context.theme.colors;
    if (episode.state == OfflineEpisodeState.queued && dragEnabled) {
      return ReorderableDragStartListener(
        index: index,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: Icon(
                FLucideIcons.gripVertical,
                size: 16,
                color: colors.mutedForeground,
              ),
            ),
          ),
        ),
      );
    }
    final (IconData icon, Color color) = switch (episode.state) {
      OfflineEpisodeState.downloaded => (FLucideIcons.play, colors.foreground),
      OfflineEpisodeState.downloading =>
        episode.paused
            ? (FLucideIcons.play, colors.mutedForeground)
            : (FLucideIcons.pause, colors.foreground),
      OfflineEpisodeState.queued => (
        FLucideIcons.clock,
        colors.mutedForeground.withAlpha(160),
      ),
      OfflineEpisodeState.expired => (FLucideIcons.refreshCw, colors.error),
    };
    return ExcludeSemantics(
      child: SizedBox(
        width: 28,
        height: 36,
        child: Center(child: Icon(icon, size: 16, color: color)),
      ),
    );
  }

  String _metaLine() {
    final parts = <String>[
      if (episode.extLabel.isNotEmpty) episode.extLabel,
      if (episode.formatLabel.isNotEmpty) episode.formatLabel,
      _specs(),
    ];
    return parts.join(' · ');
  }

  /// The technical facts. The WATCHED state is NOT part of it: it rides as a
  /// check beside the title, so the two can be scanned independently.
  ///
  /// The unit is not a style choice: the backend counts a DIFFERENT thing per
  /// media type (bytes for MP4, segments for HLS, pages for manga), and the
  /// formatter reads the media type to pick the word.
  String _specs() {
    return switch (episode.state) {
      OfflineEpisodeState.downloaded => formatBytes(episode.savedBytes),
      OfflineEpisodeState.downloading =>
        '${episode.paused ? '${'download.batch_paused'.i18n} · ' : ''}${formatDownloadProgress(episode.savedBytes, episode.totalBytes, episode.mediaType)} · ${(episode.progress * 100).round()}%',
      OfflineEpisodeState.queued =>
        '${'download.queued_waiting'.i18n} · ${formatDownloadTotal(episode.totalBytes, episode.mediaType)}',
      OfflineEpisodeState.expired =>
        '${'download.link_expired'.i18n} · ${formatDownloadTotal(episode.totalBytes, episode.mediaType)}',
    };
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
