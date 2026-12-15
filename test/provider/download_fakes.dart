// Shared in-process gRPC test doubles for the download provider suites.
//
// One copy of each fake, so the provider tests cannot drift apart the way
// four hand-copied _FakePathProvider / FakeDownloadService variants did. The
// download service records every request and answers with the task's real
// status; with [FakeDownloadService.autoPromote] left true it also emulates
// the core's scheduler (one running task per detail entry, a global cap).
// Suites that drive promotion through the provider set autoPromote false.
import 'package:grpc/grpc.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/common.pb.dart'
    as pb_common;
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pb.dart'
    as pb_download;
import 'package:miru_alpha/miru_core/proto/generate/proto/download.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pb.dart'
    as pb;
import 'package:miru_alpha/miru_core/proto/generate/proto/extension.pbgrpc.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_series_identity.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// The package id every fake task carries; the detail entry key is
/// `package|detailUrl`, so tasks sharing a seeded detail url belong to the
/// same entry.
const kTestPackage = 'test.pkg';

class FakePathProvider extends PathProviderPlatform {
  FakePathProvider(this.paths);
  final Map<String, String> paths;

  @override
  Future<String?> getTemporaryPath() async => paths['temp'];

  @override
  Future<String?> getApplicationDocumentsPath() async => paths['docs'];

  @override
  Future<String?> getApplicationSupportPath() async => paths['support'];

  @override
  Future<String?> getDownloadsPath() async => paths['downloads'];
}

class FakeExtensionService extends ExtensionServiceBase {
  static pb.WatchResponse? watchResponse;
  static pb.MirrorResponse? mirrorResponse;
  static final List<String> mirrorCalls = [];

  static void reset() {
    watchResponse = null;
    mirrorResponse = null;
    mirrorCalls.clear();
  }

  @override
  Future<pb.WatchResponse> watch(
    ServiceCall call,
    pb.WatchRequest request,
  ) async => watchResponse ?? pb.WatchResponse();

  @override
  Future<pb.MirrorResponse> mirror(ServiceCall call, pb.MirrorRequest request) {
    mirrorCalls.add(request.url);
    return Future.value(mirrorResponse ?? pb.MirrorResponse());
  }

  @override
  Future<pb.SearchResponse> search(
    ServiceCall call,
    pb.SearchRequest request,
  ) => Future.value(pb.SearchResponse());

  @override
  Future<pb.CreateFilterResponse> createFilter(
    ServiceCall call,
    pb.CreateFilterRequest request,
  ) => Future.value(pb.CreateFilterResponse());

  @override
  Future<pb.LatestResponse> latest(
    ServiceCall call,
    pb.LatestRequest request,
  ) => Future.value(pb.LatestResponse());

  @override
  Future<pb.DetailResponse> detail(
    ServiceCall call,
    pb.DetailRequest request,
  ) => Future.value(pb.DetailResponse());

  @override
  Future<pb.DownloadExtensionResponse> downloadExtension(
    ServiceCall call,
    pb.DownloadExtensionRequest request,
  ) => Future.value(pb.DownloadExtensionResponse());

  @override
  Future<pb.RemoveExtensionResponse> removeExtension(
    ServiceCall call,
    pb.RemoveExtensionRequest request,
  ) => Future.value(pb.RemoveExtensionResponse());

  @override
  Future<pb.GetExtensionSettingsResponse> getExtensionSettings(
    ServiceCall call,
    pb.GetExtensionSettingsRequest request,
  ) => Future.value(pb.GetExtensionSettingsResponse());

  @override
  Future<pb.SaveExtensionSettingsResponse> saveExtensionSettings(
    ServiceCall call,
    pb.SaveExtensionSettingsRequest request,
  ) => Future.value(pb.SaveExtensionSettingsResponse());
}

class FakeDownloadService extends DownloadServiceBase {
  static final List<proto.DownloadRequest> downloadRequests = [];
  static final Map<int, proto.DownloadProgress> rows = {};
  static final List<int> pausedTaskIds = [];
  static final List<int> resumedTaskIds = [];
  static final List<int> cancelledTaskIds = [];
  static final List<List<int>> reordered = [];
  static final List<(int, int)> priorities = [];
  static final List<int> concurrentRequests = [];
  static List<proto.Download> history = [];
  static int nextTaskId = 100;
  static int maxConcurrent = 3;

