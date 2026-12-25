import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/detail/widget/download_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';

/// What one episode downloads as: the identity every action needs.
@immutable
class EpisodeDownloadTarget {
  const EpisodeDownloadTarget({
    required this.meta,
    required this.detailTitle,
    required this.groupTitle,
    required this.detailUrl,
    required this.episode,
  });

  final ExtensionMeta meta;
  final String detailTitle;
  final String? groupTitle;
  final String detailUrl;
  final ExtensionEpisode episode;

  String get key => episodeTaskKey(meta.packageName, groupTitle, episode.name);

  EpisodeRef get ref =>
      (package: meta.packageName, detailUrl: detailUrl, key: key);

  DetailRef get detailRef => (package: meta.packageName, detailUrl: detailUrl);

  DownloadTarget get download => DownloadTarget(
    meta: meta,
    title: '$detailTitle-${groupTitle ?? ''}-${episode.name}',
    detailUrl: detailUrl,
    watchUrl: episode.url,
    rowKey: key,
  );
}

/// Status phrase for subtitles / details; null when there is nothing to say.
String? episodeDownloadLabel(EpisodeDownload d) {
  String pct() => '${((d.fraction ?? 0) * 100).round()}%';
  return switch (d.phase) {
    EpisodeDownloadPhase.none => null,
    EpisodeDownloadPhase.preparing => 'detail.dl_preparing'.i18n,
    EpisodeDownloadPhase.queued => 'detail.dl_queued'.i18n,
    EpisodeDownloadPhase.downloading =>
      d.fraction == null
          ? 'download.downloading'.i18n
          : 'detail.dl_downloading'.i18n.fill({'percent': pct()}),
    EpisodeDownloadPhase.converting => 'detail.dl_converting'.i18n,
    EpisodeDownloadPhase.paused => 'detail.dl_paused'.i18n.fill({
      'percent': pct(),
    }),
    EpisodeDownloadPhase.failed => 'detail.dl_failed'.i18n,
    EpisodeDownloadPhase.downloaded => 'media.downloaded'.i18n,
  };
}

abstract final class EpisodeDownloadActions {
  /// Queues the episode: pages directly, video through the sheet.
  static Future<void> start(
    BuildContext context,
    WidgetRef ref,
    EpisodeDownloadTarget t,
  ) async {
    final notifier = ref.read(downloadProvider.notifier);
    final target = t.download;
    notifier.startPreparing(t.key);
    try {
      int? taskId;
      if (target.isPageDownload) {
        final provider = downloadSheetControllerProvider(target);
        taskId = await ref.read(provider.notifier).downloadPagesDirectly();
      } else {
        taskId = await showDownloadSheet(context: context, target: target);
      }
      if (!context.mounted) return;
      // null = dismissed; -1 = held by the network policy (already toasted)
      if (taskId == null || taskId < 0) return;
      showSimpleToast('media.download_started'.i18n);
    } catch (e) {
      logger.severe('Failed to start download: $e');
      if (!context.mounted) return;
      showSimpleToast('media.failed_to_start_download'.i18n, 3);
    } finally {
      notifier.finishPreparing(t.key);
    }
  }

  static Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    proto.DownloadProgress task,
    proto.DownloadAction action,
  ) => ref
      .read(downloadProvider.notifier)
      .sendAction(context, '${task.taskId}', action);

  static Future<void> pause(
    BuildContext c,
    WidgetRef r,
    proto.DownloadProgress t,
  ) => _act(c, r, t, proto.DownloadAction.PAUSE);

  static Future<void> resume(
    BuildContext c,
    WidgetRef r,
    proto.DownloadProgress t,
  ) => _act(c, r, t, proto.DownloadAction.RESUME);

  static Future<void> cancel(
    BuildContext c,
    WidgetRef r,
    proto.DownloadProgress t,
  ) => _act(c, r, t, proto.DownloadAction.CANCEL);

  static Future<void> retry(WidgetRef ref, proto.DownloadProgress t) =>
      ref.read(downloadProvider.notifier).retryFailedTask(t);

  /// Confirms, then deletes the file + record. Reading progress is kept.
  static Future<void> remove(
    BuildContext context,
    WidgetRef ref,
    EpisodeDownloadTarget t,
    proto.Download saved,
  ) async {
    final ok = await showFDialog<bool>(
      context: context,
      builder: (context, style, animation) => MiruDialog(
        animation: animation,
        title: Text('detail.dl_remove_title'.i18n),
        body: Text(
          'detail.dl_remove_body'.i18n.fill({'title': t.episode.name}),
        ),
        actions: [
          FButton(
            variant: .destructive,
            onPress: () => Navigator.of(context).pop(true),
            child: Text('detail.dl_remove'.i18n),
          ),
          FButton(
            variant: .outline,
            onPress: () => Navigator.of(context).pop(false),
            child: Text('common.cancel'.i18n),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final removed = await ref
        .read(downloadProvider.notifier)
        .removeHistoryEntry(saved, deleteFile: true);
    ref.invalidate(detailDownloadsProvider(t.detailRef));
    if (removed) showSimpleToast('detail.dl_removed'.i18n);
  }

  /// Queue for live tasks, the series' offline page for downloaded ones.
  static void showInDownloads(
    BuildContext context,
    EpisodeDownloadTarget t,
    EpisodeDownload d,
  ) {
    if (d.isDownloaded) {
      pushTab(
        context,
        Uri(
          path: '/home/download/library/series',
          queryParameters: {
            'package': t.meta.packageName,
            'detailUrl': t.detailUrl,
            'title': t.detailTitle,
          },
        ).toString(),
      );
    } else {
      pushTab(
        context,
        d.phase == EpisodeDownloadPhase.failed
            ? '/home/download/queue?tab=attention'
            : '/home/download/queue',
      );
    }
  }
}
