/// The re-queue half of the download pipeline: putting a CANCELLED or
/// FAILED task back into the queue.
///
/// It is the one write path that does not go through the download sheet (the
/// source is already known), so it has its own request builder — but it obeys
/// the same network-policy gate as every other queue point.
library;

import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:path/path.dart' as p;

/// The result of a re-queue attempt.
enum RequeueOutcome { queued, heldByPolicy, failed, emptyUrl }

/// Re-queues a download with the same request it was cancelled with, so an
/// "undo remove" really restores the work.
///
/// Mirrors the download sheet's own request (same url, same temp download
/// path under the task title) — the backend creates a fresh task and the
/// scheduler picks it up, which is the only undo a cancellation can have.
Future<RequeueOutcome> requeueDownload({
  required String url,
  required String package,
  required String detailUrl,
  required String key,
  required String title,
  required proto.DownloadMediaType mediaType,
  required proto.DownloadCategory category,
}) async {
  // WIFI-ONLY GATE: the task stays where it is (cancelled/failed rows
  // remain visible for a manual retry) instead of silently burning mobile
  // data. The hub's guardrail strip says why nothing is moving.
  if (await downloadNetworkBlocked()) {
    logger.info(
      'Requeue of "$title" held: wifi-only is on and the device '
      'is on mobile data',
    );
    return RequeueOutcome.heldByPolicy;
  }
  if (url.isEmpty) {
    showSimpleToast('download.requeue_failed'.i18n);
    return RequeueOutcome.emptyUrl;
  }
  try {
    final dir = await MiruDirectory.getTempDownloadDirectory();
    await MiruGrpcClient.downloadClient.download(
      proto.DownloadRequest()
        ..url = url
        ..downloadPath = p.join(dir, title)
        ..mediaType = mediaType
        ..category = category
        ..package = package
        ..detailUrl = detailUrl
        ..title = title
        ..key = key,
    );
    return RequeueOutcome.queued;
  } catch (e) {
    logger.severe('Failed to re-queue download $title: $e');
    showSimpleToast('download.requeue_failed'.i18n);
    return RequeueOutcome.failed;
  }
}
