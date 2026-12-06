/// Maps the live download state onto the view models the new screens render.
///
/// The backend composes a task title as `Series-Group-Episode` when the
/// download is queued (see `mobile_detail_tile._startDownload`), and carries
/// no series field on a progress row, so the series grouping below splits on
/// the final dash segment. It is a heuristic — titles that legitimately end
/// with a dash segment group one episode per batch, which degrades to a
/// correct-but-noisier list rather than losing anything.
library;

import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:miru_alpha/utils/network/network_type.dart';
import 'package:miru_alpha/utils/download/size_format.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';
import 'package:miru_alpha/utils/download/progress_unit.dart';

/// The series prefix and the episode label of a composed task title.
///
/// The composed format is `Series-Group-Episode` and the group is often
/// empty (`Series--Ep 15`), so the split lands on the final dash and the
/// prefix is trimmed of the dangling separator the empty group leaves.
({String series, String episode}) splitTaskTitle(String title) {
  final index = title.lastIndexOf('-');
  if (index <= 0 || index == title.length - 1) {
    return (series: _trimSeries(title), episode: title);
  }
  return (
    series: _trimSeries(title.substring(0, index)),
    episode: title.substring(index + 1).trim(),
  );
}

String _trimSeries(String series) =>
    series.trim().replaceFirst(RegExp(r'-+$'), '').trim();

/// The display name of a download's source.
///
/// A download row carries the extension's PACKAGE id (`rawkuma.com`), but the
/// screens must name the source the way the user knows it. [names] is the
/// installed-extension map (package -> name); a source that is no longer
/// installed falls back to the raw id, which is still better than nothing.
String sourceName(String package, Map<String, String> names) =>
    names[package] ?? package;

/// The guardrail line for a queue of [queued] units.
///
/// When the wifi-only gate is HOLDING the queue the text says so — a row
/// reading "N queued" above a queue that is not moving is the confusion
/// this strip exists to prevent.
String guardrailSummaryFor(
  int queued, {
  bool waitingForNetwork = false,
  DownloadNetworkPolicy? policy,
}) {
  if (waitingForNetwork) {
    // Name the POLICY in the hold text: "wifi only" holding on a
    // mobile-only device reads differently from "mobile only" holding on
    // wifi. The generic "network policy" wording covers both without a
    // combinatorial key set.
    return 'download.guardrail_holding'.i18n.fill({
      'policy': downloadNetworkPolicyName(policy),
    });
  }
  return 'download.guardrail_wifi'.i18n.fill({'count': '$queued'});
}

/// The policy's display name for the hold text. Null falls back to the
/// stored setting's name.
String downloadNetworkPolicyName(DownloadNetworkPolicy? policy) {
  final p = policy ?? downloadNetworkPolicy();
  return switch (p) {
    DownloadNetworkPolicy.wifiOnly => 'settings.policy_wifi_only'.i18n,
    DownloadNetworkPolicy.mobileOnly => 'settings.policy_mobile_only'.i18n,
    DownloadNetworkPolicy.both => 'settings.policy_both'.i18n,
  };
}

/// The storage-budget line beside it: bytes occupied under the download path.
String guardrailBudgetFor(int usedBytes) =>
    'download.guardrail_used'.i18n.fill({'size': formatBytes(usedBytes)});

/// Everything a re-queue needs for one cancelled task, captured before the
/// cancel removes it from the active list.
///
/// The progress row carries no detail url, so [detailUrl] starts empty and
/// the caller fills it from the library when a completed row of the same
/// series can supply it — see [detailUrlForSeries].
class DownloadRequeueSpec {
  const DownloadRequeueSpec({
    required this.url,
    required this.package,
    required this.key,
    required this.title,
    required this.mediaType,
    required this.category,
    this.detailUrl = '',
  });

  final String url;
  final String package;
  final String key;
  final String title;
  final proto.DownloadMediaType mediaType;
  final proto.DownloadCategory category;
  final String detailUrl;

