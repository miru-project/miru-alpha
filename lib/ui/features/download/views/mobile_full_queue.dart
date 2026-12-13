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

/// The mobile Full Queue screen, wired to the live download state.
///
/// The batch list is rebuilt from the active tasks on every provider tick,
/// so expand state is intentionally local to the view — a progress update
/// must not collapse the batch the user is reading.
class MobileFullQueue extends ConsumerWidget {
  const MobileFullQueue({super.key, this.initialTab = QueueTab.all});

  /// The tab the screen opens on, read from the route's query parameter so
  /// the hub's attention banner can deep-link to the failed downloads.
  final QueueTab initialTab;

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
        final batches = batchesFromActive(
          state.active,
          extensionNames:
              ref.watch(downloadSizesProvider).value?.extensionNames ??
              const {},
        );

        // The shared adapter helper (keyed by package|detailUrl — the key
        // the batches were grouped by): a recomposed package|series
        // matches nothing and the action silently drops no task.
        List<proto.DownloadProgress> tasksOfBatch(String batchId) =>
            tasksForBatch(state.active, batchId);

        return FullQueueView(
          batches: batches,
          initialTab: initialTab,

          onToggleExpanded: (_) {},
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
          onRestoreSamples: (restored) {
            for (final entry in restored) {
              notifier.restoreRemovedBatch('task:${entry.sample.id}');
            }
          },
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
          // The drag reorder: the view hands over the visible batch ids in
          // their new order; the helper splices that order back into the
          // full task order so the hidden tail keeps its place.
          onReorderBatches: (orderedIds) {
            final filtered = [for (final id in orderedIds) ...tasksOfBatch(id)];
            notifier.reorderActive(
              DownloadNotifier.globalOrderFromFiltered(
                full: state.active,
                filtered: filtered,
              ),
            );
          },
          // Start the waiting batches: their tasks move to the front of the
          // order and the scheduler hands them the free slots. A displaced
          // occupant is paused first (its whole series).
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
            final promotedIds = [for (final id in ids) ...tasksOfBatch(id)]
                .map((t) => t.taskId)
                .toSet();
            final rest = [
              for (final t in state.active)
                if (!promotedIds.contains(t.taskId)) t.taskId,
            ];
            notifier.reorderActive([...promotedIds, ...rest]);
          },
        );
      },
    );
  }
}