  /// When true the fake emulates the core's promotion loop (a lifecycle
  /// change starts queued work into free slots). Suites that drive promotion
  /// through the provider themselves set this false so the fake only records.
  static bool autoPromote = true;

  static void reset() {
    downloadRequests.clear();
    rows.clear();
    pausedTaskIds.clear();
    resumedTaskIds.clear();
    cancelledTaskIds.clear();
    reordered.clear();
    priorities.clear();
    concurrentRequests.clear();
    history = [];
    nextTaskId = 100;
    maxConcurrent = 3;
    autoPromote = true;
  }

  /// Seeds a live task with the full identity a real task row carries.
  static void seedRow(
    int taskId, {
    required String title,
    required proto.DownloadStatus status,
    String detailUrl = '',
    String package = 'test.pkg',
    String key = 'ep1',
    proto.DownloadMediaType mediaType = proto.DownloadMediaType.hls,
    proto.DownloadCategory category = proto.DownloadCategory.video,
    String url = 'https://example.com/ep.m3u8',
    int progress = 0,
    int total = 100,
    int priority = 0,
    String error = '',
  }) {
    rows[taskId] = proto.DownloadProgress()
      ..taskId = taskId
      ..title = title
      ..status = status
      ..progress = progress
      ..total = total
      ..priority = priority
      ..package = package
      ..key = key
      ..detailUrl = detailUrl
      ..mediaType = mediaType
      ..category = category
      ..url = url
      ..error = error;
  }

  static List<proto.DownloadProgress> get running => rows.values
      .where(
        (t) =>
            t.status == proto.DownloadStatus.DOWNLOADING ||
            t.status == proto.DownloadStatus.CONVERTING,
      )
      .toList();

  /// The core's promotion loop, called after every lifecycle change.
  static void schedule() {
    if (!autoPromote) return;
    while (running.length < maxConcurrent) {
      final busyEntries = running.map(detailEntryKeyOf).toSet();
      final next = rows.values
          .where(
            (t) =>
                t.status == proto.DownloadStatus.QUEUED &&
                !busyEntries.contains(detailEntryKeyOf(t)),
          )
          .firstOrNull;
      if (next == null) return;
      next.status = proto.DownloadStatus.DOWNLOADING;
    }
  }

  static void seedHistoryRow(proto.Download row) => history.add(row);

  proto.GetDownloadStatusResponse get _statusResponse {
    final res = proto.GetDownloadStatusResponse();
    for (final row in rows.values) {
      res.downloadStatus[row.taskId] = row;
    }
    return res;
  }

  @override
  Future<proto.DownloadResponse> download(
    ServiceCall call,
    proto.DownloadRequest request,
  ) async {
    downloadRequests.add(request);
    final id = nextTaskId++;
    rows[id] = proto.DownloadProgress()
      ..taskId = id
      ..title = request.title
      ..status = proto.DownloadStatus.QUEUED
      ..package = request.package
      ..key = request.key
      ..detailUrl = request.detailUrl
      ..mediaType = request.mediaType
      ..category = request.category
      ..url = request.url;
    schedule();
    return proto.DownloadResponse(taskId: id);
  }

  @override
  Future<proto.PauseDownloadResponse> pauseDownload(
    ServiceCall call,
    proto.PauseDownloadRequest request,
  ) async {
    pausedTaskIds.add(request.taskId);
    final row = rows[request.taskId];
    if (row != null) row.status = proto.DownloadStatus.PAUSED;
    schedule();
    return proto.PauseDownloadResponse();
  }

  @override
  Future<proto.ResumeDownloadResponse> resumeDownload(
    ServiceCall call,
    proto.ResumeDownloadRequest request,
  ) async {
    resumedTaskIds.add(request.taskId);
    final row = rows[request.taskId];
    if (row != null) {
      final busyEntries = running.map(detailEntryKeyOf).toSet();
      row.status =
          running.length < maxConcurrent &&
              !busyEntries.contains(detailEntryKeyOf(row))
          ? proto.DownloadStatus.DOWNLOADING
          : proto.DownloadStatus.QUEUED;
    }
    schedule();
    return proto.ResumeDownloadResponse();
  }

  @override
  Future<proto.CancelDownloadResponse> cancelDownload(
    ServiceCall call,
    proto.CancelDownloadRequest request,
  ) async {
    cancelledTaskIds.add(request.taskId);
    rows.remove(request.taskId);
    schedule();
    return proto.CancelDownloadResponse();
  }