  static DownloadRequeueSpec fromTask(proto.DownloadProgress task) =>
      DownloadRequeueSpec(
        url: task.url,
        package: task.package,
        key: task.key,
        title: task.title,
        mediaType: task.mediaType,
        category: task.category,
      );
}

/// The detail url of an already-finished row of the same series, or '' when
/// no completed row can supply one.
String detailUrlForSeries(
  Iterable<proto.Download> history,
  String package,
  String seriesTitle,
) {
  for (final row in history) {
    if (row.package == package &&
        splitTaskTitle(row.title).series == seriesTitle &&
        row.detailUrl.isNotEmpty) {
      return row.detailUrl;
    }
  }
  return '';
}

String mediaTypeLabel(proto.DownloadMediaType type) => switch (type) {
  proto.DownloadMediaType.hls => 'HLS',
  proto.DownloadMediaType.mp4 => 'MP4',
  proto.DownloadMediaType.torrent => 'Torrent',
  proto.DownloadMediaType.magnet => 'Magnet',
  // The backend sends manga and novel as their own media types (see the Go
  // downloader's `Manga` / `Novel` constants), so the label has to name
  // them. Without these two cases a saved manga row fell through to the
  // catch-all and showed an em-dash where its format belonged. The novel
  // artifact is a plain .txt (packageNovelText), not EPUB.
  proto.DownloadMediaType.media_type_manga => 'CBZ',
  proto.DownloadMediaType.media_type_novel => 'TXT',
  _ => '—',
};

/// Whether the media type counts PAGES (manga images / novel text pages)
/// rather than bytes or HLS segments — the progress pair must say so.
bool isPageMediaType(proto.DownloadMediaType mediaType) =>
    mediaType == proto.DownloadMediaType.media_type_manga ||
    mediaType == proto.DownloadMediaType.media_type_novel;

/// Whether the task counts PAGES rather than bytes or HLS segments.
bool isPageTask(proto.DownloadProgress task) =>
    isPageMediaType(task.mediaType);

/// Downloads occupying concurrency slots, in the given task order.
///
/// [detailUrls] and [covers] resolve each task's REAL series cover: the DB
/// download row (same `package|key` as the live task) carries the series'
/// detail url, and the covers map from the sizes index is keyed
/// `package|detailUrl`. Without a match the card falls back to the
/// placeholder tile, same as before.
List<DownloadSlotItem> slotsFromActive(
  Iterable<proto.DownloadProgress> active, {
  Map<int, DownloadRate> rates = const {},
  Map<String, String> extensionNames = const {},
  Iterable<proto.Download> history = const [],
  Map<String, String> covers = const {},
}) {
  // A PAUSED task is NOT a slot card.
  //
  // The slot cards are the "what is happening RIGHT NOW" block, and a
  // paused task is not happening — it is waiting. It also appears in the
  // queue (batchesFromActive includes PAUSED), so keeping it in both
  // places showed the same download twice and pushed the hub's saved
  // section below the fold.
  // The DB download row IS the link between a live task and its series
  // detail: both carry the same (package, key), and the row carries the
  // detailUrl the cover lookup needs. Index it once instead of matching per
  // task — a task without a DB row falls back to the title heuristic.
  final detailUrlByKey = <String, String>{
    for (final row in history)
      if (row.detailUrl.isNotEmpty) '${row.package}|${row.key}': row.detailUrl,
  };
  return [
    for (final task in active)
      if (task.status == proto.DownloadStatus.DOWNLOADING ||
          task.status == proto.DownloadStatus.CONVERTING)
        _slotFromTask(
          task,
          rates[task.taskId],
          extensionNames,
          detailUrlByKey['${task.package}|${task.key}'] ?? '',
          covers,
        ),
  ];
}

/// The unit word for an HLS progress pair.
///
/// The backend counts SEGMENTS for a stream, so "248 / 384 segments" is what
/// the numbers mean. A short download has too few segments for the word to
/// earn its space, so a small count reads as "parts".
String _segmentUnit(int total) =>
    total > 0 && total < 20 ? 'parts' : 'segments';

