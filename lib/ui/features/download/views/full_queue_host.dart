import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/views/full_queue_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

/// The Full Queue screen, wired to the live download state.
///
/// The batch list is rebuilt from the active tasks on every provider tick,
/// so expand state is intentionally local to the view — a progress update
/// must not collapse the batch the user is reading.
class FullQueueHost extends ConsumerWidget {
  const FullQueueHost({
    super.key,
    this.initialTab = QueueTab.all,
    this.initialScrollTo,
  });

  /// The tab the screen opens on, read from the route's query parameter so
  /// the hub's attention banner can deep-link to the failed downloads.
  final QueueTab initialTab;

  /// The batch the queue should open positioned at (read from the route's
  /// `scrollTo` query parameter) — the hub's slot-card backlog figure
  /// deep-links here with its own batch id, so "12 queued" lands the user on
  /// the batch they were looking at instead of at the top of the list.
  final String? initialScrollTo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloadAsync = ref.watch(downloadProvider);

    return downloadAsync.when(
      loading: () => const Center(child: FCircularProgress()),
      error: (error, _) => Center(
        child: Text(
          'download.error_loading_downloads'.i18n,
          style: context.theme.typography.body.sm,
        ),
      ),
      data: (state) {
        final notifier = ref.read(downloadProvider.notifier);
        final sizes = ref.watch(downloadSizesProvider).value;
        final extensionNames = sizes?.extensionNames ?? const {};
        final covers = sizes?.covers ?? const {};
        // The queue shows the running batches too — the design's slot
        // badges and the per-slot pause/play controls only exist if the
        // list carries the slots. Waiting batches follow behind them.
        // The running batches first, the waiting ones behind them, and
        // the HELD ones last: the screen lists everything, so a paused
        // entry shows here as a paused batch (its pause state and its
        // resume control) instead of vanishing from every screen except
        // the hub.
        final merged = mergeSlottedBatches(
          runningBatchesFromActive(
            state.active,
            extensionNames: extensionNames,
            rates: state.rates,
          ),
          [
            ...batchesFromActive(state.active, extensionNames: extensionNames),
            ...heldBatchesFromActive(
              state.active,
              extensionNames: extensionNames,
            ),
          ],
        );
        // The cover map is keyed `package|detailUrl` — the same key the
        // batch id is — so each batch finds its poster in O(1).
        final batches = [
          for (final batch in merged)
            batch.coverUrl.isEmpty && (covers[batch.id] ?? '').isNotEmpty
                ? batch.copyWith(coverUrl: covers[batch.id])
                : batch,
        ];

        List<proto.DownloadProgress> tasksOfBatch(String batchId) =>
            tasksForBatch(state.active, batchId);

        // The guardrail strip reads the policy and the hold from this
        // build; the settings store has no listeners, so a policy flip in
        // the settings page must re-run this build — the write-revision
        // counter is that notification.
        ref.watch(settingsRevisionProvider);

        return FullQueueView(
          batches: batches,
          initialTab: initialTab,
          initialScrollTo: initialScrollTo,
          // The same readouts the hub's guardrail strip shows, repeated one
          // screen deeper: the user is about to commit the whole queue here,
          // so the constraint it acts under travels with it.
          guardrailSummary: guardrailSummaryFor(
            batches.fold<int>(0, (sum, b) => sum + b.queuedCount),
            waitingForNetwork: state.waitingForNetwork,
          ),
          freeSpaceText: state.storageStats == null
              ? null
              : guardrailBudgetFor(state.storageStats!.totalBytes.toInt()),
          // The design's `~X needed` half of the strip's trailing readout:
          // the queue's own byte estimate, so the overnight figure sits
          // beside the free budget exactly as the mock draws it.
          guardrailNeededText: state.storageStats == null
              ? null
              : () {
                  final needed = batches.fold<int>(
                    0,
                    (sum, b) => sum + b.sizeBytes,
                  );
                  if (needed <= 0) return null;
                  return guardrailNeededFor(needed);
                }(),

          onToggleExpanded: (_) {},
          // The drag reorder: the view hands over the visible batch ids
          // in their new order (its own filter decides what is visible,
          // which the provider cannot see), and the pairs flatten to
          // tasks here. The splice writes the new order back into the
          // full task order at the visible positions — the hidden tail
          // of the queue keeps its place.
          onReorderBatches: (orderedIds) {
            final filtered = [for (final id in orderedIds) ...tasksOfBatch(id)];
            notifier.reorderActive(
              DownloadNotifier.globalOrderFromFiltered(
                full: state.active,
                filtered: filtered,
              ),
            );
          },
          // Freeze stream updates for the duration of the drag: a progress
          // tick rebuilding the list mid-gesture cancels it outright (the
          // drop vanished, which reads as "the drag doesn't work").
          onReorderStart: () => notifier.setDragging(true),
          onReorderEnd: () => notifier.setDragging(false),
          onMoveTop: (batchId) {
            final topIds = tasksOfBatch(batchId).map((t) => t.taskId);
            final rest = state.active
                .where((t) => !topIds.contains(t.taskId))
                .map((t) => t.taskId);
            notifier.reorderActive([...topIds, ...rest]);
          },
          onTogglePaused: (batchId) {
            final tasks = tasksOfBatch(batchId);
            final anyRunning = tasks.any(
              (t) =>
                  t.status == proto.DownloadStatus.DOWNLOADING ||
                  t.status == proto.DownloadStatus.CONVERTING,
            );
            for (final task in tasks) {
              notifier.sendAction(
                context,
                '${task.taskId}',
                anyRunning
                    ? proto.DownloadAction.PAUSE
                    : proto.DownloadAction.RESUME,
              );
            }
          },
          // Starting a waiting batch means putting its tasks at the front
          // of the queue — the backend's scheduler picks the highest
          // priority task for a free slot. When the user chose a slot to
          // swap out of the sheet, the occupant's running tasks are
          // PAUSED first so the scheduler hands the slot to the promoted
          // batch; the occupant keeps its place behind the promoted one in
          // priority order, so it resumes when a slot frees.
          onStartBatches: (ids, {String? displaceBatchId}) {
            if (displaceBatchId != null) {
              for (final task in tasksOfBatch(displaceBatchId)) {
                if (task.status == proto.DownloadStatus.DOWNLOADING ||
                    task.status == proto.DownloadStatus.CONVERTING) {
                  notifier.sendAction(
                    context,
                    '${task.taskId}',
                    proto.DownloadAction.PAUSE,
                  );
                }
              }
            }
            final promoted = [for (final id in ids) ...tasksOfBatch(id)];
            final promotedIds = promoted.map((t) => t.taskId).toSet();
            final rest = [
              for (final t in state.active)
                if (!promotedIds.contains(t.taskId)) t.taskId,
            ];
            notifier.reorderActive([...promotedIds, ...rest]);
          },
          onRetryBatch: (batchId) {
            // Only the FAILED units are re-queued. Resuming the healthy
            // ones too would restart a download the user did not ask to
            // restart.
            //
            // A FAILED unit gets a FRESH task, not a RESUME: the backend's
            // resume re-queues the task with the URL it already has, and a
            // task whose link expired fails again with the same dead link.
            // A fresh Download request re-resolves the source.
            for (final task in tasksOfBatch(batchId)) {
              if (task.status == proto.DownloadStatus.FAILED) {
                notifier.retryFailedTask(task);
              }
            }
          },
          onRemoveBatches: (ids) {
            for (final id in ids) {
              final tasks = tasksOfBatch(id);
              notifier.stashRemovedBatch(id, tasks);
              for (final task in tasks) {
                notifier.sendAction(
                  context,
                  '${task.taskId}',
                  proto.DownloadAction.CANCEL,
                );
              }
            }
          },
          onRestoreBatches: (removed) {
            for (final batch in removed) {
              notifier.restoreRemovedBatch(batch.id);
            }
          },
          onSwitchSource: (batchId, sample) {
            // The backend re-downloads a task from the same watch URL, so a
            // mirror switch needs the sheet flow — not wired yet.
            showSimpleToast('download.switch_source_soon'.i18n);
          },
          onRemoveSample: (batchId, sample) {
            final task = tasksOfBatch(batchId).firstWhere(
              (t) => '${t.taskId}' == sample.id,
              orElse: () => tasksOfBatch(batchId).first,
            );
            notifier.stashRemovedBatch('task:${task.taskId}', [task]);
            notifier.sendAction(
              context,
              '${task.taskId}',
              proto.DownloadAction.CANCEL,
            );
          },
          // The NEW design's per-row affordances, mapped to what the
          // backend can actually do today:
          //
          // [First] promotes one unit's task to the front of the queue —
          // the same reorder primitive the batch-level move-to-top uses.
          onPrioritizeSample: (batchId, sample) {
            final task = tasksOfBatch(batchId).firstWhere(
              (t) => '${t.taskId}' == sample.id,
              orElse: () => tasksOfBatch(batchId).first,
            );
            final rest = state.active
                .where((t) => t.taskId != task.taskId)
                .map((t) => t.taskId);
            notifier.reorderActive([task.taskId, ...rest]);
          },
          // [Refresh link] is the per-unit form of the failed-batch retry:
          // a fresh Download request re-resolves the expired URL.
          onRefreshSample: (batchId, sample) {
            final task = tasksOfBatch(batchId).firstWhere(
              (t) => '${t.taskId}' == sample.id,
              orElse: () => tasksOfBatch(batchId).first,
            );
            if (task.status == proto.DownloadStatus.FAILED) {
              notifier.retryFailedTask(task);
            }
          },
          // [Cancel] stops one running unit — the CANCEL action the
          // remove flow already sends, minus the remove-stash.
          onCancelSample: (batchId, sample) {
            final task = tasksOfBatch(batchId).firstWhere(
              (t) => '${t.taskId}' == sample.id,
              orElse: () => tasksOfBatch(batchId).first,
            );
            notifier.sendAction(
              context,
              '${task.taskId}',
              proto.DownloadAction.CANCEL,
            );
          },
          onRestoreSamples: (restored) {
            for (final entry in restored) {
              notifier.restoreRemovedBatch('task:${entry.sample.id}');
            }
          },
          slotCapacity: notifier.maxConcurrent,
          onRetryAll: () {
            for (final task in state.active) {
              if (task.status == proto.DownloadStatus.FAILED) {
                notifier.sendAction(
                  context,
                  '${task.taskId}',
                  proto.DownloadAction.RESUME,
                );
              }
            }
          },
        );
      },
    );
  }
}