  @override
  Future<proto.SetDownloadConcurrentResponse> setDownloadConcurrent(
    ServiceCall call,
    proto.SetDownloadConcurrentRequest request,
  ) async {
    concurrentRequests.add(request.maxConcurrent);
    maxConcurrent = request.maxConcurrent < 1 ? 1 : request.maxConcurrent;
    // NO schedule(): the frontend's connect is PUSH-ONLY — a launch (or
    // a re-push of the stored cap) must never start transfers on its
    // own. Promoting here would silently start the seeded waiting entry
    // the moment the provider connects.
    return proto.SetDownloadConcurrentResponse();
  }

  @override
  Future<proto.ReorderDownloadsResponse> reorderDownloads(
    ServiceCall call,
    proto.ReorderDownloadsRequest request,
  ) async {
    reordered.add(request.orderedTaskIds.toList());
    return proto.ReorderDownloadsResponse();
  }

  @override
  Future<proto.SetDownloadPriorityResponse> setDownloadPriority(
    ServiceCall call,
    proto.SetDownloadPriorityRequest request,
  ) async {
    priorities.add((request.taskId, request.priority));
    return proto.SetDownloadPriorityResponse();
  }

  @override
  Future<proto.GetStorageStatsResponse> getStorageStats(
    ServiceCall call,
    proto.GetStorageStatsRequest request,
  ) => Future.value(proto.GetStorageStatsResponse());

  @override
  Future<proto.ListTorrentResponse> listTorrent(
    ServiceCall call,
    proto.ListTorrentRequest request,
  ) => Future.value(proto.ListTorrentResponse());

  @override
  Future<proto.AddTorrentResponse> addTorrent(
    ServiceCall call,
    proto.AddTorrentRequest request,
  ) => Future.value(proto.AddTorrentResponse());

  @override
  Future<proto.DeleteTorrentResponse> deleteTorrent(
    ServiceCall call,
    proto.DeleteTorrentRequest request,
  ) => Future.value(proto.DeleteTorrentResponse());

  @override
  Future<proto.AddMagnetResponse> addMagnet(
    ServiceCall call,
    proto.AddMagnetRequest request,
  ) => Future.value(proto.AddMagnetResponse());

  @override
  Future<proto.GetDownloadStatusResponse> getDownloadStatus(
    ServiceCall call,
    proto.GetDownloadStatusRequest request,
  ) => Future.value(_statusResponse);

  @override
  Future<proto.GetAllDownloadsResponse> getAllDownloads(
    ServiceCall call,
    proto.GetAllDownloadsRequest request,
  ) => Future.value(proto.GetAllDownloadsResponse()..downloads.addAll(history));

  @override
  Future<proto.DeleteDownloadResponse> deleteDownload(
    ServiceCall call,
    proto.DeleteDownloadRequest request,
  ) => Future.value(proto.DeleteDownloadResponse());

  @override
  Future<proto.UpdateDownloadStatusResponse> updateDownloadStatus(
    ServiceCall call,
    proto.UpdateDownloadStatusRequest request,
  ) => Future.value(proto.UpdateDownloadStatusResponse());

  @override
  Future<pb_download.GetDownloadsByPackageAndDetailUrlResponse>
  getDownloadsByPackageAndDetailUrl(
    ServiceCall call,
    pb_download.GetDownloadsByPackageAndDetailUrlRequest request,
  ) => Future.value(pb_download.GetDownloadsByPackageAndDetailUrlResponse());

  @override
  Future<pb_download.GetDownloadByPackageWatchUrlDetailUrlResponse>
  getDownloadByPackageWatchUrlDetailUrl(
    ServiceCall call,
    pb_download.GetDownloadByPackageWatchUrlDetailUrlRequest request,
  ) =>
      Future.value(pb_download.GetDownloadByPackageWatchUrlDetailUrlResponse());

  @override
  Future<pb_common.ProbeMediaResponse> probeMedia(
    ServiceCall call,
    pb_common.ProbeMediaRequest request,
  ) => Future.value(probeResponse ?? pb_common.ProbeMediaResponse());

  /// The canned ladder the probe answers with; null means no qualities.
  static pb_common.ProbeMediaResponse? probeResponse;
}
