/// Per-episode download identity + state, shared by every episode surface
/// (mobile detail tile, watch episode list, desktop list row / grid cell).
///
/// One source of truth: live task (download stream) > preparing > completed
/// row of this detail (DB, refetched when a task of this detail finishes).
library;

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download_provider.dart';

typedef DetailRef = ({String package, String detailUrl});
typedef EpisodeRef = ({String package, String detailUrl, String key});

/// The task key of one episode — the row, the download sheet and the backend
/// task must agree on it, so it is built only here.
String episodeTaskKey(String package, String? groupTitle, String episodeName) =>
    '${package}_${groupTitle}_$episodeName';

/// Completed download rows of one detail; refetched whenever a task of this
/// detail leaves the live list (finished, cancelled).
final detailDownloadsProvider = FutureProvider.autoDispose
    .family<List<proto.Download>, DetailRef>((ref, d) async {
      ref.listen<Set<String>>(
        downloadProvider.select(
          (s) => {
            for (final t in s.value?.active ?? const <proto.DownloadProgress>[])
              if (t.package == d.package && t.detailUrl == d.detailUrl)
                if (t.status != proto.DownloadStatus.COMPLETED) t.key,
          },
        ),
        (prev, next) {
          if (prev != null && prev.difference(next).isNotEmpty) {
            ref.invalidateSelf();
          }
        },
      );
      final rows = await ref
          .read(downloadProvider.notifier)
          .getDownloadsByPackageAndDetailUrl(d.package, d.detailUrl);
      return [
        for (final r in rows)
          if (r.status == proto.DownloadStatus.COMPLETED) r,
      ];
    });

/// Task keys of one detail; value equality, so a progress tick is no change.
@immutable
class EpisodeKeys {
  const EpisodeKeys(this.keys);
  final Set<String> keys;

  bool contains(String key) => keys.contains(key);

  @override
  bool operator ==(Object other) =>
      other is EpisodeKeys && setEquals(other.keys, keys);

  @override
  int get hashCode => Object.hashAllUnordered(keys);
}

/// Episodes with any download state (live, preparing, saved): not selectable
/// for a batch. Same precedence sources as [episodeDownloadProvider].
final busyEpisodeKeysProvider = Provider.autoDispose
    .family<EpisodeKeys, DetailRef>((ref, d) {
      final live = ref.watch(
        downloadProvider.select(
          (s) => EpisodeKeys({
            ...?s.value?.preparingKeys,
            for (final t in s.value?.active ?? const <proto.DownloadProgress>[])
              if (episodeDownloadFromTask(t).phase != EpisodeDownloadPhase.none)
                t.key,
          }),
        ),
      );
      final saved = ref.watch(detailDownloadsProvider(d)).value ?? const [];
      return EpisodeKeys({...live.keys, for (final r in saved) r.key});
    });

enum EpisodeDownloadPhase {
  none,
  preparing,
  queued,
  downloading,
  converting,
  paused,
  failed,
  downloaded,
}

@immutable
class EpisodeDownload {
  const EpisodeDownload(this.phase, {this.fraction, this.task, this.saved});

  static const none = EpisodeDownload(EpisodeDownloadPhase.none);

  final EpisodeDownloadPhase phase;

  /// 0..1 while a task reports progress (rounded to 1%).
  final double? fraction;

  /// Live task (queued / downloading / paused / failed).
  final proto.DownloadProgress? task;

  /// Completed row (downloaded).
  final proto.Download? saved;

  bool get isDownloaded => phase == EpisodeDownloadPhase.downloaded;

  /// Has a live task to pause / resume / cancel.
  bool get inFlight => switch (phase) {
    EpisodeDownloadPhase.queued ||
    EpisodeDownloadPhase.downloading ||
    EpisodeDownloadPhase.converting ||
    EpisodeDownloadPhase.paused ||
    EpisodeDownloadPhase.failed => true,
    _ => false,
  };

  @override
  bool operator ==(Object other) =>
      other is EpisodeDownload &&
      other.phase == phase &&
      other.fraction == fraction &&
      other.task?.taskId == task?.taskId &&
      other.task?.error == task?.error &&
      other.saved?.id == saved?.id;

  @override
  int get hashCode =>
      Object.hash(phase, fraction, task?.taskId, task?.error, saved?.id);
}

/// Maps a live task to its phase + rounded fraction.
EpisodeDownload episodeDownloadFromTask(proto.DownloadProgress t) {
  final fraction = t.total > 0
      ? ((t.progress / t.total).clamp(0.0, 1.0) * 100).floor() / 100
      : null;
  final phase = switch (t.status) {
    proto.DownloadStatus.QUEUED => EpisodeDownloadPhase.queued,
    proto.DownloadStatus.DOWNLOADING => EpisodeDownloadPhase.downloading,
    proto.DownloadStatus.CONVERTING => EpisodeDownloadPhase.converting,
    proto.DownloadStatus.PAUSED => EpisodeDownloadPhase.paused,
    proto.DownloadStatus.FAILED => EpisodeDownloadPhase.failed,
    _ => EpisodeDownloadPhase.none,
  };
  return EpisodeDownload(phase, fraction: fraction, task: t);
}

final episodeDownloadProvider = Provider.autoDispose
    .family<EpisodeDownload, EpisodeRef>((ref, e) {
      final task = ref.watch(
        downloadProvider.select(
          (s) => s.value?.active.firstWhereOrNull((t) => t.key == e.key),
        ),
      );
      if (task != null) {
        final live = episodeDownloadFromTask(task);
        if (live.phase != EpisodeDownloadPhase.none) return live;
      }
      final preparing = ref.watch(
        downloadProvider.select(
          (s) => s.value?.preparingKeys.contains(e.key) ?? false,
        ),
      );
      if (preparing) {
        return const EpisodeDownload(EpisodeDownloadPhase.preparing);
      }
      final saved = ref.watch(
        detailDownloadsProvider((package: e.package, detailUrl: e.detailUrl))
            .select((v) => v.value?.firstWhereOrNull((d) => d.key == e.key)),
      );
      if (saved != null) {
        return EpisodeDownload(EpisodeDownloadPhase.downloaded, saved: saved);
      }
      return EpisodeDownload.none;
    });
