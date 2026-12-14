import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/views/downloads_hub_view.dart';
import 'package:miru_alpha/ui/features/download/widget/download_prefs_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The downloads hub, wired to the live download state.
///
/// One host for both layouts: the hub's own view takes a model and renders
/// the same sections everywhere, so the desktop and the mobile page are the
/// same screen at different widths.
///
/// The batch ids the adapter produces are `package|series`, which is what the
/// callbacks below match back onto the active task list.
/// The distinct failure reasons, most common first.
///
/// The backend's error text is free-form ("Link expired", "Rate limited",
/// "write error: ..."), so the list is capped and the raw text is kept
/// short: this line has to fit beside the "Retry all" button, and a long
/// technical message would push the button off the card.
List<String> _failureCauses(Iterable<proto.DownloadProgress> failed) {
  final counts = <String, int>{};
  for (final task in failed) {
    final reason = task.error.trim();
    if (reason.isEmpty) continue;
    // A long message is summarised: the detail belongs on the row, not on
    // the summary line.
    final short = reason.length <= 28 ? reason : '${reason.substring(0, 27)}…';
    counts.update(short, (n) => n + 1, ifAbsent: () => 1);
  }
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return sorted.take(2).map((e) => e.key).toList();
}

class DownloadsHubHost extends ConsumerWidget {
  const DownloadsHubHost({super.key});

