import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/offline_episode_row.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// Status facet the series tabs filter on.
enum SeriesTab { all, downloaded, queue }

extension on SeriesTab {
  String label(int count) => switch (this) {
    SeriesTab.all => 'download.tab_all'.i18n.fill({'count': '$count'}),
    SeriesTab.downloaded => 'download.tab_downloaded'.i18n.fill({
      'count': '$count',
    }),
    SeriesTab.queue => 'download.tab_queue'.i18n.fill({'count': '$count'}),
  };

  bool matches(OfflineEpisodeItem episode) => switch (this) {
    SeriesTab.all => true,
    SeriesTab.downloaded => episode.state == OfflineEpisodeState.downloaded,
    // Everything still on its way waits under Queue — the finished tab holds
    // only what is on disk, and a failed episode's recovery lives with the
    // queue work it interrupts.
    SeriesTab.queue =>
      episode.state == OfflineEpisodeState.downloading ||
      episode.state == OfflineEpisodeState.queued ||
      episode.state == OfflineEpisodeState.expired,
  };
}

/// One series' offline footprint: what is saved, what is in flight, and the
/// per-episode actions (play, pause, switch source, delete, reorder).
///
/// Pure presentation: mutations leave through callbacks.
class OfflineSeriesView extends HookConsumerWidget {
  const OfflineSeriesView({
    super.key,
    required this.summary,
    required this.onResume,
    required this.onCleanWatched,
    required this.onOpenSeriesDetail,
    required this.onOpenEpisode,
    required this.onPauseEpisode,
    required this.onSwitchSource,
    required this.onDeleteEpisode,
    required this.onRemoveEpisodes,
    required this.onRestoreEpisodes,
    required this.onReorder,
    this.onReorderStart,
    this.onReorderEnd,
  });

  final OfflineSeriesSummary summary;
  final VoidCallback? onResume;
  final VoidCallback onCleanWatched;
  final ValueChanged<OfflineEpisodeItem> onOpenEpisode;
  final ValueChanged<OfflineEpisodeItem> onPauseEpisode;
  final ValueChanged<OfflineEpisodeItem> onSwitchSource;

  /// Single-episode deletes, restorable as a batch through
  /// [onRestoreEpisodes].
  final ValueChanged<OfflineEpisodeItem> onDeleteEpisode;

  /// The batch bar's removal: every selected episode at once, so one armed
  /// confirm covers the selection instead of one dialog per row.
  final ValueChanged<List<OfflineEpisodeItem>> onRemoveEpisodes;
  final ValueChanged<List<OfflineEpisodeItem>> onRestoreEpisodes;

  /// Moves one queued episode to another queued episode's position. Indices
  /// are resolved to ids here because the list on screen can be a filtered
  /// subset of [OfflineSeriesSummary.episodes].
  final void Function(String fromId, String toId) onReorder;

  /// Drag lifecycle: the host freezes its reload while a drag runs, so a
  /// progress tick cannot rebuild the list out from under the gesture.
  final VoidCallback? onReorderStart;
  final VoidCallback? onReorderEnd;

  /// Opens the SERIES DETAIL page (the same page the downloads hub's library
  /// rows open). The summary card's whole-body tap; the episode rows keep
  /// their own play/switch actions, so the two levels never blur.
  final VoidCallback onOpenSeriesDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = useState('');
    final tab = useState(SeriesTab.all);
    final selectMode = useState(false);
    final selected = useState(<String>{});
    // The batch bar's two-step confirm: a remove that frees bytes asks
    // twice, once per the design, and the arm lapses if the selection moves.
    final armed = useState(false);

    final q = query.value.trim().toLowerCase();
    final visible = summary.episodes.where((ep) {
      final tabOk = tab.value.matches(ep);
      final qOk =
          q.isEmpty ||
          ep.num.toLowerCase().contains(q) ||
          ep.title.toLowerCase().contains(q) ||
          ep.extLabel.toLowerCase().contains(q);
      return tabOk && qOk;
    }).toList();

    void leaveSelectMode() {
      selectMode.value = false;
      selected.value = <String>{};
      armed.value = false;
    }

