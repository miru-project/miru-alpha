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

/// The mobile Offline Series Detail: every saved episode of one series, the
/// ones still queued, and the failed ones needing a source switch.
///
/// The rows come from the backend's per-series query, so the screen owns its
/// fetch; deletes go through the shared confirm flow, which is where the
/// delete-file / keep-record choice lives.
class MobileOfflineSeries extends ConsumerStatefulWidget {
  const MobileOfflineSeries({
    super.key,
    required this.package,
    required this.detailUrl,
    required this.title,
  });

  final String package;
  final String detailUrl;
  final String title;

  @override
  ConsumerState<MobileOfflineSeries> createState() =>
      _MobileOfflineSeriesState();
}

class _MobileOfflineSeriesState extends ConsumerState<MobileOfflineSeries> {
  List<proto.Download>? _rows;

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
    ref.listen(downloadProvider, (_, _) => _load());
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
        .firstWhere((c) => c.isNotEmpty, orElse: () => '');
    final summary = seriesFromGroup(
      title: widget.title,
      downloads: rows,
      entrySizes: sizes?.byRow ?? const {},
      coverUrl: coverUrl,
      extensionNames: sizes?.extensionNames ?? const {},
    );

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
        if (row != null) openDownloadDetail(context, ref, row);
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
      onOpenEpisode: (episode) {
        final row = rowForEpisode(episode);
        if (row != null) openDownloadDetail(context, ref, row);
      },
      onPauseEpisode: (_) {},
      onSwitchSource: (_) =>
          showSimpleToast('download.switch_source_soon'.i18n),
      onDeleteEpisode: (episode) async {
        final row = rowForEpisode(episode);
        if (row == null) return;
        ref.read(downloadProvider.notifier).stashRemovedRow(row);
        await confirmDeleteDownload(context, ref, row);
        await _load();
      },
      onRestoreEpisodes: (removed) {
        final notifier = ref.read(downloadProvider.notifier);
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
        ref.read(downloadProvider.notifier).reorderActive(ordered);
      },
    );
  }
}
