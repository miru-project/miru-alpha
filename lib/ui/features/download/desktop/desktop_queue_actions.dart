import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_model.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// What the queue's buttons and menus do.
class QueueActions {
  QueueActions(this.context, WidgetRef ref)
    : _notifier = ref.read(downloadProvider.notifier),
      _read = (() => ref.read(downloadProvider).value?.active ?? const []);

  final BuildContext context;
  final DownloadNotifier _notifier;
  final List<proto.DownloadProgress> Function() _read;

  Future<void> _send(
    Iterable<proto.DownloadProgress> tasks,
    proto.DownloadAction action,
  ) async {
    for (final t in tasks.toList()) {
      if (!context.mounted) return;
      await _notifier.sendAction(context, '${t.taskId}', action);
    }
    // the core may have queued what was only asked to start
    await _notifier.refreshActiveStatus();
  }

  /// Waiting ones first: a freed slot would start them.
  Future<void> pause(Iterable<proto.DownloadProgress> tasks) {
    Iterable<proto.DownloadProgress> of(QueueState s) =>
        tasks.where((t) => queueStateOf(t.status) == s);
    return _send([
      ...of(QueueState.waiting),
      ...of(QueueState.downloading),
    ], proto.DownloadAction.PAUSE);
  }

  Future<void> resume(Iterable<proto.DownloadProgress> tasks) => _send(
    tasks.where((t) => t.status == proto.DownloadStatus.PAUSED),
    proto.DownloadAction.RESUME,
  );

  Future<void> retry(Iterable<proto.DownloadProgress> tasks) async {
    for (final t in tasks.toList()) {
      await _notifier.retryFailedTask(t);
    }
  }

  /// The row's one button.
  Future<void> primary(QueueState state, List<proto.DownloadProgress> tasks) =>
      switch (state) {
        QueueState.downloading || QueueState.waiting => pause(tasks),
        QueueState.paused => resume(tasks),
        QueueState.failed => retry(
          tasks.where((t) => t.status == proto.DownloadStatus.FAILED),
        ),
      };

  void remove(String label, List<proto.DownloadProgress> tasks) {
    final stash = 'desktop:${tasks.map((t) => t.taskId).join(',')}';
    final notifier = _notifier..stashRemovedBatch(stash, tasks);
    _send(tasks, proto.DownloadAction.CANCEL);
    showUndoToast(
      title: 'download.undo_removed_batch'.i18n.fill({'title': label}),
      icon: FLucideIcons.trash2,
      onUndo: () => notifier.restoreRemovedBatch(stash),
    );
  }

  /// Slot free: starts. Full: takes the place of [instead], which waits
  /// paused right behind it.
  Future<void> start(QueueEntry entry, {QueueEntry? instead}) async {
    await _notifier.reorderActive(
      DownloadNotifier.backendOrderAfterStart(
        full: _read(),
        promotedIds: entry.tasks.map((t) => t.taskId),
        displacedIds: instead?.tasks.map((t) => t.taskId) ?? const [],
      ),
    );
    await resume(entry.tasks);
    if (instead != null) {
      await _send(
        instead.tasks.where(
          (t) => queueStateOf(t.status) == QueueState.downloading,
        ),
        proto.DownloadAction.PAUSE,
      );
    }
  }

  /// Tasks to the front of the line; nothing starts.
  Future<void> moveToTop(List<proto.DownloadProgress> tasks) {
    final ids = [for (final t in tasks) t.taskId];
    return _notifier.reorderActive([
      ...ids,
      for (final t in _read())
        if (!ids.contains(t.taskId)) t.taskId,
    ]);
  }

  /// [visible] in its new order; hidden rows keep their places.
  Future<void> reorder(List<QueueEntry> visible) => _notifier.reorderActive(
    DownloadNotifier.globalOrderFromFiltered(
      full: _read(),
      filtered: [for (final e in visible) ...e.tasks],
    ),
  );

  void dragging(bool on) => _notifier.setDragging(on);
}