    void deleteEpisode(OfflineEpisodeItem ep) {
      onDeleteEpisode(ep);
      showUndoToast(
        title: ep.savedBytes > 0
            ? 'download.undo_freed_episode'.i18n.fill({
                'ep': ep.num,
                'size': formatBytes(ep.savedBytes),
              })
            : 'download.undo_removed_episode'.i18n.fill({'ep': ep.num}),
        icon: FLucideIcons.trash2,
        onUndo: () => onRestoreEpisodes([ep]),
      );
    }

    void cleanWatched() {
      final watched = summary.episodes
          .where((ep) => ep.watched)
          .toList(growable: false);
      onCleanWatched();
      showUndoToast(
        title: 'download.undo_freed_watched'.i18n.fill({
          'count': '${watched.length}',
          'size': formatBytes(
            watched.fold<int>(0, (sum, ep) => sum + ep.savedBytes),
          ),
        }),
        icon: FLucideIcons.trash2,
        onUndo: () => onRestoreEpisodes(watched),
      );
    }

    return Stack(
      children: [
        MiruScaffold.mobile(
          childPad: false,
          sliverHeaders: [
            StaticSliverHeaderDelegate(
              maxExtent: 56,
              minExtent: 56,
              child: DownloadsScreenHeader(
                title: summary.title,
                trailing: FButton(
                  variant: .ghost,
                  size: .sm,
                  onPress: () {
                    if (selectMode.value) {
                      leaveSelectMode();
                    } else {
                      selectMode.value = true;
                    }
                  },
                  child: Text(
                    selectMode.value
                        ? 'common.done'.i18n
                        : 'common.select'.i18n,
                  ),
                ),
              ),
            ),
          ],
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: _EpisodeSearchField(
                  onChanged: (value) => query.value = value,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: _SeriesSummaryCard(
                  summary: summary,
                  onResume: onResume,
                  onCleanWatched: cleanWatched,
                  // The card itself opens the SERIES DETAIL — the same page
                  // the hub's library rows open. Episode rows keep their own
                  // play action, so the card vs row distinction is
                  // series-level vs episode-level.
                  onOpenDetail: onOpenSeriesDetail,
                ),
              ),
            ),
            // The status facets: with a mixed series the three states are
            // what the reader sorts by, and each chip carries its own count
            // so a tap never lands on an empty list.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  clipBehavior: Clip.none,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final facet in SeriesTab.values) ...[
                        SearchPill(
                          key: ValueKey('series-tab-${facet.name}'),
                          label: facet.label(
                            summary.episodes.where(facet.matches).length,
                          ),
                          selected: tab.value == facet,
                          onTap: () {
                            tab.value = facet;
                            armed.value = false;
                          },
                        ),
                        if (facet != SeriesTab.values.last)
                          const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: visible.isEmpty
                    ? _EpisodeEmptyNotice()
                    : MiruTileGroup(
                        // The rows own their hairlines (see
                        // OfflineEpisodeRow.showDivider) because the list's
                        // children are the rows alone: a divider as a list
                        // child is stretched into an empty band.
                        divider: MiruTileDivider.none,
                        children: [
                          ReorderableListView(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            onReorderItem: (oldIndex, newIndex) {
                              final from = visible[oldIndex];
                              final to =
                                  visible[newIndex > oldIndex
                                      ? newIndex - 1
                                      : newIndex];
                              final reorderable =
                                  from.state == OfflineEpisodeState.queued &&
                                  to.state == OfflineEpisodeState.queued;
                              if (reorderable) onReorder(from.id, to.id);
                            },
                            onReorderStart: onReorderStart == null
                                ? null
                                : (_) => onReorderStart!(),
                            onReorderEnd: onReorderEnd == null
                                ? null
                                : (_) => onReorderEnd!(),
                            children: [
                              for (var i = 0; i < visible.length; i++)
                                OfflineEpisodeRow(
                                  key: ValueKey(visible[i].id),
                                  index: i,
                                  episode: visible[i],
                                  selectMode: selectMode.value,
                                  selected: selected.value.contains(
                                    visible[i].id,
                                  ),
                                  // The grip is a Queue-tab affordance: a
                                  // waiting row offers it there and nowhere
                                  // else, matching the design.
                                  dragEnabled:
                                      tab.value == SeriesTab.queue &&
                                      visible[i].state ==
                                          OfflineEpisodeState.queued,
                                  showDivider: i != visible.length - 1,
                                  onSelect: () {
                                    armed.value = false;
                                    final next = {...selected.value};
                                    if (!next.remove(visible[i].id)) {
                                      next.add(visible[i].id);
                                    }
                                    selected.value = next;
                                  },
                                  onPlay: () => onOpenEpisode(visible[i]),
                                  onPause: () => onPauseEpisode(visible[i]),
                                  onSwitchSource: () =>
                                      onSwitchSource(visible[i]),
                                  onDelete: () => deleteEpisode(visible[i]),
                                ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
        if (selectMode.value)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _EpisodeBatchBar(
              allSelected:
                  visible.isNotEmpty &&
                  visible.every((ep) => selected.value.contains(ep.id)),
              selectedCount: selected.value.length,
              armed:
                  armed.value &&
                  selected.value
                      .map((id) => summary.episodes.firstWhere((ep) => ep.id == id))
                      .any((ep) => ep.savedBytes > 0),
              onSelectAll: () {
                armed.value = false;
                final allSelected =
                    visible.isNotEmpty &&
                    visible.every((ep) => selected.value.contains(ep.id));
                selected.value = allSelected
                    ? <String>{}
                    : {for (final ep in visible) ep.id};
              },
              onRemove: () {
                final removing = visible
                    .where((ep) => selected.value.contains(ep.id))
                    .toList(growable: false);
                if (removing.isEmpty) return;
                final freesBytes = removing.any((ep) => ep.savedBytes > 0);
                // A selection that frees bytes confirms twice; one that only
                // drops queue entries removes at once.
                if (freesBytes && !armed.value) {
                  armed.value = true;
                  return;
                }
                onRemoveEpisodes(removing);
                showUndoToast(
                  title: 'download.batch_removed'.i18n.fill({
                    'count': '${removing.length}',
                  }),
                  icon: FLucideIcons.trash2,
                  onUndo: () => onRestoreEpisodes(removing),
                );
                leaveSelectMode();
              },
            ),
          ),
      ],
    );
  }
}

class _SeriesSummaryCard extends StatelessWidget {
  const _SeriesSummaryCard({
    required this.summary,
    required this.onResume,
    required this.onCleanWatched,
    required this.onOpenDetail,
  });

  final OfflineSeriesSummary summary;
  final VoidCallback? onResume;
  final VoidCallback onCleanWatched;

  /// The whole-card tap: opens the series detail page (the same page the
  /// hub's library rows open).
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    // The card is TWO stacked hit regions: the body (cover + meta) opens the
    // series detail, the action row plays/cleans. They are siblings, not
    // nested, because a nested FTappable's tap would swallow the buttons —
    // and a body-only tap target keeps "play" from firing when the reader
    // meant to see the series.
    return MiruCard(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          FTappable(
            onPress: onOpenDetail,
            // The app's tile skeleton (leading · title/subtitle): the same
            // row geometry the library list and the queue rows use, so the
            // series header reads as one of them.
            child: MiruTile(
              padding: const EdgeInsets.all(12),
              // The cover SLOT: the placeholder under the network image,
              // so the artwork column never reads as empty space.
              leading: DownloadCover(
                url: summary.coverUrl,
                title: summary.title,
                width: 56,
                height: 80,
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The SERIES NAME leads the card: the sticky header
                  // squeezes it into a 2-line slot, so the card is where
                  // content identity belongs. The source drops to a muted
                  // secondary line under it.
                  Text(
                    summary.seriesName ?? summary.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          summary.extLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SmallBadge(label: summary.formatLabel, dense: true),
                    ],
                  ),
                  const SizedBox(height: 2),
                  // WHERE TO RESUME: the reader's actual position, the
                  // one question this card exists to answer. The old
                  // line only counted episodes; it never said which
                  // chapter to open next.
                  if (summary.resumeTarget != null)
                    Text(
                      'download.resume_at'.i18n.fill({
                        'ep': summary.resumeTarget!.num,
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.xs2.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 2),
                  // The on-device line: what is saved, what is still
                  // in flight, one line at 12px.
                  Text(
                    summary.inFlightCount > 0
                        ? 'download.on_device_inflight'.i18n.fill({
                            'done': '${summary.downloadedCount}',
                            'total': '${summary.episodes.length}',
                            'size': formatBytes(summary.savedBytes),
                            'inflight': '${summary.inFlightCount}',
                          })
                        : 'download.on_device'.i18n.fill({
                            'done': '${summary.downloadedCount}',
                            'total': '${summary.episodes.length}',
                            'size': formatBytes(summary.savedBytes),
                          }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.xs2.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _SeriesSummaryActions(
            summary: summary,
            onResume: onResume,
            onCleanWatched: onCleanWatched,
          ),
        ],
      ),
    );
  }
}

/// The card's action row. It sits BESIDE the tappable body (not inside it):
/// a button press here plays/cleans, and must not ALSO open the series
/// detail page the body tap opens.
class _SeriesSummaryActions extends StatelessWidget {
  const _SeriesSummaryActions({
    required this.summary,
    required this.onResume,
    required this.onCleanWatched,
  });

  final OfflineSeriesSummary summary;
  final VoidCallback? onResume;
  final VoidCallback onCleanWatched;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final target = summary.resumeTarget;
    final resumeLabel = target == null
        ? 'download.none_downloaded'.i18n
        : (target.watched
              ? 'download.replay_episode'.i18n.fill({'ep': target.num})
              : 'download.play_episode'.i18n.fill({'ep': target.num}));
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: FButton(
              // No target (nothing on disk): disabled state communicates
              // that the primary action is unavailable.
              onPress: target == null ? null : onResume,
              child: Text(
                resumeLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                semanticsLabel: 'download.play_episode'.i18n,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // "Clean watched" is a MAINTENANCE action, not a peer of the
          // primary CTA: it collapses to an icon button so the primary
          // label is never truncated.
          FButton.icon(
            variant: .ghost,
            size: .sm,
            onPress: summary.watchedCount == 0 ? null : onCleanWatched,
            semanticsLabel: summary.watchedCount == 0
                ? 'download.clean_watched'.i18n
                : 'download.clean_watched_count'.i18n.fill({
                    'count': '${summary.watchedCount}',
                  }),
            child: Icon(
              FLucideIcons.trash2,
              size: 16,
              color: colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeSearchField extends HookWidget {
  const _EpisodeSearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    return searchField(
      controller: controller,
      hint: 'download.search_chapters'.i18n,
      onChange: onChanged,
      onSubmit: (_) {},
    );
  }
}

class _EpisodeEmptyNotice extends StatelessWidget {
  const _EpisodeEmptyNotice();

  @override
  Widget build(BuildContext context) {
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Column(
          children: [
            Text(
              'download.chapters_empty_title'.i18n,
              style: context.theme.typography.body.xs2,
            ),
            const SizedBox(height: 4),
            Text(
              'download.episodes_empty_hint'.i18n,
              textAlign: TextAlign.center,
              style: context.theme.typography.body.xs2.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EpisodeBatchBar extends StatelessWidget {
  const _EpisodeBatchBar({
    required this.allSelected,
    required this.selectedCount,
    required this.armed,
    required this.onSelectAll,
    required this.onRemove,
  });

  final bool allSelected;
  final int selectedCount;

  /// The two-step confirm's second step: the button reads "Confirm (N)"
  /// and one more tap performs the removal.
  final bool armed;
  final VoidCallback onSelectAll;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            FButton(
              variant: .outline,
              size: .sm,
              onPress: onSelectAll,
              child: Text(
                allSelected
                    ? 'common.deselect_all'.i18n
                    : 'common.select_all'.i18n,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'download.selected_count'.i18n.fill({
                  'count': '$selectedCount',
                }),
                style: context.theme.typography.body.xs2.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
            FButton(
              variant: .destructive,
              size: .sm,
              onPress: selectedCount == 0 ? null : onRemove,
              child: Text(
                armed
                    ? 'download.batch_remove_confirm'.i18n.fill({
                        'count': '$selectedCount',
                      })
                    : 'common.remove'.i18n,
              ),
            ),
          ],
        ),
      ),
    );
  }
}