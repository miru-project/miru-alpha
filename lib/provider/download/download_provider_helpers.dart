/// The pure helpers of the download provider: the ones that need no state,
/// no network and no widget context.
///
/// They live beside the provider rather than inside it so the notifier holds
/// only the stateful half — the stream, the poll and the gRPC calls — and
/// these stay readable and testable on their own.
library;

import 'dart:io';

import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/network/network_type.dart';

/// Whether the task is still in a pending/active state (not terminal).
extension DownloadStatusX on proto.DownloadStatus {
  bool get isActive =>
      this == proto.DownloadStatus.DOWNLOADING ||
      this == proto.DownloadStatus.PAUSED ||
      this == proto.DownloadStatus.CONVERTING ||
      this == proto.DownloadStatus.FAILED ||
      this == proto.DownloadStatus.QUEUED;
}

/// The task order the app starts from: RUNNING entries first, then the rest,
/// each group by ascending task id.
///
/// The wire carries the download status as a protobuf MAP — it has no order
/// at all — so without a deterministic seed the queue's first render is
/// whatever order the map happened to iterate in, and "running first" (the
/// full queue's whole point) is a coin flip. The user's drag then owns the
/// order from there on.
List<int> seedOrderFor(Iterable<proto.DownloadProgress> tasks) {
  final running = <int>[];
  final waiting = <int>[];
  for (final task in tasks) {
    (task.status == proto.DownloadStatus.DOWNLOADING ||
                task.status == proto.DownloadStatus.CONVERTING
            ? running
            : waiting)
        .add(task.taskId);
  }
  running.sort();
  waiting.sort();
  return [...running, ...waiting];
}

/// Statuses that trigger frontend processing (e.g. FFmpeg conversion for HLS).
bool isProcessingStatus(proto.DownloadStatus status) {
  return status == proto.DownloadStatus.CONVERTING;
}

/// The tasks that occupy a concurrency slot.
List<proto.DownloadProgress> filterActive(
  Iterable<proto.DownloadProgress> tasks,
) {
  return tasks.where((e) => e.status.isActive).toList();
}

/// The RUNNING transfers the device's CURRENT interfaces forbid under
/// [policy] — the work a network change must stop.
///
/// Only a DOWNLOADING task counts: a CONVERTING task's backend goroutine
/// has already exited (the frontend drives the conversion), so it opens no
/// socket and pausing it would stop local work the policy permits.
///
/// This is the network half of the cap rule (`runningTasksBeyondCap`):
/// both answer "which running tasks must stop right now", one because the
/// slots shrank, the other because the interface did.
List<proto.DownloadProgress> runningTasksForbiddenByNetwork(
  Iterable<proto.DownloadProgress> live,
  NetworkType device,
  DownloadNetworkPolicy policy,
) {
  if (NetworkWatcher.allowedBy(device, policy)) return const [];
  return [
    for (final task in live)
      if (task.status == proto.DownloadStatus.DOWNLOADING) task,
  ];
}

/// The RUNNING tasks beyond [cap], ordered as the victims to stop first —
/// lowest priority, then highest task id, the exact choice the backend's
/// own demotion makes, so the work the user ordered front-most keeps its
/// slot.
///
/// Only a DOWNLOADING task counts: a CONVERTING task's backend goroutine has
/// already exited (the frontend drives the conversion), so it holds no slot,
/// and pausing it would fail on the backend anyway.
List<proto.DownloadProgress> runningTasksBeyondCap(
  Iterable<proto.DownloadProgress> active,
  int cap,
) {
  final running =
      [
        for (final task in active)
          if (task.status == proto.DownloadStatus.DOWNLOADING) task,
      ]..sort((a, b) {
        final byPriority = a.priority.compareTo(b.priority);
        return byPriority != 0 ? byPriority : b.taskId.compareTo(a.taskId);
      });
  final keep = cap < 1 ? 1 : cap;
  final excess = running.length - keep;
  if (excess <= 0) return const [];
  return running.sublist(0, excess);
}

/// Reorders [filtered] and maps the result back onto the full [full] task
/// order, so dragging inside a category tab never reshuffles the tasks that
/// tab is not showing.
///
/// The backend takes one global priority list, which is why the splice has
/// to happen here rather than sending the visible subset on its own.
///
/// [oldIndex] and [newIndex] follow `SliverReorderableList.onReorderItem`
/// semantics: [newIndex] is already adjusted for the removed item.
List<int> globalOrderAfterReorder({
  required List<proto.DownloadProgress> full,
  required List<proto.DownloadProgress> filtered,
  required int oldIndex,
  required int newIndex,
}) {
  if (filtered.isEmpty) return const [];

  final moved = List<proto.DownloadProgress>.from(filtered);
  final from = oldIndex.clamp(0, moved.length - 1);
  final dragged = moved.removeAt(from);
  moved.insert(newIndex.clamp(0, moved.length), dragged);

  return _spliceVisible(full, filtered, moved);
}

