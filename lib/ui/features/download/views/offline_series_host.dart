import 'package:collection/collection.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/widget/download_tiles.dart';
import 'package:miru_alpha/ui/features/download/views/offline_series_view.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/download_utils.dart';

/// The mobile Offline Series Detail: every saved episode of one series, the
/// ones still queued, and the failed ones needing a source switch.
///
/// The rows come from the backend's per-series query, so the screen owns its
/// fetch. A delete is state-aware: a row the queue still holds as a live task
/// is CANCELLED (the record-only RPC leaves the task running and it re-writes
/// its row), while a finished row goes through the shared confirm flow, which
/// is where the delete-file / keep-record choice lives.
class OfflineSeriesHost extends ConsumerStatefulWidget {
  const OfflineSeriesHost({
    super.key,
    required this.package,
    required this.detailUrl,
    required this.title,
  });

  final String package;
  final String detailUrl;
  final String title;

  @override
  ConsumerState<OfflineSeriesHost> createState() => _OfflineSeriesHostState();
}

class _OfflineSeriesHostState extends ConsumerState<OfflineSeriesHost> {
  List<proto.Download>? _rows;

  /// True while the user drags a queue row: the list reloads on every
  /// provider tick, and a rebuild mid-gesture cancels the reorder outright.
  bool _dragFrozen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await ref
        .read(downloadProvider.notifier)
        .getDownloadsByPackageAndDetailUrl(widget.package, widget.detailUrl);
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  @override
  Widget build(BuildContext context) {
    // The series rows come from a one-shot fetch, so a queue tick that
    // changes one of them (a task finishing, a status moving) has to reload
    // the list — otherwise the screen shows a stale state until re-entry.
    ref.listen(downloadProvider, (_, _) {
      if (!_dragFrozen) _load();
    });
    final rows = _rows;
    if (rows == null) {
      return const Center(child: FCircularProgress());
    }
    final sizes = ref.watch(downloadSizesProvider).value;
    final active = ref.watch(downloadProvider).value?.active ?? const [];
    // The series cover: the history DB carries one per detail URL (the same
    // row the detail page hydrates from). First history entry matching this
    // series' detail URL wins; empty falls back to the placeholder tile.
    final coverUrl = ref
        .watch(historyPageProvider)
        .history
        .where((h) => h.detailUrl == widget.detailUrl)
        .map((h) => h.cover ?? '')
        .firstWhere(
          (c) => c.isNotEmpty,
          // No history row (never opened from history, or cleared): the
          // DB-detail poster the library row already shows for this series.
          orElse: () =>
              sizes?.covers['${widget.package}|${widget.detailUrl}'] ?? '',
        );
    final summary = seriesFromGroup(
      title: widget.title,
      downloads: rows,
      entrySizes: sizes?.byRow ?? const {},
      coverUrl: coverUrl,
      extensionNames: sizes?.extensionNames ?? const {},
      active: active,
    );

    final notifier = ref.read(downloadProvider.notifier);

    proto.Download? rowForEpisode(OfflineEpisodeItem episode) {
      for (final row in rows) {
        if ('${row.id}' == episode.id) return row;
      }
      return null;
    }

    /// The live queue task backing a history row, matched on the row key the
    /// download sheet files both under.
    proto.DownloadProgress? taskForRow(proto.Download row) {
      for (final task in active) {
        if (task.package == row.package && task.key == row.key) return task;
      }
      return null;
    }

    /// Cancels the live task behind [row], stashing the row for undo only
    /// when the cancel actually landed — a failed cancel leaves the task
    /// running, and a stash then would re-queue a DUPLICATE on undo.
    Future<bool> cancelRow(proto.Download row) async {
      final task = taskForRow(row);
      if (task == null) return true;
      await notifier.sendAction(
        context,
        '${task.taskId}',
        proto.DownloadAction.CANCEL,
      );
      final stillActive =
          ref
              .read(downloadProvider)
              .value
              ?.active
              .any((t) => t.taskId == task.taskId) ??
          false;
      if (stillActive) return false;
      notifier.stashRemovedRow(row);
      return true;
    }

    Future<void> deleteEpisode(OfflineEpisodeItem episode) async {
      final row = rowForEpisode(episode);
      if (row == null) return;
      if (taskForRow(row) != null) {
        // Queue work: cancel it. The undo re-queues the same request.
        await cancelRow(row);
        await _load();
        return;
      }
      // A finished row: the confirm flow owns the delete-file choice, and the
      // stash happens only once the record is actually gone.
      final removed = await confirmDeleteDownload(context, ref, row);
      if (removed) notifier.stashRemovedRow(row);
      await _load();
    }

    return OfflineSeriesView(
      summary: summary,
      onResume: () {
        final next = summary.episodes.firstWhere(
          (e) => e.state == OfflineEpisodeState.downloaded && !e.watched,
          orElse: () => summary.episodes.firstWhere(
            (e) => e.state == OfflineEpisodeState.downloaded,
          ),
        );
        final row = rowForEpisode(next);
        if (row != null) openDownloadWatchSession(context, ref, row);
      },
      // Watched state lives in History, which this screen does not join yet;
      // with nothing watched the button stays disabled by design.
      onCleanWatched: () {},
      // The summary card's whole-body tap: the SERIES DETAIL page — the same
      // destination the downloads hub's library rows open. Episode rows keep
      // opening their own watch flow, so card vs row = series vs episode.
      onOpenSeriesDetail: () {
        final meta = ref
            .read(extensionPageProvider)
            .metaData
            .where((e) => e.packageName == widget.package)
            .firstOrNull;
        if (meta == null) return;
        openDetail(context, meta, widget.detailUrl);
      },
      // A downloaded episode's tap PLAYS it (the row's ▷ promises that);
      // the series detail page is the summary card's job.
      onOpenEpisode: (episode) {
        final row = rowForEpisode(episode);
        if (row != null) openDownloadWatchSession(context, ref, row);
      },
      onPauseEpisode: (episode) {
        final row = rowForEpisode(episode);
        if (row == null) return;
        final task = taskForRow(row);
        if (task == null) return;
        notifier.sendAction(
          context,
          '${task.taskId}',
          episode.paused
              ? proto.DownloadAction.RESUME
              : proto.DownloadAction.PAUSE,
        );
      },
      onSwitchSource: (_) =>
          showSimpleToast('download.switch_source_soon'.i18n),
      onDeleteEpisode: deleteEpisode,
      onRemoveEpisodes: (removing) async {
        // One armed confirm covers the selection: live tasks are cancelled,
        // finished rows drop their file when there is one and their record
        // either way. The per-row dialog stays the single-delete path.
        for (final episode in removing) {
          final row = rowForEpisode(episode);
          if (row == null) continue;
          final task = taskForRow(row);
          if (task != null) {
            await cancelRow(row);
            continue;
          }
          final fileOnDisk =
              row.savePath.isNotEmpty &&
              DownloadUtils.existsOnDisk(row.savePath);
          final removed = await notifier.removeHistoryEntry(
            row,
            deleteFile: fileOnDisk,
          );
          if (removed) notifier.stashRemovedRow(row);
        }
        await _load();
      },
      onRestoreEpisodes: (removed) {
        for (final episode in removed) {
          notifier.restoreRemovedRow(episode.id);
        }
        _load();
      },
      onReorder: (fromId, toId) {
        // Episode order inside a series is the global queue order: only rows
        // with a live task can move, and they move with the queue around
        // them.
        final fromRow = rows.firstWhere(
          (r) => '${r.id}' == fromId,
          orElse: () => rows.first,
        );
        final toRow = rows.firstWhere(
          (r) => '${r.id}' == toId,
          orElse: () => rows.first,
        );
        final fromTask = taskForRow(fromRow);
        final toTask = taskForRow(toRow);
        if (fromTask == null || toTask == null) return;
        final ordered = active.map((t) => t.taskId).toList();
        final fromIndex = ordered.indexOf(fromTask.taskId);
        final toIndex = ordered.indexOf(toTask.taskId);
        if (fromIndex == -1 || toIndex == -1) return;
        ordered.removeAt(fromIndex);
        ordered.insert(toIndex, fromTask.taskId);
        notifier.reorderActive(ordered);
      },
      // The reload on every provider tick is what cancels a drag, so the
      // gesture freezes it and the drop reloads once at the end.
      onReorderStart: () => setState(() => _dragFrozen = true),
      onReorderEnd: () {
        setState(() => _dragFrozen = false);
        _load();
      },
    );
  }
}
