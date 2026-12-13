/// The storage and history side of the download pipeline: the disk scan of
/// the temp-download directory, the backend's per-category storage stats and
/// the paginated history fetch.
///
/// These are the parts of the provider that talk to the filesystem or to the
/// backend's history RPC but hold no provider state of their own, so they
/// live here as plain functions the provider calls.
library;

import 'dart:io';

import 'package:miru_alpha/data/repositories/download_repository.dart';
import 'package:miru_alpha/data/services/download_service.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';

/// How many history rows one page carries.
const int downloadHistoryPageSize = 20;

/// Scans the configured temp-download directory on disk and returns the
/// total byte size of all files (recursively) — the authoritative mobile
/// measure for in-progress download space.
Future<int> scanTempDownloadDirBytes() async {
  try {
    final dirPath = await MiruDirectory.getTempDownloadDirectory();
    final dir = Directory(dirPath);
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        // A completed HLS conversion deletes its segments while this scan
        // may be mid-iteration; a file can vanish between listing it and
        // stat-ing it. Skip those instead of aborting the whole scan.
        try {
          total += await entity.length();
        } on FileSystemException {
          continue;
        }
      }
    }
    return total;
  } catch (e) {
    logger.severe('Failed to scan temp download directory: $e');
    return 0;
  }
}

/// Fetches per-category storage stats (incl. temp) for [downloadPath].
/// Returns null when the path is empty or the backend call fails.
Future<proto.StorageStats?> fetchStorageStats(String downloadPath) async {
  if (downloadPath.isEmpty) return null;
  try {
    final repository = DownloadRepository(DownloadService());
    return await repository.getStorageStats(downloadPath);
  } catch (e) {
    return null;
  }
}

/// One page of the backend's download history.
class DownloadHistoryPage {
  const DownloadHistoryPage({
    required this.downloads,
    required this.page,
    required this.hasMore,
  });

  final List<proto.Download> downloads;
  final int page;

  /// Whether another page follows this one.
  final bool hasMore;
}

/// Fetches one page of the backend's download history.
Future<DownloadHistoryPage> fetchHistoryPage(int page) async {
  final res = await MiruGrpcClient.downloadClient.getAllDownloads(
    proto.GetAllDownloadsRequest()
      ..page = page
      ..pageSize = downloadHistoryPageSize,
  );
  return DownloadHistoryPage(
    downloads: res.downloads,
    page: page,
    hasMore: res.downloads.length >= downloadHistoryPageSize,
  );
}