/// The same splice for a list whose NEW order is already known — the full
/// queue's batch list hands over the reordered batch ids (its own visible
/// order is the view's filtering, which the provider cannot see), and the
/// batch ids flatten to tasks here.
List<int> globalOrderFromFiltered({
  required List<proto.DownloadProgress> full,
  required List<proto.DownloadProgress> filtered,
}) {
  if (filtered.isEmpty) return const [];
  return _spliceVisible(full, filtered, filtered);
}

/// The BACKEND priority order for a start: the promoted batch first, then
/// the occupant it displaced (the sheet's hint says the displaced occupant
/// "moves to #1 next"), then everything else in its current order.
///
/// The backend's scheduler promotes the highest-priority QUEUED task into a
/// free slot, so the promoted batch MUST lead this list or the freed slot
/// goes to whichever queued task happened to be first.
///
/// This is SEPARATE from the visible order: the Up Next section keeps the
/// order the user sees (the promoted batch stays where it was in the
/// section), while the backend gets the start order.
List<int> backendOrderAfterStart({
  required List<proto.DownloadProgress> full,
  required Iterable<int> promotedIds,
  Iterable<int> displacedIds = const [],
}) {
  final promoted = promotedIds.toSet();
  final displaced = displacedIds.toSet();
  return [
    for (final task in full)
      if (promoted.contains(task.taskId)) task.taskId,
    for (final task in full)
      if (displaced.contains(task.taskId)) task.taskId,
    for (final task in full)
      if (!promoted.contains(task.taskId) && !displaced.contains(task.taskId))
        task.taskId,
  ];
}

/// Writes [moved]'s task order back into the full [full] order at the
/// positions [visible]'s tasks hold there, leaving the tasks the view is
/// not showing exactly where they are.
List<int> _spliceVisible(
  List<proto.DownloadProgress> full,
  List<proto.DownloadProgress> visible,
  List<proto.DownloadProgress> moved,
) {
  final visibleIds = visible.map((t) => t.taskId).toSet();
  final movedIds = moved.map((t) => t.taskId).toList();
  final originalIds = full.map((t) => t.taskId).toList();

  // Splice from a snapshot of the original ids: overwriting in place would
  // otherwise let an already-moved id be re-matched as still "visible".
  final result = List<int>.from(originalIds);
  var slot = 0;
  for (var i = 0; i < originalIds.length; i++) {
    if (visibleIds.contains(originalIds[i])) {
      result[i] = movedIds[slot++];
    }
  }
  return result;
}

/// Whether the download file at [savePath] still exists on disk. An empty
/// path is treated as existing so we never hide entries without a known path.
Future<bool> downloadFileExists(String? savePath) async {
  if (savePath == null || savePath.isEmpty) return true;
  try {
    return await File(savePath).exists();
  } catch (_) {
    return true;
  }
}

/// Returns true if the file at [savePath] exists **and** has at least one
/// byte. An empty or missing file indicates the download did not actually
/// persist any data (e.g. backend was killed mid-stream).
Future<bool> downloadFileHasContent(String? savePath) async {
  if (savePath == null || savePath.isEmpty) return true;
  try {
    final file = File(savePath);
    if (!await file.exists()) return false;
    return (await file.length()) > 0;
  } catch (_) {
    return true;
  }
}

/// Scan a segment directory and return sorted absolute paths of segment
/// files whose base name is a number (e.g. 0.ts, 1.ts).  Returns an empty
/// list if the directory doesn't exist or has no segments.
Future<List<String>> discoverHlsSegments(String dirPath) async {
  try {
    final dir = Directory(dirPath);
    if (!await dir.exists()) return [];
    final segments = <MapEntry<int, String>>[];
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.path.split(Platform.pathSeparator).last;
      final dotIndex = name.lastIndexOf('.');
      final base = dotIndex > 0 ? name.substring(0, dotIndex) : name;
      final index = int.tryParse(base);
      if (index != null) {
        segments.add(MapEntry(index, entity.path));
      }
    }
    // Sort by numeric index for correct FFmpeg concatenation order.
    segments.sort((a, b) => a.key.compareTo(b.key));
    return segments.map((e) => e.value).toList();
  } catch (e) {
    return [];
  }
}