/// The unit word for a page-count progress pair (manga pages / novel pages).
String _pageUnit(int total) => total == 1 ? 'page' : 'pages';

/// The progress line for a running task.
///
/// The unit is not a style choice: the backend counts a DIFFERENT thing per
/// media type, and the wire carries only the bare pair. A page count printed
/// as bytes ("13 / 14 B") is nonsense, and a page count with no unit reads
/// as bytes anyway — so the media type decides the word.
String formatDownloadProgress(
  int progress,
  int total,
  proto.DownloadMediaType mediaType,
) {
  final unit = DownloadProgressUnit.forMediaType(mediaType);
  if (unit == DownloadProgressUnit.bytes) {
    return formatProgressBytes(progress, total);
  }
  final word = unit == DownloadProgressUnit.segments
      ? _segmentUnit(total)
      : _pageUnit(total);
  return '$progress / $total $word';
}

/// The TOTAL of a download, in the unit the backend counted it in.
///
/// This is the "how much is this" line, not the "how far along" one: a
/// queued batch says "220 pages", never "0 / 220 pages" (the batch has not
/// started, so a progress pair is a lie) and never "220 B" (a manga batch's
/// total is a page count).
String formatDownloadTotal(int total, proto.DownloadMediaType mediaType) {
  final unit = DownloadProgressUnit.forMediaType(mediaType);
  if (unit == DownloadProgressUnit.bytes) {
    return formatBytes(total);
  }
  // A total of zero is an UNKNOWN total, not "zero pages": the backend has
  // not told the app how many pages the chapter has yet.
  if (total <= 0) return '—';
  final word = unit == DownloadProgressUnit.segments
      ? _segmentUnit(total)
      : _pageUnit(total);
  return '$total $word';
}

DownloadSlotItem _slotFromTask(
  proto.DownloadProgress task,
  DownloadRate? rate,
  Map<String, String> extensionNames,
  String detailUrl,
  Map<String, String> covers,
) {
  final parts = splitTaskTitle(task.title);
  // The slot card shows the SERIES' real poster when the DB has one: the
  // cover is read from the sizes index under this task's own detail url
  // (resolved from the DB row by key upstream). An empty coverUrl keeps
  // the placeholder tile.
  final coverUrl = covers['${task.package}|$detailUrl'] ?? '';
  // The unit matters: a bare "248 / 384" reads as a byte figure, but for an
  // HLS stream the backend counts SEGMENTS (the Go downloader sets `Total:
  // len(playList.Segments)`), so the pair is segments and has to say so.
  // Manga/novel count PAGES the same way (`Total: len(urls)`) — a byte
  // figure there is wrong (12.5 MB of 120 pages makes no sense).
  // The non-HLS line already carries its unit (`248 / 384 MB`).
  final progressText = formatDownloadProgress(
    task.progress,
    task.total,
    task.mediaType,
  );
  return DownloadSlotItem(
    id: '${task.taskId}',
    title: parts.series,
    coverUrl: coverUrl,
    unitLabel: parts.episode,
    extLabel: sourceName(task.package, extensionNames),
    formatLabel: mediaTypeLabel(task.mediaType),
    progress: task.total > 0 ? (task.progress / task.total).clamp(0, 1) : 0,
    metaText: progressText,
    // The rate and the ETA are MEASURED by the app (the backend's progress
    // row carries neither). An HLS task's counter is segments, not bytes,
    // so its rate is not printed as a byte rate.
    rateText: rate == null ? '' : formatDownloadRate(rate.bytesPerSecond),
    etaText: rate?.secondsRemaining == null
        ? ''
        : formatDownloadEta(rate!.secondsRemaining!),
    paused: task.status == proto.DownloadStatus.PAUSED,
    url: task.url,
    category: task.category,
  );
}