  /// Cancels every task of [batch], stashing their specs in the notifier so
  /// the view's undo toast can re-queue them with the same request.
  void _removeBatch(
    BuildContext context,
    DownloadState state,
    DownloadNotifier notifier,
    DownloadQueueBatch batch,
  ) {
    final tasks = tasksForBatch(state.active, batch.id);
    notifier.stashRemovedBatch(batch.id, tasks);
    for (final task in tasks) {
      notifier.sendAction(
        context,
        '${task.taskId}',
        proto.DownloadAction.CANCEL,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloadAsync = ref.watch(downloadProvider);
    final sizes = ref.watch(downloadSizesProvider).value;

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
          extensionNames: sizes?.extensionNames ?? const {},
        );
        // "Up Next" is what is going to START. A failed batch is not
        // going to start — it is waiting for a retry — and the attention
        // banner above already accounts for it. Showing it in both places
        // made a section labelled "N queued" contain items that were not
        // queued at all.
        final upNext = batches.where((b) => b.issues == 0).toList();
        final queuedUnits = upNext.fold<int>(
          0,
          (sum, b) => sum + b.queuedCount,
        );
        // The hub's queue numbers count the rows the task list carries: the
        // backend owns the concurrency and every queued episode is already a
        // live task, so there is no second, hidden queue to add.
        final globalQueued = queuedUnits;
        // Episodes still owed by the batches Up Next deliberately excludes
        // (their failures are the banner's subject); without this the hub
        // shows no row for work the pipeline will still run.
        final attentionQueued = batches
            .where((b) => b.issues > 0)
            .fold<int>(0, (sum, b) => sum + b.queuedCount);
        final failedCount = state.active
            .where((t) => t.status == proto.DownloadStatus.FAILED)
            .length;
        final storage = state.storageStats;
        // Built once: the same list feeds the section and its count, and the
        // adapter's grouping is not free.
        final library = libraryFromCompleted(
          state.history,
          entrySizes: sizes?.byGroup ?? const {},
          covers: sizes?.covers ?? const {},
          extensionNames: sizes?.extensionNames ?? const {},
        );
        // Cap: the Downloading section holds at most `maxConcurrent`
        // cards — running work first, then paused by order. Paused
        // overflow becomes rows in Up Next (paused, resumable there)
        // instead of inflating the section past its capacity.
        final slotPlan = downloadingWithinCap(
          slotsFromActive(
            state.active,
            rates: state.rates,
            extensionNames: sizes?.extensionNames ?? const {},
            history: state.history,
            covers: sizes?.covers ?? const {},
          ),
          notifier.maxConcurrent,
        );
        final overflowIds = slotPlan.overflow.map((s) => s.batchId).toSet();
        final overflowBatches = heldBatchesFromActive(
          state.active,
          extensionNames: sizes?.extensionNames ?? const {},
        ).where((b) => overflowIds.contains(b.id)).toList();
        // The overflow (paused work past the cap) joins Up Next as paused
        // rows. The QUEUE ORDER is the task order the user made: without
        // this re-order the visible list is rebuilt from a category merge
        // (waiting first, held after) and any drag that crossed that
        // boundary snapped straight back.
        final queue = orderedByTask([
          ...upNext,
          ...overflowBatches,
        ], state.active);
        final model = DownloadsHubModel(
          slots: slotPlan.shown,
          queue: queue,
          queueTotalCount: globalQueued,
          recentOffline: library,
          // The count beside "Recent Offline" counts SERIES, not finished
          // episodes: the library it opens says "3 series", and a hub
          // that said "5 saved" read as a contradiction once the user got
          // there. The rows themselves still carry their own episode
          // counts ("3 episodes · 1.2 GB").
          libraryTotalCount: library.length,
          guardrailSummary: guardrailSummaryFor(
            globalQueued,
            waitingForNetwork: state.waitingForNetwork,
          ),
          waitingForNetwork: state.waitingForNetwork,
          freeSpaceText: storage == null
              ? '—'
              : guardrailBudgetFor(storage.totalBytes.toInt()),
          attentionCount: failedCount,
          attentionSubtitle: failedCount == 1
              ? 'download.attention_subtitle'.i18n
              : 'download.attention_subtitle_plural'.i18n.fill({
                  'count': '$failedCount',
                }),
          // WHY they failed, taken from the backend's own error text.
          //
          // The subtitle used to hard-code "expired sources and rate
          // limits" — a guess. The backend already carries the real reason
          // on each failed task (`Link expired`, `Rate limited`, a network
          // error), so the banner now says what actually went wrong instead
          // of one fixed sentence that is right only sometimes.
          attentionCauses: _failureCauses(
            state.active.where((t) => t.status == proto.DownloadStatus.FAILED),
          ),
          // WHICH downloads failed, so the banner answers the question where
          // it is asked instead of sending the user hunting through the
          // queue for it.
          //
          // The names are DISTINCT: three failed episodes of one series are
          // one thing that needs attention, not three, and repeating the
          // name would push the other failing series out of the line.
          attentionTitles: {
            for (final task in state.active)
              if (task.status == proto.DownloadStatus.FAILED)
                seriesTitleOf(task.title, package: task.package, key: task.key),
          }.toList(),
          attentionQueuedCount: attentionQueued,
          maxSlots: notifier.maxConcurrent,
        );

        List<proto.DownloadProgress> tasksOfBatch(String batchId) =>
            tasksForBatch(state.active, batchId);

        Future<void> openPreferences() async {
          await showDownloadPrefsSheet(
            context,
            maxConcurrent: notifier.maxConcurrent,
            // The sheet's Confirm lands here: the SAME write the settings
            // page performs, so both surfaces read one persisted value and
            // the backend's cap changes with it.
            onConcurrentChanged: (cap) => notifier.setMaxConcurrent(cap),
          );
        }

        return DownloadsHubView(
          model: model,
          onFilterChanged: (_) {},
          onOpenQueue: ([batchId]) => batchId == null
              ? context.push('/home/download/queue')
              : context.push('/home/download/queue?batch=$batchId'),
          onOpenAttention: () =>
              context.push('/home/download/queue?tab=attention'),
          onOpenLibrary: () => context.push('/home/download/library'),
          onOpenEntry: (entry) => _openSeries(context, entry),
          onRetryAll: () {
            // A FAILED unit gets a FRESH task, not a RESUME.
            //
            // The backend's resume re-queues the task with the URL it
            // already has, so a task whose link expired fails again with
            // the same dead link — "Retry all" would just re-fail. A fresh
            // Download request re-resolves the source, which is what
            // actually recovers an expired link.
            for (final task in state.active) {
              if (task.status == proto.DownloadStatus.FAILED) {
                notifier.retryFailedTask(task);
              }
            }
          },
          onPauseAll: () {
            final anyRunning = model.slots.any((s) => !s.paused);
            for (final slot in model.slots) {
              // One card represents a SERIES; the action must reach every
              // task of that series (siblings of the running unit included),
              // not only the one task whose id the card carries. A resumed
              // card otherwise started one episode and left the rest parked.
              for (final task in tasksOfBatch(slot.batchId)) {
                notifier.sendAction(
                  context,
                  '${task.taskId}',
                  anyRunning
                      ? proto.DownloadAction.PAUSE
                      : proto.DownloadAction.RESUME,
                );
              }
            }
          },
          onToggleSlot: (slot) {
            // The card's pause button acts on the WHOLE series the card
            // speaks for: pausing only the visible episode left the
            // siblings queued behind it to start the moment the scheduler
            // saw a free slot, so the pause looked like it did nothing.
            // The card's batchId is the entry key the adapter grouped by,
            // so the fan-out reaches every task of the entry.
            final tasks = tasksOfBatch(slot.batchId);
            for (final task in tasks) {
              notifier.sendAction(
                context,
                '${task.taskId}',
                slot.paused
                    ? proto.DownloadAction.RESUME
                    : proto.DownloadAction.PAUSE,
              );
            }
          },
          onToggleBatch: (batch) {
            // The Up Next row's play/pause acts on the WHOLE batch (the same
            // fan-out rule the batch card follows): a paused series resumes
            // all its episodes from the row, and a queued one pauses all —
            // the row speaks for the series, so its action reaches every
            // task the batch groups.
            final tasks = tasksOfBatch(batch.id);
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
          // "Queue as #1 Next": the batch moves to the FRONT of the order
          // and starts when a slot frees up on its own. No resume here —
          // a resume would start it NOW, which is the swap's action.
          onQueueBatch: (batch) {
            final promotedIds = tasksOfBatch(batch.id)
                .map((t) => t.taskId)
                .toList();
            notifier.reorderActive(
              DownloadNotifier.backendOrderAfterStart(
                full: state.active,
                promotedIds: promotedIds,
              ),
            );
          },
          onCancelSlot: (slot) {
            // The batch's entry key, NOT a recomposed `package|title`:
            // the adapter groups by package|detailUrl, so a title-shaped
            // key matches nothing and the cancel would drop no task.
            for (final task in tasksOfBatch(slot.batchId)) {
              notifier.sendAction(
                context,
                '${task.taskId}',
                proto.DownloadAction.CANCEL,
              );
            }
          },
          onStartBatch: (batch, {String? displaceBatchId}) {
            // Start the waiting batch the Up Next row named. When
            // [displaceBatchId] names a running occupant, that occupant is
            // paused first (its whole series — the same fan-out rule) and
            // the promoted batch takes the SLOT it occupied — the Up Next
            // section keeps its order.
            //
            // The old behaviour hoisted the promoted batch to the front of
            // the global order, which shuffled the section on every start
            // (the series the user left at position 3 jumped to position 1).
            final displacedIds = displaceBatchId == null
                ? const <int>[]
                : tasksOfBatch(displaceBatchId).map((t) => t.taskId).toList();
            if (displaceBatchId != null) {
              // The occupant may be RUNNING or HELD (paused). A running
              // one is stopped so its slot frees up; a held one is
              // already stopped — it just needs to give the slot's
              // identity to the batch the user picked, which the backend
              // order below does.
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
            final promotedIds = tasksOfBatch(batch.id)
                .map((t) => t.taskId)
                .toList();
            // The BACKEND order: the promoted batch leads it, so the slot
            // the user freed goes to the batch they picked. The VISIBLE
            // order is a separate list — the Up Next section keeps the
            // order the user sees.
            notifier.reorderActive(
              DownloadNotifier.backendOrderAfterStart(
                full: state.active,
                promotedIds: promotedIds,
                displacedIds: displacedIds,
              ),
            );
            // The reorder alone does NOT start the batch: the backend
            // scheduler only promotes a QUEUED task when a slot frees up,
            // and a reorder just re-prioritises. Without the resume the
            // freed slot went to the OLDEST queued task (the one the user
            // did NOT pick) — the press started the wrong download.
            //
            // The resume goes to the chosen batch's tasks ONLY, and the
            // backend's per-entry rule (one detail entry at a time) keeps
            // the batch's episodes behind each other.
            //
            // Both waiting states count: QUEUED (waiting for a slot) and
            // PAUSED (held work that overflowed the Downloading cap) —
            // a paused row's play is a resume too.
            for (final task in tasksOfBatch(batch.id)) {
              if (task.status == proto.DownloadStatus.QUEUED ||
                  task.status == proto.DownloadStatus.PAUSED) {
                notifier.sendAction(
                  context,
                  '${task.taskId}',
                  proto.DownloadAction.RESUME,
                );
              }
            }
          },
          // The undo path for a cancelled slot: re-queue the very task that
          // was cancelled, so the bytes already fetched are not lost.
          onRestoreSlot: (slot) {
            final match = state.active.where((t) => '${t.taskId}' == slot.id);
            if (match.isEmpty) return;
            notifier.stashRemovedBatch('slot:${slot.id}', match.toList());
            notifier.restoreRemovedBatch('slot:${slot.id}');
          },
          onReorderQueue: (oldIndex, newIndex) {
            // The reorder is at the BATCH level: the list's children are
            // batches, so the framework's indices are batch indices. The
            // old code treated them as TASK indices, which moved the wrong
            // rows — the dropped batch snapped back to where it started.
            //
            // The batches are moved in the visible list, then flattened to
            // their tasks, and the splice writes them back into the full
            // task order at the visible positions (the same shape the Full
            // Queue's drag uses).
            final batchIds = [for (final b in model.queue) b.id];
            final moved = batchIds.removeAt(oldIndex);
            batchIds.insert(newIndex, moved);
            final filtered = [for (final id in batchIds) ...tasksOfBatch(id)];
            notifier.reorderActive(
              DownloadNotifier.globalOrderFromFiltered(
                full: state.active,
                filtered: filtered,
              ),
            );
          },
          // Freeze stream updates for the duration of the drag: a progress
          // tick rebuilding the list mid-gesture cancels it outright (the
          // user's drop vanished, which reads as "the drag doesn't work").
          onReorderStart: () => notifier.setDragging(true),
          onReorderEnd: () => notifier.setDragging(false),
          onRemoveBatch: (batch) =>
              _removeBatch(context, state, notifier, batch),
          onRestoreBatch: (batch) => notifier.restoreRemovedBatch(batch.id),
          // The header's sliders button opens the PREFERENCES SHEET first;
          // the sheet's rows tap through to the same settings section the
          // button used to jump straight to, so the sheet is a preview
          // surface rather than a second control plane.
          onOpenPreferences: openPreferences,
          // The empty state's one action: the extensions tab is where a
          // download is actually started, so it is the only honest way
          // forward from a downloads area that has nothing in it.
          //
          // `go` (not `push`): the extensions tab is a SIBLING of the
          // downloads area, so the user goes to it rather than pushing a
          // screen on top of this one.
          onBrowseExtensions: () => GoRouter.of(context).go('/extension'),
        );
      },
    );
  }

  static void _openSeries(BuildContext context, DownloadLibraryEntry entry) {
    final parts = entry.id.split('|');
    if (parts.length != 2) return;
    context.push(
      Uri(
        path: '/home/download/library/series',
        queryParameters: {
          'package': parts.first,
          'detailUrl': parts.last,
          'title': entry.title,
        },
      ).toString(),
    );
  }
}
