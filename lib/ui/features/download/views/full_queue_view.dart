import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/download_batch_card.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Status facet the Full Queue tabs filter on.
enum QueueTab { all, queued, attention }

/// Every queued unit across every batch — the drill-down behind the hub's
/// Up Next preview, grouped by series so 100+ episodes stay navigable.
///
/// Pure presentation: mutations leave through callbacks.
class FullQueueView extends HookConsumerWidget {
  const FullQueueView({
    super.key,
    required this.batches,
    required this.onToggleExpanded,
    required this.onMoveTop,
    required this.onTogglePaused,
    required this.onRetryBatch,
    required this.onRemoveBatches,
    required this.onRestoreBatches,
    required this.onSwitchSource,
    required this.onRemoveSample,
    required this.onRestoreSamples,
    required this.onRetryAll,
    this.initialTab = QueueTab.all,
  });

  final List<DownloadQueueBatch> batches;

  /// e.g. `Wi-Fi only · ~28.4 GB queued`.
  final ValueChanged<String> onToggleExpanded;
  final ValueChanged<String> onMoveTop;
  final ValueChanged<String> onTogglePaused;

  /// Re-queue every failed unit in a batch.
  final ValueChanged<String> onRetryBatch;

  /// Batch-level removals (select mode), with undo.
  final ValueChanged<List<String>> onRemoveBatches;
  final ValueChanged<List<DownloadQueueBatch>> onRestoreBatches;

  /// Sample-level: switch a failed unit to another extension, or drop it.
  final void Function(String batchId, DownloadQueueSample sample)
  onSwitchSource;
  final void Function(String batchId, DownloadQueueSample sample)
  onRemoveSample;
  final void Function(List<({String batchId, DownloadQueueSample sample})>)
  onRestoreSamples;
  final VoidCallback onRetryAll;

  /// The tab the screen opens on.
  ///
  /// The hub's attention banner deep-links here with
  /// `QueueTab.attention`, so the user lands on the failed downloads the
  /// banner is talking about instead of on the queue's default "All" tab
  /// and having to find them.
  final QueueTab initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = useState(initialTab);
    final query = useState('');
    final selectMode = useState(false);
    final selected = useState(<String>{});
    // The expanded batches are the VIEW's own state, not the adapter's: the
    // batch list is rebuilt from the active tasks on every provider tick, so
    // an expanded flag carried on the model would collapse the batch the
    // user is reading the moment a progress update lands.
    //
    // It is SEEDED from the batches' own `expanded` flags, so a caller that
    // ships a batch already open (the first render of a restored queue, a
    // test fixture) shows it open. The seed only applies once: the view's
    // own state takes over from the first tap.
    final expanded = useState(<String>{
      for (final b in batches)
        if (b.expanded) b.id,
    });

    final total = batches.fold<int>(0, (sum, b) => sum + b.count);
    final queued = batches.fold<int>(0, (sum, b) => sum + b.queuedCount);
    final attention = batches.fold<int>(0, (sum, b) => sum + b.issues);

    List<DownloadQueueBatch> visible = batches.where((b) {
      final tabOk = switch (tab.value) {
        QueueTab.attention => b.issues > 0,
        QueueTab.queued => b.queuedCount > 0,
        QueueTab.all => true,
      };
      final q = query.value.trim().toLowerCase();
      final queryOk =
          q.isEmpty ||
          b.title.toLowerCase().contains(q) ||
          b.extLabel.toLowerCase().contains(q) ||
          b.samples.any(
            (s) =>
                s.unit.toLowerCase().contains(q) ||
                s.extLabel.toLowerCase().contains(q),
          );
      return tabOk && queryOk;
    }).toList();

    // The card reads `batch.expanded`, so the flag is stamped onto the copy
    // the card sees — the batch model itself stays the adapter's.
    visible = [
      for (final b in visible)
        b.copyWith(expanded: expanded.value.contains(b.id)),
    ];