/// Every not-yet-finished task, grouped into one batch per series.
List<DownloadQueueBatch> batchesFromActive(
  Iterable<proto.DownloadProgress> active, {
  Map<String, String> extensionNames = const {},
}) {
  final pending = active
      .where(
        (t) =>
            t.status == proto.DownloadStatus.QUEUED ||
            t.status == proto.DownloadStatus.PAUSED ||
            t.status == proto.DownloadStatus.FAILED,
      )
      .toList();

  final grouped =
      <({String package, String series}), List<proto.DownloadProgress>>{};
  for (final task in pending) {
    final parts = splitTaskTitle(task.title);
    grouped
        .putIfAbsent((package: task.package, series: parts.series), () => [])
        .add(task);
  }

  return [
    for (final entry in grouped.entries)
      _batchFromTasks(entry.key.package, entry.value, extensionNames),
  ];
}

/// The media type a batch's total is measured in.
///
/// A batch normally holds one kind of media, so the first task's type is
/// the batch's type. But a series can have an HLS episode and an MP4
/// episode queued at once, and their totals are in DIFFERENT units
/// (segments and bytes) — so a mixed batch is measured in bytes, the only
/// unit the two can be added in.
proto.DownloadMediaType _batchMediaType(List<proto.DownloadProgress> tasks) {
  final types = {for (final task in tasks) task.mediaType};
  return types.length == 1 ? types.first : proto.DownloadMediaType.mp4;
}

DownloadQueueBatch _batchFromTasks(
  String package,
  List<proto.DownloadProgress> tasks,
  Map<String, String> extensionNames,
) {
  final samples = [
    for (final task in tasks.take(3))
      DownloadQueueSample(
        id: '${task.taskId}',
        unit: splitTaskTitle(task.title).episode,
        extLabel: sourceName(task.package, extensionNames),
        formatLabel: mediaTypeLabel(task.mediaType),
        state: task.status == proto.DownloadStatus.FAILED
            ? DownloadQueueSampleState.expired
            : DownloadQueueSampleState.queued,
        sizeBytes: task.mediaType == proto.DownloadMediaType.hls
            ? 0
            : task.total,
        // The queued unit's own total, in the unit the backend counted it in:
        // a manga chapter's total is a PAGE count, so "120 B" would be wrong.
        //
        // An HLS unit has no size to show (its counter is segments), so it
        // keeps the em-dash an unknown size prints as.
        sizeLabel: task.mediaType == proto.DownloadMediaType.hls
            ? ''
            : formatDownloadTotal(task.total, task.mediaType),
        errorText: task.status == proto.DownloadStatus.FAILED
            ? (task.error.isNotEmpty
                  ? task.error
                  : 'download.link_expired'.i18n)
            : null,
        url: task.url,
      ),
  ];
  return DownloadQueueBatch(
    id: '$package|${splitTaskTitle(tasks.first.title).series}',
    title: splitTaskTitle(tasks.first.title).series,
    count: tasks.length,
    // The raw total, in the backend's own counter. The LABEL carries the
    // unit (see below), so this field is the number and the label is how
    // it reads.
    sizeBytes: tasks.fold<int>(0, (sum, t) => sum + t.total),
    // The batch's total, in the unit the backend counted it in. A batch of
    // manga chapters sums PAGES, so the byte formatter would print "240 B"
    // for a two-chapter batch, and an HLS batch sums SEGMENTS.
    //
    // The HLS batch used to carry an EMPTY label, which made the row read
    // "2 items · — · Miruro": an em-dash where a real number belongs. The
    // backend counts an HLS stream's total in segments and
    // formatDownloadTotal knows that unit, so the label is never empty.
    //
    // The unit follows the SUM, not the first task's media type: a batch
    // can mix an HLS episode and an MP4 episode of the same series, and
    // taking the first task's unit labelled a byte sum as
    // "392000778 segments". A mixed batch is measured in bytes, because
    // that is the only unit the two kinds of total can be added in.
    sizeLabel: formatDownloadTotal(
      tasks.fold<int>(0, (sum, t) => sum + t.total),
      _batchMediaType(tasks),
    ),
    extLabel: tasks.map((t) => t.package).toSet().length > 1
        ? '${tasks.map((t) => t.package).toSet().length} sources'
        : sourceName(package, extensionNames),
    formatLabel: mediaTypeLabel(tasks.first.mediaType),
    paused: !tasks.any(
      (t) =>
          t.status == proto.DownloadStatus.DOWNLOADING ||
          t.status == proto.DownloadStatus.CONVERTING,
    ),
    expanded: false,
    issues: tasks.where((t) => t.status == proto.DownloadStatus.FAILED).length,
    samples: samples,
    category: tasks.first.category,
  );
}

