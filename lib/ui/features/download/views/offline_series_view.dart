import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/offline_episode_row.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// Status facet the series tabs filter on.
enum SeriesTab { all, downloaded, queue }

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
    required this.onRestoreEpisodes,
    required this.onReorder,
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
  final ValueChanged<List<OfflineEpisodeItem>> onRestoreEpisodes;

  /// Moves one queued episode to another queued episode's position. Indices
  /// are resolved to ids here because the list on screen can be a filtered
  /// subset of [OfflineSeriesSummary.episodes].
  final void Function(String fromId, String toId) onReorder;

  /// Opens the SERIES DETAIL page (the same page the downloads hub's library
  /// rows open). The summary card's whole-body tap; the episode rows keep
  /// their own play/switch actions, so the two levels never blur.
  final VoidCallback onOpenSeriesDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = useState('');
    final selectMode = useState(false);
    final selected = useState(<String>{});

    final q = query.value.trim().toLowerCase();
    // The status chip rail was dropped (NLM review 2026-12-05, follow-up):
    // with a uniform dataset — every chapter downloaded, the common case for
    // a finished series — "All (N)" and "Downloaded (N)" were two pills
    // describing the same rows, and the counts repeated the summary card's
    // own number 60px below. The 52px band bought no filtering power. The
    // search field still narrows by number or title.
    final visible = summary.episodes.where((ep) {
      return q.isEmpty ||
          ep.num.toLowerCase().contains(q) ||
          ep.title.toLowerCase().contains(q) ||
          ep.extLabel.toLowerCase().contains(q);
    }).toList();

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
                    selectMode.value = !selectMode.value;
                    if (!selectMode.value) selected.value = <String>{};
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
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: visible.isEmpty
                    ? _EpisodeEmptyNotice()
                    : MiruCard(
                        clipBehavior: Clip.antiAlias,
                        child: ReorderableListView(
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
                                onSelect: () {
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
              onSelectAll: () {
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
                for (final ep in removing) {
                  onDeleteEpisode(ep);
                }
                showUndoToast(
                  title: 'download.undo_removed_episodes'.i18n.fill({
                    'count': '${removing.length}',
                  }),
                  icon: FLucideIcons.trash2,
                  onUndo: () => onRestoreEpisodes(removing),
                );
                selected.value = <String>{};
                selectMode.value = false;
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
  /// downloads hub's library rows open).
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
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (summary.coverUrl.isEmpty)
                    DownloadCoverPlaceholder(
                      width: 56,
                      height: 80,
                      title: summary.title,
                    )
                  else
                    ImageWidget(
                      imageUrl: summary.coverUrl,
                      width: 56,
                      height: 80,
                      borderRadius: 4,
                      errChild: DownloadCoverPlaceholder(
                        width: 56,
                        height: 80,
                        title: summary.title,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The SERIES NAME leads the card (NLM review
                        // 2026-12-05, severe #2): the sticky header squeezes
                        // it into a 2-line slot, so the card is where content
                        // identity belongs. The source drops to a muted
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
                            SmallBadge(
                              label: summary.formatLabel,
                              dense: true,
                            ),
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
                        // ABSORBED TELEMETRY (NLM follow-up): the dropped
                        // chip rail's counts now live here, one line, 12px.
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
          // label is never truncated (NLM review 2026-12-05, severe #3).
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
    required this.onSelectAll,
    required this.onRemove,
  });

  final bool allSelected;
  final int selectedCount;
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
              child: Text('common.remove'.i18n),
            ),
          ],
        ),
      ),
    );
  }
}
