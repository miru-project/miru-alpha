import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/downloads_spacing.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/offline_episode_row.dart';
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
    final openRow = useValueNotifier<Object?>(null);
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

    final selectedEpisodes = [
      for (final ep in summary.episodes)
        if (selected.value.contains(ep.id)) ep,
    ];

    return PopScope(
      canPop: !selectMode.value,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leaveSelectMode();
      },
      child: Stack(
        children: [
          MiruScaffold.mobile(
            contentWidth: kDownloadPageWidth,
            childPad: false,
            sliverHeaders: [
              StaticSliverHeaderDelegate(
                maxExtent: 56,
                minExtent: 56,
                child: DownloadsScreenHeader(
                  // Select mode says what it is: "2 selected" + Done, and the
                  // back chevron steps aside (Done / system Back leave the
                  // mode instead of the page).
                  title: selectMode.value
                      ? 'download.selected_count'.i18n.fill({
                          'count': '${selected.value.length}',
                        })
                      : summary.title,
                  showBack: !selectMode.value,
                  trailing: FButton(
                    variant: .ghost,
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
                  padding: const EdgeInsets.fromLTRB(
                    kDownloadPageGutter,
                    8,
                    kDownloadPageGutter,
                    0,
                  ),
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
              // A jump-to field earns its row only on a long list; seven
              // episodes are faster to scan than to search.
              if (summary.episodes.length > 12)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      kDownloadPageGutter,
                      12,
                      kDownloadPageGutter,
                      0,
                    ),
                    child: _EpisodeSearchField(
                      onChanged: (value) => query.value = value,
                      isPageMedia: summary.episodes.any(
                        (e) => isPageMediaType(e.mediaType),
                      ),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    kDownloadPageGutter,
                    8,
                    kDownloadPageGutter,
                    0,
                  ),
                  // The library's chip rail: both offline pages filter with
                  // the same pills, so the series tabs read as filters on the
                  // list below rather than a second navigation bar.
                  child: AppChipRail(
                    children: [
                      for (final facet in SeriesTab.values)
                        AppFilterPill(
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
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    kDownloadPageGutter,
                    8,
                    kDownloadPageGutter,
                    0,
                  ),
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
                                    openRow: openRow,
                                    onEnterSelect: () {
                                      armed.value = false;
                                      selected.value = {visible[i].id};
                                      selectMode.value = true;
                                    },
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
                selectedBytes: selectedEpisodes.fold(
                  0,
                  (sum, ep) => sum + ep.savedBytes,
                ),
                armed:
                    armed.value &&
                    selected.value
                        .map(
                          (id) =>
                              summary.episodes.firstWhere((ep) => ep.id == id),
                        )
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
      ),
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

  /// The cover + meta tap: opens the series detail page (the same page the
  /// hub's library rows open). The action buttons are SIBLINGS of these tap
  /// regions, never nested, so a press there plays/cleans without also
  /// opening the series.
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final target = summary.resumeTarget;
    final resumeLabel = target == null
        ? 'download.none_downloaded'.i18n
        : (target.watched
              ? 'download.replay_episode'.i18n.fill({'ep': target.badgeLabel})
              : 'media.play_episode'.i18n.fill({'ep': target.badgeLabel}));
    final cleanLabel = summary.watchedCount == 0
        ? 'download.clean_watched'.i18n
        : 'download.clean_watched_count'.i18n.fill({
            'count': '${summary.watchedCount}',
          });
    // What is on disk vs still owed. The queued half only reads when
    // something is actually still coming; otherwise the on-device count
    // carries the line.
    final total = summary.episodes.length;
    final onDeviceText = 'download.on_device'.i18n.fill({
      'done': '${summary.downloadedCount}',
      'total': '$total',
      'size': formatBytes(summary.savedBytes),
    });
    final queueText = summary.queueCount == 0
        ? null
        : '${'download.queued_count'.i18n.fill({'count': '${summary.queueCount}'})}'
              ' · ${formatBytes(summary.queuedBytes)}';

    return MiruCard(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The identity block is ONE tappable tile with a chevron — the
          // way into the series' detail page is visible, not hidden on the
          // cover.
          FTappable(
            onPress: onOpenDetail,
            semanticsLabel: summary.title,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
              child: Row(
                children: [
                  DownloadCover(
                    url: summary.coverUrl,
                    title: summary.title,
                    width: 48,
                    height: 68,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                summary.extLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.body.sm.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.foreground,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SmallBadge(
                              label: summary.formatLabel,
                              variant: FBadgeVariant.outline,
                              dense: true,
                            ),
                          ],
                        ),
                        // How complete the series is on this device —
                        // the question this page answers first.
                        const SizedBox(height: 6),
                        Text(
                          onDeviceText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs.copyWith(
                            color: colors.foreground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FDeterminateProgress(
                          value: total == 0
                              ? 0
                              : summary.downloadedCount / total,
                        ),
                        if (queueText != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            queueText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.xs2.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    FLucideIcons.chevronRight,
                    size: 16,
                    color: colors.mutedForeground,
                  ),
                ],
              ),
            ),
          ),
          // The page's main action, full width where the thumb is; the
          // housekeeping action beside it at equal weight but outlined.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FButton(
                    onPress: target == null ? null : onResume,
                    prefix: const Icon(FLucideIcons.play),
                    semanticsLabel: resumeLabel,
                    child: Text(
                      resumeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (summary.watchedCount > 0) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: FButton(
                      variant: .outline,
                      onPress: summary.watchedCount == 0
                          ? null
                          : onCleanWatched,
                      prefix: const Icon(FLucideIcons.brushCleaning),
                      child: Text(
                        cleanLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeSearchField extends HookWidget {
  const _EpisodeSearchField({
    required this.onChanged,
    this.isPageMedia = false,
  });

  final ValueChanged<String> onChanged;

  /// Manga/novel series search by chapter; video/anime by episode. The hint
  /// must track the media type or a video series reads "chapter #".
  final bool isPageMedia;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    return searchField(
      controller: controller,
      hint:
          (isPageMedia
                  ? 'download.search_chapters'
                  : 'download.search_episodes')
              .i18n,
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
    required this.selectedBytes,
    required this.armed,
    required this.onSelectAll,
    required this.onRemove,
  });

  final bool allSelected;
  final int selectedCount;

  /// Bytes the selection frees -- the armed confirm names them.
  final int selectedBytes;

  /// The two-step confirm's second step: the button reads "Confirm (N)"
  /// and one more tap performs the removal.
  final bool armed;
  final VoidCallback onSelectAll;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // The bar is stacked OVER the scaffold, outside the subtree that
    // provides the theme's text style, so it supplies its own — without it
    // the labels fall back to Flutter's yellow-underlined error style.
    return DefaultTextStyle(
      style: context.theme.typography.body.sm.copyWith(
        color: colors.foreground,
      ),
      child: _bar(context, colors),
    );
  }

  Widget _bar(BuildContext context, FColors colors) {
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
              mainAxisSize: .min,
              onPress: onSelectAll,
              child: Text(
                allSelected
                    ? 'common.deselect_all'.i18n
                    : 'common.select_all'.i18n,
              ),
            ),
            const SizedBox(width: 12),
            // The count lives in the header and on the button itself, so
            // the bar's middle is just room between the two actions.
            const Spacer(),
            FButton(
              variant: .destructive,
              mainAxisSize: .min,
              prefix: const Icon(FLucideIcons.trash2),
              onPress: selectedCount == 0 ? null : onRemove,
              child: Text(
                armed
                    ? 'download.delete_count_size'.i18n.fill({
                        'count': '$selectedCount',
                        'size': formatBytes(selectedBytes),
                      })
                    : 'download.remove_count'.i18n.fill({
                        'count': '$selectedCount',
                      }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