    void removeSelected() {
      final removed = visible
          .where((b) => selected.value.contains(b.id))
          .toList(growable: false);
      onRemoveBatches(removed.map((b) => b.id).toList());
      showUndoToast(
        title: 'download.undo_removed_batches'.i18n.fill({
          'count': '${removed.length}',
        }),
        icon: FLucideIcons.trash2,
        onUndo: () => onRestoreBatches(removed),
      );
      selected.value = <String>{};
      selectMode.value = false;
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
                title: 'download.full_queue'.i18n,
                count: '$total',
                trailing: FButton(
                  // "Select" is a MODE TOGGLE, not an action on the
                  // downloads. An outlined box made it the heaviest
                  // thing in the title bar and put it in competition with
                  // the page title; a ghost button keeps it tappable and
                  // leaves the title the loudest thing in the row.
                  variant: .ghost,
                  size: .sm,
                  mainAxisSize: .min,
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
                // The app's shared chip rail — the Favorites tab's own
                // shape: scrolling pills, a divider, then a pinned action.
                child: AppChipRail(
                  children: [
                    for (final entry in [
                      (QueueTab.all, 'download.tab_all', total),
                      (QueueTab.queued, 'download.tab_queued', queued),
                      (QueueTab.attention, 'download.tab_attention', attention),
                    ])
                      AppFilterPill(
                        label: entry.$2.i18n.fill({'count': '${entry.$3}'}),
                        selected: tab.value == entry.$1,
                        onTap: () => tab.value = entry.$1,
                      ),
                  ],
                ),
              ),
            ),
            // NO storage strip here.
            //
            // The queue is reached only by pushing it from the hub, and the
            // hub shows the same "Wi-Fi only · N queued / N GB in use"
            // readout one screen up. Repeating it pushed the first queue
            // row below the fold for information the user had just read.
            //
            // The space goes to the tabs instead.
            if (tab.value == QueueTab.attention && attention > 1)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: _AttentionRetryBar(onRetryAll: onRetryAll),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Column(
                  children: [
                    if (visible.isEmpty)
                      _QueueEmptyNotice()
                    else
                      for (var i = 0; i < visible.length; i++) ...[
                        DownloadBatchCard(
                          index: i,
                          batch: visible[i],
                          selectMode: selectMode.value,
                          selected: selected.value.contains(visible[i].id),
                          onToggleExpanded: () {
                            final next = {...expanded.value};
                            if (!next.remove(visible[i].id)) {
                              next.add(visible[i].id);
                            }
                            expanded.value = next;
                            onToggleExpanded(visible[i].id);
                          },
                          onToggleSelected: () {
                            final next = {...selected.value};
                            if (!next.remove(visible[i].id)) {
                              next.add(visible[i].id);
                            }
                            selected.value = next;
                          },
                          onMoveTop: () => onMoveTop(visible[i].id),
                          onTogglePaused: () => onTogglePaused(visible[i].id),
                          onRetryBatch: () => onRetryBatch(visible[i].id),
                          onRemoveBatch: () {
                            final batch = visible[i];
                            onRemoveBatches([batch.id]);
                            showUndoToast(
                              title: 'download.undo_removed_batches'.i18n.fill({
                                'count': '1',
                              }),
                              icon: FLucideIcons.trash2,
                              onUndo: () => onRestoreBatches([batch]),
                            );
                          },
                          onSwitchSource: (sample) =>
                              onSwitchSource(visible[i].id, sample),
                          onRemoveSample: (sample) {
                            final batchId = visible[i].id;
                            onRemoveSample(batchId, sample);
                            showUndoToast(
                              title: 'download.undo_removed_sample'.i18n,
                              icon: FLucideIcons.trash2,
                              onUndo: () => onRestoreSamples([
                                (batchId: batchId, sample: sample),
                              ]),
                            );
                          },
                        ),
                        if (i != visible.length - 1) const SizedBox(height: 8),
                      ],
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
            child: _BatchActionBar(
              allSelected:
                  visible.isNotEmpty &&
                  visible.every((b) => selected.value.contains(b.id)),
              selectedCount: selected.value.length,
              onSelectAll: () {
                final allSelected =
                    visible.isNotEmpty &&
                    visible.every((b) => selected.value.contains(b.id));
                selected.value = allSelected
                    ? <String>{}
                    : {for (final b in visible) b.id};
              },
              onRemove: removeSelected,
            ),
          ),
      ],
    );
  }
}

class _AttentionRetryBar extends StatelessWidget {
  const _AttentionRetryBar({required this.onRetryAll});

  final VoidCallback onRetryAll;

  @override
  Widget build(BuildContext context) {
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'download.retry_hint'.i18n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.xs2.copyWith(
                  color: context.theme.colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FButton(
              // "Retry all" is a RECOVERY action over the failures, not
              // the screen's primary goal. An outlined box said "primary";
              // the secondary variant says "this is the way to fix the
              // problem" without claiming the page.
              variant: .secondary,
              size: .sm,
              onPress: onRetryAll,
              child: Text('download.retry_all'.i18n),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueEmptyNotice extends StatelessWidget {
  const _QueueEmptyNotice();

  @override
  Widget build(BuildContext context) {
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Column(
          children: [
            Text(
              'download.queue_empty_title'.i18n,
              style: context.theme.typography.body.xs2,
            ),
            const SizedBox(height: 4),
            Text(
              'download.queue_empty_hint'.i18n,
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

class _BatchActionBar extends StatelessWidget {
  const _BatchActionBar({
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
              // A mode control like the header's "Select", so it carries
              // the same ghost weight. The bar's real action is "Remove",
              // and that one is the destructive button it already is.
              variant: .ghost,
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