/// One finished series per (package, detail url), in the history's order.
///
/// [covers] maps `package|detailUrl` (the same key the groups use) to the
/// cover the DB detail row carries, so the library shows the real poster
/// instead of a placeholder tile.
///
/// [extensionNames] maps a package id to the installed extension's display
/// name, so a row reads "Rawkuma" and not "rawkuma.com". An uninstalled
/// package falls back to the raw id.
List<DownloadLibraryEntry> libraryFromCompleted(
  Iterable<proto.Download> history, {
  required Map<String, int> entrySizes,
  Map<String, String> covers = const {},
  Map<String, String> extensionNames = const {},
}) {
  final completed = history.where(
    (d) => d.status == proto.DownloadStatus.COMPLETED,
  );
  final grouped = <String, List<proto.Download>>{};
  for (final download in completed) {
    grouped
        .putIfAbsent('${download.package}|${download.detailUrl}', () => [])
        .add(download);
  }

  // Backend order is the newest-first the history page already serves; the
  // size order is the library screen's own sort mode, not the adapter's.
  return [
    for (final entry in grouped.entries)
      _libraryEntryFromGroup(
        entry.key,
        entry.value,
        entrySizes,
        covers[entry.key],
        extensionNames,
      ),
  ];
}

DownloadLibraryEntry _libraryEntryFromGroup(
  String key,
  List<proto.Download> downloads,
  Map<String, int> entrySizes,
  String? cover,
  Map<String, String> extensionNames,
) {
  final parts = splitTaskTitle(downloads.first.title);
  final packages = downloads.map((d) => d.package).toSet();
  final types = downloads.map((d) => d.mediaType).toSet();
  // The extension's DISPLAY NAME from the installed metadata; the raw
  // package id is the fallback for a source that is no longer installed.
  final primaryName = sourceName(downloads.first.package, extensionNames);
  return DownloadLibraryEntry(
    id: key,
    title: parts.series,
    coverUrl: cover ?? '',
    extLabel: downloads.first.package,
    extDisplay: packages.length > 1
        ? '$primaryName +${packages.length - 1}'
        : primaryName,
    formatLabel: types.length > 1
        ? 'download.format_mixed'.i18n
        : mediaTypeLabel(downloads.first.mediaType),
    countLabel: _countLabelFor(downloads.first.category, downloads.length),
    sizeBytes: entrySizes[key] ?? 0,
    category: downloads.first.category,
  );
}

/// The unit word a series' count is measured in. Shared with the queue rows
/// so the hub and the library never disagree about what a batch is counting.
String _countLabelFor(proto.DownloadCategory category, int count) =>
    downloadUnitLabel(category, count);

