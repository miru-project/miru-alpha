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
// The series-identity helpers live in the provider layer so the download
// provider can use them without importing the UI; the adapters re-export
// them for the screens that already import this file.
import 'package:miru_alpha/provider/download/download_series_identity.dart';

export 'package:miru_alpha/provider/download/download_series_identity.dart'
    show detailUrlForSeries, seriesAndEpisodeOf, seriesTitleOf, splitTaskTitle;
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/network/download_wifi_gate.dart';
import 'package:miru_alpha/utils/network/network_type.dart';
import 'package:miru_alpha/utils/download/size_format.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';
import 'package:miru_alpha/utils/download/progress_unit.dart';

/// The live tasks of one detail entry (batch) id.
///
/// The batch id is `package|detailUrl` — the same key the scheduler speaks
/// (one running task per detail entry) — so every screen that acts on a
/// batch resolves its tasks through this one function instead of repeating
/// the join. Tasks without a detail url fall back to the title-derived
/// series key, matching [detailEntryKeyOf].
List<proto.DownloadProgress> tasksForBatch(
  Iterable<proto.DownloadProgress> active,
  String batchId,
) => [
  for (final task in active)
    if (detailEntryKeyOf(task) == batchId) task,
];

/// [batches] re-ordered by where their tasks sit in [order].
///
/// The drag is the user's statement about the queue, so the visible list has
/// to follow the order the user made — not a category merge that puts every
/// running card back on top, which is what made a drop snap straight back.
/// [order] is the provider's ordered task list (`state.active`).
///
/// A batch whose tasks are all gone (or unknown) keeps its place at the end,
/// so a new batch never jumps the queue.
List<DownloadQueueBatch> orderedByTask(
  List<DownloadQueueBatch> batches,
  List<proto.DownloadProgress> order,
) {
  if (batches.length < 2 || order.isEmpty) return batches;
  int anchorOf(DownloadQueueBatch batch) {
    for (var i = 0; i < order.length; i++) {
      if (detailEntryKeyOf(order[i]) == batch.id) return i;
    }
    return order.length + batches.indexOf(batch);
  }

  final sorted = [...batches];
  sorted.sort((a, b) => anchorOf(a).compareTo(anchorOf(b)));
  return sorted;
}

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
/// The line always names the ACTIVE policy: the strip is the policy's
/// readout, so it must follow the setting, not assume wifi-only (a policy
/// flipped to `both` in the sheet kept the strip saying "Wi-Fi only" while
/// the queue ran — the stale label the user reported). When the gate is
/// HOLDING the queue the text says that instead — a row reading "N queued"
/// above a queue that is not moving is the confusion this strip exists to
/// prevent.
String guardrailSummaryFor(
  int queued, {
  bool waitingForNetwork = false,
  DownloadNetworkPolicy? policy,
  String? grouped,
}) {
  if (waitingForNetwork) {
    return 'download.guardrail_holding'.i18n.fill({
      'policy': downloadNetworkPolicyName(policy),
    });
  }
  return 'download.guardrail_policy_queued'.i18n.fill({
    'policy': downloadNetworkPolicyName(policy),
    'count': grouped ?? '$queued',
  });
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

/// The new design's strip line: what the queue still owes, as "~X
/// needed". Rendered beside the free budget, amber when the two cross.
String guardrailNeededFor(int neededBytes) =>
    'download.guardrail_needed'.i18n.fill({'size': formatBytes(neededBytes)});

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
bool isPageTask(proto.DownloadProgress task) => isPageMediaType(task.mediaType);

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
  // A PAUSED task IS a slot card: a paused download stays in the Downloading
  // section with its pause state rendered (held figures, resume button)
  // where the user left it — pausing never moves work to the queue below,
  // and the queue lists only the work that is WAITING for a slot. The
  // paused sibling of a RUNNING series keeps counting toward that series'
  // badge and naming its next unit.
  // The DB download row IS the link between a live task and its series
  // detail: both carry the same (package, key), and the row carries the
  // detailUrl the cover lookup needs. Index it once instead of matching per
  // task — a task without a DB row falls back to the title heuristic.
  final detailUrlByKey = <String, String>{
    for (final row in history)
      if (row.detailUrl.isNotEmpty) '${row.package}|${row.key}': row.detailUrl,
  };
  // The slot card's series badge (`12/1012`) counts the WHOLE series: the
  // finished rows the history carries plus the units the queue still holds.
  // Grouping the siblings once keeps the per-task lookups O(1).
  final historyDone = <String, int>{};
  final queuedBySeries = <String, List<proto.DownloadProgress>>{};
  for (final task in active) {
    // A PAUSED sibling of a running series is one of its WAITING units: the
    // app holds a series to one episode in flight, so the sibling parked
    // behind the running one is the next to start. It counts toward the
    // badge and names the slot's next unit.
    if (task.status == proto.DownloadStatus.QUEUED ||
        task.status == proto.DownloadStatus.PAUSED) {
      queuedBySeries.putIfAbsent(detailEntryKeyOf(task), () => []).add(task);
    }
  }
  for (final row in history) {
    if (row.status != proto.DownloadStatus.COMPLETED) continue;
    final series = seriesTitleOf(row.title, package: row.package, key: row.key);
    historyDone[series] = (historyDone[series] ?? 0) + 1;
  }
  // ONE slot card per DETAIL ENTRY, not per running task.
  //
  // A detail's download entries are its units, and the card speaks for the
  // DETAIL: the scheduler holds one running task per detail entry, so a
  // second entry of the same detail never runs at the same time — the card
  // is built from the entry's RUNNING unit and counts the rest in its
  // badge.
  final runningBySeries = <String, List<proto.DownloadProgress>>{};
  for (final task in active) {
    if (task.status != proto.DownloadStatus.DOWNLOADING &&
        task.status != proto.DownloadStatus.CONVERTING &&
        task.status != proto.DownloadStatus.PAUSED) {
      continue;
    }
    runningBySeries.putIfAbsent(detailEntryKeyOf(task), () => []).add(task);
  }
  return [
    for (final entry in runningBySeries.entries)
      _slotFromTask(
        entry.value.first,
        rates[entry.value.first.taskId],
        extensionNames,
        entry.value.first.detailUrl.isNotEmpty
            ? entry.value.first.detailUrl
            : detailUrlByKey['${entry.value.first.package}|${entry.value.first.key}'] ??
                  '',
        covers,
        historyDone,
        queuedBySeries,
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
  Map<String, int> historyDone,
  Map<String, List<proto.DownloadProgress>> queuedBySeries,
) {
  // The identity comes from the task KEY when it is available: the title
  // joins its segments with a dash, so an episode named `episode-1` cannot
  // be recovered from the title alone (the dash split cuts inside it and
  // leaves `episode` glued to the series).
  final identity = seriesAndEpisodeOf(
    task.title,
    package: task.package,
    key: task.key,
  );
  final parts = (series: identity.series, episode: identity.episode);
  final series = identity.series;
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
  // The next unit the slot will start: the first queued sibling of the same
  // detail entry, sized in the unit the backend counted it in. An HLS
  // sibling has no byte size (its counter is segments), so its label is the
  // unit alone.
  final siblings =
      queuedBySeries[detailEntryKeyOf(task)] ??
      const <proto.DownloadProgress>[];
  final next = siblings.isEmpty ? null : siblings.first;
  String nextLabel() {
    if (next == null) return '';
    final unit = seriesAndEpisodeOf(
      next.title,
      package: next.package,
      key: next.key,
    ).episode;
    final size = next.mediaType == proto.DownloadMediaType.hls
        ? ''
        : formatDownloadTotal(next.total, next.mediaType);
    return size.isEmpty ? unit : '$unit · $size';
  }

  // A CONVERTING task's progress pair is FROZEN at its final value: FFmpeg
  // emits no ticks, so the slot's meta line would sit at `34 / 34 MB` for
  // the whole conversion and read as a hung transfer. The state word says
  // what is happening instead — the pair carries nothing new while the
  // conversion runs.
  final converting = task.status == proto.DownloadStatus.CONVERTING;
  // The rate and the ETA are MEASURED by the app (the backend's progress
  // row carries neither). An HLS task's counter is segments, not bytes,
  // so its rate is not printed as a byte rate.
  final rateText = rate == null ? '' : formatDownloadRate(rate.bytesPerSecond);
  final etaText = rate?.secondsRemaining == null
      ? ''
      : formatDownloadEta(rate!.secondsRemaining!);
  // The design splits the two strings the old code printed IDENTICALLY:
  // the card's meta row carries the figures + the ETA ("37 / 0 segments ·
  // 44s left"), while the detail panel's Transfer row carries the same
  // figures + the speed — so the expanded panel no longer repeats the
  // collapsed row verbatim (the "37 / 0 segments" twice in 150px that the
  // expanded panel existed to avoid).
  final slotMetaText = converting
      ? 'download.status.converting'.i18n
      : (etaText.isEmpty ? progressText : '$progressText · $etaText');
  final slotTransferLabel = rateText.isEmpty
      ? progressText
      : '$progressText · $rateText';

  return DownloadSlotItem(
    id: '${task.taskId}',
    title: series,
    package: task.package,
    // The card's queue identity: the entry key the grouping above used, so
    // batch-level actions resolve their tasks with the SAME match the
    // adapter grouped by (a recomposed `package|title` matched nothing).
    batchId: detailEntryKeyOf(task),
    coverUrl: coverUrl,
    unitLabel: parts.episode,
    extLabel: sourceName(task.package, extensionNames),
    formatLabel: mediaTypeLabel(task.mediaType),
    progress: task.total > 0 ? (task.progress / task.total).clamp(0, 1) : 0,
    metaText: slotMetaText,
    rateText: rateText,
    etaText: etaText,
    paused: task.status == proto.DownloadStatus.PAUSED,
    url: task.url,
    category: task.category,
    unitTitle: '',
    transferLabel: slotTransferLabel,
    nextUnitLabel: nextLabel(),
    // The series badge counts the whole series: rows already on disk plus
    // the units still queued behind this one. No history match keeps the
    // pair 0/0, which the card omits rather than printing.
    batchDone: historyDone[series] ?? 0,
    batchTotal: (historyDone[series] ?? 0) + siblings.length + 1,
    // The progress row carries no per-series byte budget, so the "N GB
    // left" figure has nothing real to compute from — the card keeps the
    // em-dash an unknown size prints as.
    batchRemainingText: '',
  );
}

/// Every not-yet-finished task, grouped into one batch per series.
///
/// A RUNNING task is the slot cards' row and stays out of the batches — the
/// hub's Up Next and the queue must not show it twice. [rates] feeds the
/// running units a caller keeps separately (the full-queue expanded sheet
/// stamps the live sample on its window); a collapsed batch ignores it.
List<DownloadQueueBatch> batchesFromActive(
  Iterable<proto.DownloadProgress> active, {
  Map<String, String> extensionNames = const {},
  Map<int, DownloadRate> rates = const {},
}) {
  // PAUSED is NOT queue work: a paused download is a SLOT CARD in the
  // Downloading section (its pause state rendered where the user left
  // it), so listing it here too would show the same work in both blocks.
  // The queue holds only the work WAITING for a slot — which is exactly
  // why Up Next has content only while the slots are full.
  //
  // The rule covers the whole ENTRY, not the single task the user paused:
  // one detail entry's episodes share the entry, so an entry the user
  // paused is held work even when it still carries queued siblings —
  // those siblings are the paused card's badge in the Downloading
  // section, not a second row below. A batch holding ANY paused task is
  // therefore kept out of the queue list.
  final held = <String>{
    for (final task in active)
      if (task.status == proto.DownloadStatus.PAUSED) detailEntryKeyOf(task),
  };
  return _batchesFrom(
    active,
    (t) =>
        (t.status == proto.DownloadStatus.QUEUED ||
            t.status == proto.DownloadStatus.FAILED) &&
        !held.contains(detailEntryKeyOf(t)),
    extensionNames: extensionNames,
    rates: rates,
  );
}

/// Which slot cards fit under the cap, and which paused cards overflow it.
///
/// The Downloading section may show AT MOST [cap] cards. Running cards are
/// always admitted first; paused cards fill what is left, in their incoming
/// order. Any paused card that does not fit is returned as overflow — the
/// caller lists those in Up Next as paused rows, where the user can resume
/// them, instead of inflating the Downloading section past the cap the user
/// set.
({List<DownloadSlotItem> shown, List<DownloadSlotItem> overflow})
downloadingWithinCap(Iterable<DownloadSlotItem> slots, int cap) {
  final running = <DownloadSlotItem>[], paused = <DownloadSlotItem>[];
  for (final slot in slots) {
    (slot.paused ? paused : running).add(slot);
  }
  // A RUNNING card is never dropped — the cap is enforced by the backend,
  // so the running count should already be within it; if it is not,
  // hiding a live transfer is worse than showing an extra card.
  final admittedPaused = paused
      .take((cap - running.length).clamp(0, paused.length))
      .toList();
  final admitted = {...running, ...admittedPaused};
  final shown = [
    for (final slot in slots)
      if (admitted.contains(slot)) slot,
  ];
  final overflow = paused.skip(admittedPaused.length).toList();
  return (shown: shown, overflow: overflow);
}

/// The HELD batches: the entries the user paused.
///
/// Held work belongs to the Downloading section on the hub, so the queue
/// adapters never list it. The full queue is the screen that lists
/// EVERYTHING, though — a paused entry with no queue row anywhere else
/// would vanish from it entirely — so it merges these back, marked
/// paused, behind the waiting batches.
List<DownloadQueueBatch> heldBatchesFromActive(
  Iterable<proto.DownloadProgress> active, {
  Map<String, String> extensionNames = const {},
  Map<int, DownloadRate> rates = const {},
}) {
  // The held ENTRY, not the held task: everything the entry is still
  // holding (the paused unit, its queued siblings, its failed ones) rides
  // the one batch, so the full queue's expanded card shows the whole
  // picture and the Issues tab still sees a failed sibling of a paused
  // entry. The running unit stays with the slot cards, as always.
  final held = <String>{
    for (final task in active)
      if (task.status == proto.DownloadStatus.PAUSED) detailEntryKeyOf(task),
  };
  return _batchesFrom(
    active,
    (t) =>
        held.contains(detailEntryKeyOf(t)) &&
        t.status != proto.DownloadStatus.DOWNLOADING &&
        t.status != proto.DownloadStatus.CONVERTING,
    extensionNames: extensionNames,
    rates: rates,
  );
}

/// Groups [active]'s pending tasks into one batch per detail entry.
List<DownloadQueueBatch> _batchesFrom(
  Iterable<proto.DownloadProgress> active,
  bool Function(proto.DownloadProgress) pending, {
  required Map<String, String> extensionNames,
  Map<int, DownloadRate> rates = const {},
}) {
  final grouped = <String, List<proto.DownloadProgress>>{};
  for (final task in active.where(pending)) {
    grouped.putIfAbsent(detailEntryKeyOf(task), () => []).add(task);
  }
  return [
    for (final entry in grouped.entries)
      _batchFromTasks(entry.key, entry.value, extensionNames, rates: rates),
  ];
}

/// The RUNNING tasks grouped into one batch per series and numbered by
/// slot, slot 1 first.
///
/// The full queue lists the running batches ahead of the waiting ones — a
/// download the user started is the thing they came to watch — so the view
/// merges these ahead of [batchesFromActive]'s output. The slot number is
/// the ordinal of the series' first running task in the list order the
/// backend emits, which is priority order.
List<DownloadQueueBatch> runningBatchesFromActive(
  Iterable<proto.DownloadProgress> active, {
  Map<String, String> extensionNames = const {},
  Map<int, DownloadRate> rates = const {},
}) {
  final running = <String, List<proto.DownloadProgress>>{};
  for (final task in active) {
    if (task.status != proto.DownloadStatus.DOWNLOADING &&
        task.status != proto.DownloadStatus.CONVERTING) {
      continue;
    }
    running.putIfAbsent(detailEntryKeyOf(task), () => []).add(task);
  }
  var slot = 0;
  return [
    for (final entry in running.entries)
      () {
        slot += 1;
        return _batchFromTasks(
          entry.key,
          entry.value,
          extensionNames,
          rates: rates,
        ).copyWith(
          slotNumber: slot,
          downloadingCount: entry.value.length,
          // The slot batches open expanded: the running unit is the row
          // the user is looking for, and the waiting tail stays one tap
          // away inside the same card.
          expanded: true,
        );
      }(),
  ];
}

/// Merges the slotted (running) batches with the queued ones.
///
/// A series whose running unit and queued units belong to the same detail
/// entry is ONE card — the running unit leads the sheet, the queued units
/// follow it. Batches the backend knows only as running come through
/// untouched, and every waiting batch keeps its relative order.
///
/// [order] is the provider's ordered task list (`state.active`): when it is
/// given, the merged list is re-ordered by it, so the order the user dragged
/// survives the merge. Without it the running batches lead (the convention
/// the merge was built for), and a drag would snap straight back.
///
/// The merged count sums both sides; the merged size keeps the QUEUED
/// side's label when there is one, because the two sides count different
/// units (pages vs bytes vs segments) and only the queued label is a
/// single, self-consistent unit.
List<DownloadQueueBatch> mergeSlottedBatches(
  List<DownloadQueueBatch> slotted,
  List<DownloadQueueBatch> queued, {
  List<proto.DownloadProgress> order = const [],
}) {
  // Without a caller order, keep the deterministic convention: the running
  // batches lead, the waiting ones follow in their own order.
  final merged = slotted.isEmpty ? queued : _mergeByBatchId(slotted, queued);
  return orderedByTask(merged, order);
}

List<DownloadQueueBatch> _mergeByBatchId(
  List<DownloadQueueBatch> slotted,
  List<DownloadQueueBatch> queued,
) {
  if (slotted.isEmpty) return queued;
  final waiting = {for (final batch in queued) batch.id: batch};
  final merged = <DownloadQueueBatch>[];
  for (final slot in slotted) {
    final rest = waiting.remove(slot.id);
    if (rest == null) {
      merged.add(slot);
      continue;
    }
    merged.add(
      rest.copyWith(
        count: rest.count + slot.count,
        sizeBytes: rest.sizeBytes + slot.sizeBytes,
        samples: [...slot.samples, ...rest.samples],
        downloadingCount: slot.downloadingCount,
        slotNumber: slot.slotNumber,
        expanded: true,
        // A card whose entry has something RUNNING is running, whatever
        // the held side merged into it says — the paused sibling rides
        // along as one of the card's samples, not as the card's state.
        paused: rest.paused && slot.downloadingCount == 0,
      ),
    );
  }
  merged.addAll(waiting.values);
  return merged;
}

/// The live sample for a batch's RUNNING unit, or null when none of
/// [running] belongs to the batch.
///
/// The full-queue's expanded sheet renders a real transfer row for the
/// unit the slots are feeding: the adapter maps it once here rather than
/// rebuilding the sample shape at the widget.
DownloadQueueSample? liveSampleFor(
  Iterable<proto.DownloadProgress> running,
  DownloadQueueBatch batch, {
  Map<String, String> extensionNames = const {},
  Map<int, DownloadRate> rates = const {},
}) {
  for (final task in running) {
    if (detailEntryKeyOf(task) != batch.id) {
      continue;
    }
    final sample = _sampleFromTask(task, 0, rates, extensionNames);
    return sample.copyWith(ordinal: 1);
  }
  return null;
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
  String batchId,
  List<proto.DownloadProgress> tasks,
  Map<String, String> extensionNames, {
  Map<int, DownloadRate> rates = const {},
}) {
  final samples = [
    for (final (position, task) in tasks.indexed.take(3))
      _sampleFromTask(task, position + 1, rates, extensionNames),
  ];
  final series = seriesTitleOf(
    tasks.first.title,
    package: tasks.first.package,
    key: tasks.first.key,
  );
  return DownloadQueueBatch(
    id: batchId,
    title: series,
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
        : sourceName(tasks.first.package, extensionNames),
    formatLabel: mediaTypeLabel(tasks.first.mediaType),
    // The batch is held when the user PAUSED it. "Nothing of mine is
    // running" is true of every waiting batch too, and reading that as
    // "paused" put a Paused badge on a card whose episode was mid-flight
    // whenever the waiting side merged into a running one.
    paused: tasks.any((t) => t.status == proto.DownloadStatus.PAUSED),
    expanded: false,
    issues: tasks.where((t) => t.status == proto.DownloadStatus.FAILED).length,
    samples: samples,
    category: tasks.first.category,
  );
}

/// One expanded row, from a live task.
///
/// The backend holds a RUNNING task out of the batch (the slot cards own
/// it), so the samples a collapsed batch hands over are queued/failed rows.
/// A caller that keeps its own running task can stamp the LIVE state on the
/// copy the expanded sheet renders — the identity fields (id, url, ext,
/// format) all survive the copy, so the row's callbacks still resolve.
DownloadQueueSample _sampleFromTask(
  proto.DownloadProgress task,
  int ordinal,
  Map<int, DownloadRate> rates,
  Map<String, String> extensionNames,
) {
  final rate = rates[task.taskId];
  final progress = task.total > 0
      ? (task.progress / task.total).clamp(0.0, 1.0)
      : 0.0;
  return DownloadQueueSample(
    id: '${task.taskId}',
    // The episode label comes from the task KEY when it is available: the
    // title's dash split cuts inside an episode name that contains a dash
    // (`episode-1` reads as `1`).
    unit: seriesAndEpisodeOf(
      task.title,
      package: task.package,
      key: task.key,
    ).episode,
    extLabel: sourceName(task.package, extensionNames),
    formatLabel: mediaTypeLabel(task.mediaType),
    state: switch (task.status) {
      proto.DownloadStatus.FAILED => DownloadQueueSampleState.expired,
      // CONVERSION is its own state, not a downloading one: FFmpeg emits no
      // progress ticks, so a converting task mapped onto `downloading` froze
      // at `100% · 34/34 · 0 MB/s` for the whole conversion and read as a
      // hung transfer. The row widget renders this state as a quiet line —
      // the state word on the title, no bar, percent or rate.
      proto.DownloadStatus.CONVERTING => DownloadQueueSampleState.converting,
      proto.DownloadStatus.DOWNLOADING => DownloadQueueSampleState.downloading,
      _ => DownloadQueueSampleState.queued,
    },
    sizeBytes: task.mediaType == proto.DownloadMediaType.hls ? 0 : task.total,
    // The queued unit's own total, in the unit the backend counted it in:
    // a manga chapter's total is a PAGE count, so "120 B" would be wrong.
    //
    // An HLS unit has no size to show (its counter is segments), so it
    // keeps the em-dash an unknown size prints as.
    sizeLabel: task.mediaType == proto.DownloadMediaType.hls
        ? ''
        : formatDownloadTotal(task.total, task.mediaType),
    errorText: task.status == proto.DownloadStatus.FAILED
        ? (task.error.isNotEmpty ? task.error : 'download.link_expired'.i18n)
        : null,
    url: task.url,
    ordinal: ordinal,
    progress: progress,
    transferLabel: formatDownloadProgress(
      task.progress,
      task.total,
      task.mediaType,
    ),
    rateLabel: rate == null ? '' : formatDownloadRate(rate.bytesPerSecond),
  );
}

/// A batch's window of sample rows for the expanded sheet, positioned
/// inside [start, start + windowSize).
///
/// The real samples (the ones the slots feed) sit at their own ordinals; a
/// window position they do not cover renders a QUEUED PLACEHOLDER built
/// from the batch's own source/format — it says what the row IS (queued,
/// this batch's shape), never a fabricated progress or size. Copying a
/// real row as the template (`template.copyWith(unit: …)`) cloned the
/// downloading unit's state onto positions the backend had not started,
/// so the window claimed several transfers were running at once.
List<DownloadQueueSample> batchWindowSamples(
  DownloadQueueBatch batch,
  int start,
  int windowSize,
) {
  final end = (start + windowSize - 1).clamp(1, batch.count);
  return [
    for (var position = start; position <= end; position++)
      batch.samples.firstWhere(
        (s) => s.ordinal == position,
        orElse: () => DownloadQueueSample(
          id: 'window-$position',
          unit: windowUnitLabel(batch, position),
          extLabel: batch.extLabel,
          formatLabel: batch.formatLabel,
          state: DownloadQueueSampleState.queued,
          sizeBytes: 0,
          ordinal: position,
        ),
      ),
  ];
}

/// The unit label a range-window row prints at [position].
///
/// The batch's own unit word (`Ep`, `Ch`, `Vol`) carries over so a manga
/// window never reads "Ep 150". The NUMBER CONTINUES the covered rows'
/// numbering, it does not restart from 1: the covered rows print the real
/// units the backend reports (`Ep 1005` at position 2 when episode 1005 is
/// second in the batch), so a placeholder that printed "Ep 2" at position
/// 2 contradicted the row above it — the window read 1004, 1005, 1006,
/// then restarted at 4. The nearest covered sample with a parseable unit
/// number anchors the offset (its ordinal -> its number); with no anchor
/// the row falls back to the bare rank the `#N` suffix already prints.
String windowUnitLabel(DownloadQueueBatch batch, int position) {
  final numbered = RegExp(
    r'^(Ep|Ch|Chapter|Vol|Volume)\s*\.?\s*(\d+)',
    caseSensitive: false,
  );
  for (final sample in batch.samples) {
    final match = numbered.firstMatch(sample.unit);
    final number = match == null ? null : int.tryParse(match.group(2)!);
    if (number == null) continue;
    // A sample whose ordinal is null (a hand-built fixture) anchors at
    // position 1, the shape the fixtures and the pre-ordinal builds used.
    final ordinal = sample.ordinal;
    final anchor = ordinal == null || ordinal <= 0 ? 1 : ordinal;
    final shifted = number + (position - anchor);
    if (shifted < 1) continue;
    final word = match!.group(1)!;
    return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
        ' $shifted';
  }
  return '#$position';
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
    grouped.putIfAbsent(detailEntryKeyOfRow(download), () => []).add(download);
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
  // The series name prefers the exact split (the row key carries the
  // group segment); same rule as the live-task adapters, so a queue card
  // and its finished library row can never disagree about the name.
  final series = seriesTitleOf(
    downloads.first.title,
    package: downloads.first.package,
    key: downloads.first.key,
  );
  final packages = downloads.map((d) => d.package).toSet();
  final types = downloads.map((d) => d.mediaType).toSet();
  // The extension's DISPLAY NAME from the installed metadata; the raw
  // package id is the fallback for a source that is no longer installed.
  final primaryName = sourceName(downloads.first.package, extensionNames);
  return DownloadLibraryEntry(
    id: key,
    title: series,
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
///
/// [active] carries the LIVE queue state for the same rows: a row the backend
/// still holds as a task (queued, downloading, paused, converting) is stamped
/// with its real progress, because the stored row's counters stop moving the
/// moment the task left the DB write behind. Without it a running episode
/// rendered as a bare "Queued" row with no bar.
OfflineSeriesSummary seriesFromGroup({
  required String title,
  required Iterable<proto.Download> downloads,
  required Map<String, int> entrySizes,
  String coverUrl = '',
  Map<String, String> extensionNames = const {},
  Iterable<proto.DownloadProgress> active = const [],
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

  // One live task per (package, key) — the pair the download sheet files both
  // the task and its history row under.
  final liveByKey = <String, proto.DownloadProgress>{
    for (final task in active)
      if (task.status != proto.DownloadStatus.COMPLETED &&
          task.status != proto.DownloadStatus.CANCELLED)
        '${task.package}|${task.key}': task,
  };

  final episodes = [
    for (var i = 0; i < rows.length; i++)
      _episodeFromRow(
        i,
        rows[i],
        entrySizes,
        extensionNames,
        liveByKey['${rows[i].package}|${rows[i].key}'],
      ),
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
  proto.DownloadProgress? live,
) {
  final parts = seriesAndEpisodeOf(
    download.title,
    package: download.package,
    key: download.key,
  );
  final num = _episodeNum(parts.episode, index);
  final bytes = entrySizes['${download.id}'] ?? 0;
  final completed = download.status == proto.DownloadStatus.COMPLETED;
  final isPage = isPageMediaType(download.mediaType);
  // A page-list task's progress pair is the page count the backend fetched
  // (`progress` is [done, total] on the row), so the row knows how many pages
  // the chapter has. A video row's pair is bytes and is ignored here.
  // A LIVE task carries the fresher pair, so the running row's bar and
  // percent follow the transfer instead of the last DB write.
  final pagesDone = isPage
      ? (live?.progress ?? (download.progress.isNotEmpty
            ? download.progress.first
            : 0))
      : 0;
  final pagesTotal = isPage
      ? (live != null && live.total > 0
            ? live.total
            : (download.progress.length > 1
                  ? download.progress[1]
                  : 0))
      : 0;
  // The stored row's counter is [done, total] for every media type (see the
  // backend's SyncDB), so a queued row can say "384 MB" before it starts.
  // A live task's own pair wins while it runs.
  final rowTotal = download.progress.length > 1 ? download.progress[1] : 0;
  // The LIVE task's status is the truth while one exists: the stored row
  // lags (the scheduler re-queues a task long before the row is rewritten),
  // so a row that says "Queued" for a transferring episode — or "Paused"
  // for one the scheduler restarted — would render the wrong state and the
  // wrong control.
  final status = live?.status ?? download.status;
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
    state: switch (status) {
      proto.DownloadStatus.COMPLETED => OfflineEpisodeState.downloaded,
      proto.DownloadStatus.FAILED => OfflineEpisodeState.expired,
      // A transfer the backend holds (or held, before the app saw the task
      // again) is DOWNLOADING — with its bar and its pause control — even
      // when the stored row is only "Queued": the scheduler parks a task as
      // QUEUED until a slot frees, and a row that said "Queued" for a
      // transferring episode offered no way to stop it.
      proto.DownloadStatus.PAUSED ||
      proto.DownloadStatus.CONVERTING ||
      proto.DownloadStatus.DOWNLOADING =>
        OfflineEpisodeState.downloading,
      _ => OfflineEpisodeState.queued,
    },
    watched: false,
    paused: status == proto.DownloadStatus.PAUSED,
    savedBytes: completed
        ? bytes
        : live != null
        ? live.progress
        : 0,
    // A live task's total is in the unit the backend counts (bytes for MP4,
    // segments for HLS, pages for manga); the formatter reads the media type,
    // so the raw number is what belongs here.
    totalBytes: completed
        ? bytes
        : live != null
        ? live.total
        : rowTotal,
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