/// The episodes of one series: finished rows plus the ones still in flight,
/// in the order the backend reports them.
OfflineSeriesSummary seriesFromGroup({
  required String title,
  required Iterable<proto.Download> downloads,
  required Map<String, int> entrySizes,
  String coverUrl = '',
  Map<String, String> extensionNames = const {},
}) {
  final rows = downloads
      .where(
        (d) =>
            d.status == proto.DownloadStatus.COMPLETED ||
            d.status == proto.DownloadStatus.QUEUED ||
            d.status == proto.DownloadStatus.PAUSED ||
            d.status == proto.DownloadStatus.CONVERTING ||
            d.status == proto.DownloadStatus.FAILED,
      )
      .toList();

  final episodes = [
    for (var i = 0; i < rows.length; i++)
      _episodeFromRow(i, rows[i], entrySizes, extensionNames),
  ];
  final savedBytes = episodes.fold<int>(0, (sum, e) => sum + e.savedBytes);
  final queuedBytes = episodes
      .where((e) => e.state != OfflineEpisodeState.downloaded)
      .fold<int>(0, (sum, e) => sum + e.totalBytes);
  return OfflineSeriesSummary(
    title: title,
    coverUrl: coverUrl,
    seriesName: title,
    // The summary card's source line names the extension the way the user
    // knows it; the raw id is the fallback for an uninstalled source.
    extLabel: rows.isEmpty
        ? ''
        : sourceName(rows.first.package, extensionNames),
    formatLabel: rows.isEmpty
        ? '—'
        : rows.map((d) => d.mediaType).toSet().length > 1
        ? 'download.format_mixed'.i18n
        : mediaTypeLabel(rows.first.mediaType),
    savedBytes: savedBytes,
    queuedBytes: queuedBytes,
    episodes: episodes,
  );
}

OfflineEpisodeItem _episodeFromRow(
  int index,
  proto.Download download,
  Map<String, int> entrySizes,
  Map<String, String> extensionNames,
) {
  final parts = splitTaskTitle(download.title);
  final num = _episodeNum(parts.episode, index);
  final bytes = entrySizes['${download.id}'] ?? 0;
  // A page-list task's progress pair is the page count the backend fetched
  // (`progress` is [done, total] on the row), so the row knows how many pages
  // the chapter has. A video row's pair is bytes and is ignored here.
  final isPage = isPageMediaType(download.mediaType);
  final pagesDone = isPage && download.progress.isNotEmpty
      ? download.progress.first
      : 0;
  final pagesTotal = isPage && download.progress.length > 1
      ? download.progress[1]
      : 0;
  return OfflineEpisodeItem(
    id: '${download.id}',
    num: num,
    // The bare ordinal the mobile detail page leads its rows with. It is
    // taken from the source's own number when there is one, so a series
    // whose episodes are numbered out of order still reads right.
    ordinal: _episodeOrdinal(parts.episode, index),
    title: parts.episode,
    extLabel: sourceName(download.package, extensionNames),
    formatLabel: mediaTypeLabel(download.mediaType),
    state: switch (download.status) {
      proto.DownloadStatus.COMPLETED => OfflineEpisodeState.downloaded,
      proto.DownloadStatus.FAILED => OfflineEpisodeState.expired,
      _ => OfflineEpisodeState.queued,
    },
    watched: false,
    savedBytes: download.status == proto.DownloadStatus.COMPLETED ? bytes : 0,
    totalBytes: download.status == proto.DownloadStatus.COMPLETED ? bytes : 0,
    mediaType: download.mediaType,
    pagesDone: pagesDone,
    pagesTotal: pagesTotal,
  );
}

/// Pulls a leading `Ep N` / `Ch N` / `Vol N` prefix out of an episode label so
/// the row badge reads like the mock's; falls back to a positional number.
final _episodeNumberPattern = RegExp(
  r'^(Ep|Ch|Chapter|Vol|Volume)\s*\.?\s*(\d+)',
  caseSensitive: false,
);

String _episodeNum(String label, int index) {
  final match = _episodeNumberPattern.firstMatch(label);
  if (match != null) return '${match.group(1)} ${match.group(2)}';
  return '#${index + 1}';
}

/// The zero-padded bare ordinal of an episode: `07`.
///
/// It prefers the number the source carries and falls back to the row's
/// position, which is what the mobile detail page's prefix box shows.
String? _episodeOrdinal(String label, int index) {
  final match = _episodeNumberPattern.firstMatch(label);
  final number = match != null ? int.tryParse(match.group(2)!) : null;
  return (number ?? index + 1).toString().padLeft(2, '0');
}
