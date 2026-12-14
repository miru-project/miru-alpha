import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/core/i18n.dart';

/// Sort orders the offline library cycles through.
enum LibrarySort {
  newest,
  az,
  size;

  String get label => switch (this) {
    LibrarySort.newest => 'download.sort_newest'.i18n,
    LibrarySort.az => 'download.sort_az'.i18n,
    LibrarySort.size => 'download.sort_size'.i18n,
  };
}

/// Media-type facet shared by the downloads hub chips and the offline
/// library chips.
enum DownloadMediaFilter {
  all,
  video,
  manga,
  novel;

  static DownloadMediaFilter fromCategory(proto.DownloadCategory category) =>
      switch (category) {
        proto.DownloadCategory.video => DownloadMediaFilter.video,
        proto.DownloadCategory.manga => DownloadMediaFilter.manga,
        proto.DownloadCategory.novel => DownloadMediaFilter.novel,
        _ => DownloadMediaFilter.all,
      };
}

/// Per-episode state inside an offline series, mirroring the mock's four
/// row states.
enum OfflineEpisodeState { downloaded, downloading, queued, expired }

/// One queued/failed unit inside a batch.
class DownloadQueueSample {
  const DownloadQueueSample({
    required this.id,
    required this.unit,
    required this.extLabel,
    required this.formatLabel,
    required this.state,
    required this.sizeBytes,
    this.errorText,
    this.url = '',
    this.sizeLabel = '',
    this.ordinal,
    this.title = '',
    this.progress = 0,
    this.transferLabel = '',
    this.transferDetail = '',
    this.rateLabel = '',
  });

  final String id;

  /// Episode/chapter/volume label, e.g. `Ep 15`.
  final String unit;
  final String extLabel;

  /// Delivery + quality, e.g. `HLS · 1080p`.
  final String formatLabel;
  final DownloadQueueSampleState state;

  /// The queued unit's size in BYTES.
  ///
  /// Zero when the backend's counter is not a byte count — an HLS stream's
  /// total is a segment count, and a manga chapter's is a page count. Use
  /// [sizeLabel] to print it: that one already knows the unit.
  final int sizeBytes;

  /// How the queued unit's size reads: `248 MB`, `120 pages`, `384 segments`.
  ///
  /// Empty falls back to the byte formatting, so a caller that does not know
  /// the unit yet still prints something sensible.
  final String sizeLabel;

  /// Failure reason shown in place of the waiting line.
  final String? errorText;

  /// The source URL the backend queued; kept so a cancelled unit can be
  /// re-queued with the same request.
  final String url;

  /// The unit's position in its batch, 1-based.
  ///
  /// The expanded list walks the batch's range rather than the backend's
  /// task order, so a row needs to know WHERE it sits: the jump input and
  /// the range chips select positions, and a row that cannot place itself
  /// cannot answer either of them.
  ///
  /// Null when the row's position is unknown (a hand-built fixture), in
  /// which case the expanded list falls back to the sample's own order.
  final int? ordinal;

  /// The unit's own episode title (`A Gathering of New Powers`), separate
  /// from the unit label so the expanded row can print `Ep 1004 · title`
  /// without parsing the label back apart.
  final String title;

  /// Progress of a RUNNING unit, 0..1.
  ///
  /// Only the sample the adapter marks [DownloadQueueSampleState.downloading]
  /// carries one; every other state ignores it.
  final double progress;

  /// The running unit's left-side meta: `248 / 384 MB · 44s left`.
  final String transferLabel;

  /// The design's FOURTH line on a live row: the transfer's own detail
  /// (`112/172 segs · 2x`) — how many segments are in and how many times
  /// faster than real time. [transferLabel] is the byte line above it
  /// (`248 / 384 MB · 44s left`); the two are separate readings and the
  /// design prints both.
  final String transferDetail;

  /// The running unit's measured speed, e.g. `5.6 MB/s`. Empty when the
  /// rate cannot be measured yet.
  final String rateLabel;

  /// The unit's transfer went wrong (expired link, rate limit) — the states
  /// that need the row's Switch-source / Remove recovery line. A CONVERTING
  /// unit is deliberately NOT failed: its source resolved and the backend is
  /// transcoding it, so its row stays at the queued row's height with no
  /// action line.
  bool get failed =>
      state == DownloadQueueSampleState.expired ||
      state == DownloadQueueSampleState.rateLimited;

  /// A copy with the display fields the expanded rows override; the identity
  /// and callback fields are shared, so adapters stamp one base sample.
  DownloadQueueSample copyWith({
    String? unit,
    int? ordinal,
    String? title,
    DownloadQueueSampleState? state,
    double? progress,
    String? transferLabel,
    String? transferDetail,
    String? rateLabel,
  }) => DownloadQueueSample(
    id: id,
    unit: unit ?? this.unit,
    extLabel: extLabel,
    formatLabel: formatLabel,
    state: state ?? this.state,
    sizeBytes: sizeBytes,
    errorText: errorText,
    url: url,
    sizeLabel: sizeLabel,
    ordinal: ordinal ?? this.ordinal,
    title: title ?? this.title,
    progress: progress ?? this.progress,
    transferLabel: transferLabel ?? this.transferLabel,
    transferDetail: transferDetail ?? this.transferDetail,
    rateLabel: rateLabel ?? this.rateLabel,
  );
}

/// CONVERting is its own state, not a downloading one: FFmpeg emits no
/// progress ticks, so a downloading row would sit at `100% · 0 MB/s` for
/// the whole conversion and read as a hung transfer.
enum DownloadQueueSampleState {
  queued,
  downloading,
  converting,
  expired,
  rateLimited,
}

/// A series' worth of queued work: the batch is the reorder/remove unit.
class DownloadQueueBatch {
  const DownloadQueueBatch({
    required this.id,
    required this.title,
    required this.count,
    required this.sizeBytes,
    required this.extLabel,
    required this.formatLabel,
    required this.paused,
    required this.expanded,
    required this.issues,
    required this.samples,
    this.category = proto.DownloadCategory.video,
    this.sizeLabel = '',
    this.downloadingCount = 0,
    this.slotNumber,
    this.coverUrl = '',
    this.queueBadgeCount,
  });

  final String id;
  final String title;

  /// Media facet the chips filter on.
  final proto.DownloadCategory category;

  /// Total units in the batch, including the ones collapsed behind
  /// `+N more`.
  final int count;

  /// The batch's total in BYTES.
  ///
  /// Zero when the backend's counter is not a byte count — an HLS stream's
  /// total is a segment count, and a manga chapter's is a page count. Use
  /// [sizeLabel] to print it: that one already knows the unit.
  final int sizeBytes;

  /// How the batch's total reads: `6.4 GB`, `120 pages`, `384 segments`.
  ///
  /// Empty falls back to the byte formatting.
  final String sizeLabel;

  /// Source label: one extension name or `2 sources`.
  final String extLabel;
  final String formatLabel;
  final bool paused;

  final bool expanded;

  /// Units that need attention (expired / rate-limited).
  final int issues;
  final List<DownloadQueueSample> samples;

  /// Units mid-transfer inside the batch.
  ///
  /// The backend holds a running task OUT of [batchesFromActive] (the slot
  /// cards own it), so the collapsed batches report zero; a caller that
  /// knows a unit is running stamps the count on its way in.
  final int downloadingCount;

  /// The concurrency slot this batch occupies, 1-based, or null when the
  /// batch is waiting for a slot.
  ///
  /// Slotted batches sort ahead of every waiting batch; the queue renders
  /// them with a running affordance (the pause control) instead of a rank.
  final int? slotNumber;

  /// The batch's position in the queue as the design prints it: the
  /// `#1`/`#2` square badge in the card's leading slot. Null when the
  /// batch holds a concurrency slot instead (a slotted card leads with
  /// the slot arrow) or when the queue does not number it.
  final int? queueBadgeCount;

  /// Series cover for the queue row's leading artwork.
  ///
  /// Empty when no downloaded row or running task of the series ever
  /// carried a cover — the row then falls back to the title-initial
  /// placeholder, same as the hub's slot cards.
  final String coverUrl;

  int get queuedCount => count - issues;

  /// A copy with the fields the view overrides.
  ///
  /// The expanded flag is the VIEW's state (it must survive the adapter
  /// rebuilding the batch list on every provider tick), so the view stamps
  /// it onto a copy rather than mutating the adapter's model.
  DownloadQueueBatch copyWith({
    bool? paused,
    bool? expanded,
    int? issues,
    List<DownloadQueueSample>? samples,
    int? downloadingCount,
    int? slotNumber,
    int? count,
    int? sizeBytes,
    String? sizeLabel,
    String? extLabel,
    String? formatLabel,
    String? coverUrl,
  }) => DownloadQueueBatch(
    id: id,
    title: title,
    count: count ?? this.count,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    extLabel: extLabel ?? this.extLabel,
    formatLabel: formatLabel ?? this.formatLabel,
    paused: paused ?? this.paused,
    expanded: expanded ?? this.expanded,
    issues: issues ?? this.issues,
    samples: samples ?? this.samples,
    category: category,
    sizeLabel: sizeLabel ?? this.sizeLabel,
    downloadingCount: downloadingCount ?? this.downloadingCount,
    slotNumber: slotNumber ?? this.slotNumber,
    coverUrl: coverUrl ?? this.coverUrl,
  );
}

/// The unit word a batch's count is measured in: episodes for video, chapters
/// for manga, volumes for novels.
///
/// One helper for both the adapters and the row widgets, so a queued manga
/// never says "episodes" while its library entry says "chapters".
///
/// The count is PLURALISED: a one-episode series read "1 episodes", and a
/// one-chapter manga read "1 chapters". The singular form is a separate
/// string, because the app's i18n has no plural-category support — so the
/// one case that matters (exactly one) gets its own key.
String downloadUnitLabel(proto.DownloadCategory category, int count) {
  final unit = switch (category) {
    proto.DownloadCategory.manga => 'chapters',
    proto.DownloadCategory.novel => 'volumes',
    _ => 'episodes',
  };
  final key = count == 1
      ? 'download.${unit}_count_one'
      : 'download.${unit}_count';
  return key.i18n.fill({'count': '$count'});
}

/// A download occupying one concurrency slot.
class DownloadSlotItem {
  const DownloadSlotItem({
    required this.id,
    required this.title,
    this.package = '',
    this.batchId = '',
    required this.coverUrl,
    required this.unitLabel,
    required this.extLabel,
    this.sourceOptions = const [],
    required this.formatLabel,
    required this.progress,
    required this.metaText,
    required this.paused,
    this.rateText = '',
    this.etaText = '',
    this.url = '',
    this.category = proto.DownloadCategory.video,
    this.unitTitle = '',
    this.transferLabel = '',
    this.nextUnitLabel = '',
    this.batchDone = 0,
    this.batchTotal = 0,
    this.batchRemainingText = '',
  });

  final String id;
  final String title;

  /// The extension package the download runs under. The card SPEAKS for the
  /// whole series, so its actions need the same `package|series` key the
  /// queue batches use to reach every sibling task.
  final String package;

  /// The card's queue identity: the SAME `package|detailUrl` key
  /// [detailEntryKeyOf] groups the live tasks under. The series-title
  /// heuristic cannot rebuild it (the title is only a display label), so
  /// the adapter stamps the real key on the card and the hosts' batch
  /// actions resolve their tasks through it — a host that recomposed the
  /// id as `package|title` matched NOTHING when tasks carry a detail url,
  /// and "Resume all" fanned out to zero tasks.
  final String batchId;

  /// Media facet the chips filter on.
  final proto.DownloadCategory category;

  /// Series cover; empty falls back to the muted placeholder tile.
  final String coverUrl;

  /// e.g. `Ep 03 · 1 of 24`.
  final String unitLabel;
  final String extLabel;

  /// The other extensions that can serve this download — the switch-source
  /// sheet's options. Empty until the backend can resolve them (the core
  /// carries no re-link yet), which the sheet states honestly.
  final List<String> sourceOptions;
  final String formatLabel;
  final double progress;

  /// e.g. `248 / 384 MB · 44s left`.
  final String metaText;

  /// The measured transfer rate, e.g. `4.8 MB/s`. Empty when the rate
  /// cannot be measured yet (the first tick carries no rate) or when the
  /// task's counter is not a byte count.
  final String rateText;

  /// The estimated time left, e.g. `1m 12s left`. Empty when the ETA
  /// cannot be computed.
  final String etaText;

  final bool paused;

  /// The source URL the backend queued; empty when unknown. Kept so a
  /// cancelled task can be re-queued with the same request.
  final String url;

  /// The running unit's own episode title, e.g. `A Gathering of New
  /// Powers`. Empty when the source carries none; the detail panel then
  /// prints the unit label alone.
  final String unitTitle;

  /// The detail panel's segment figure, e.g. `112/172 segs · 2x`. Empty
  /// falls back to [metaText], which always carries something printable.
  final String transferLabel;

  /// The next unit the slot will start, e.g. `Ep 1005 · 382 MB`. Empty
  /// hides the detail panel's next-in-slot cell.
  final String nextUnitLabel;

  /// Units of this series already finished and still queued — the
  /// `12/1012` badge beside the card title.
  ///
  /// Zero pairs read as unknown, and the badge is then omitted rather
  /// than printing `0/0`.
  final int batchDone;
  final int batchTotal;

  /// How much of the series is still to fetch, e.g. `342.8 GB left`.
  /// Empty prints the em-dash the size formatter uses for unknowns.
  final String batchRemainingText;

  DownloadSlotItem copyWith({String? extLabel, List<String>? sourceOptions}) =>
      DownloadSlotItem(
        id: id,
        title: title,
        package: package,
        coverUrl: coverUrl,
        unitLabel: unitLabel,
        extLabel: extLabel ?? this.extLabel,
        sourceOptions: sourceOptions ?? this.sourceOptions,
        formatLabel: formatLabel,
        progress: progress,
        metaText: metaText,
        rateText: rateText,
        etaText: etaText,
        paused: paused,
        url: url,
        category: category,
        unitTitle: unitTitle,
        transferLabel: transferLabel,
        nextUnitLabel: nextUnitLabel,
        batchDone: batchDone,
        batchTotal: batchTotal,
        batchRemainingText: batchRemainingText,
      );
}

/// One finished series in the offline library.
class DownloadLibraryEntry {
  const DownloadLibraryEntry({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.extLabel,
    required this.extDisplay,
    required this.formatLabel,
    required this.countLabel,
    required this.sizeBytes,
    required this.category,
  });

  final String id;
  final String title;
  final String coverUrl;
  final String extLabel;

  /// `Miruro +1` when more than one extension contributed.
  final String extDisplay;
  final String formatLabel;
  final String countLabel;
  final int sizeBytes;
  final proto.DownloadCategory category;
}

/// Header summary of the offline series detail screen.
class OfflineSeriesSummary {
  const OfflineSeriesSummary({
    required this.title,
    required this.coverUrl,
    required this.extLabel,
    this.seriesName,
    required this.formatLabel,
    required this.savedBytes,
    required this.queuedBytes,
    required this.episodes,
  });

  final String title;
  final String coverUrl;
  final String extLabel;

  /// The series' own NAME, shown as the card's title line. The sticky header
  /// squeezes it into a 2-line slot next to two buttons; the card is where
  /// the reader actually looks, so the content identity leads here. Null
  /// falls back to [title].
  final String? seriesName;
  final String formatLabel;
  final int savedBytes;
  final int queuedBytes;
  final List<OfflineEpisodeItem> episodes;

  int get downloadedCount =>
      episodes.where((e) => e.state == OfflineEpisodeState.downloaded).length;

  int get queueCount => episodes.length - downloadedCount;

  int get watchedCount => episodes.where((e) => e.watched).length;

  bool get hasDownloaded => downloadedCount > 0;

  /// Episodes still on their way (queued or mid-download).
  int get inFlightCount => episodes
      .where(
        (e) =>
            e.state == OfflineEpisodeState.downloading ||
            e.state == OfflineEpisodeState.queued,
      )
      .length;

  /// The episode "Resume" should open: the first downloaded chapter the
  /// reader has not finished, else the first downloaded one, else null.
  ///
  /// The summary card answers one question — where do I continue — so this
  /// is derived here rather than in the widget.
  OfflineEpisodeItem? get resumeTarget {
    final downloaded = episodes
        .where((e) => e.state == OfflineEpisodeState.downloaded)
        .toList();
    if (downloaded.isEmpty) return null;
    for (final ep in downloaded) {
      if (!ep.watched) return ep;
    }
    return downloaded.first;
  }
}

/// Everything the downloads hub renders, already grouped and formatted.
class DownloadsHubModel {
  const DownloadsHubModel({
    required this.slots,
    required this.queue,
    required this.queueTotalCount,
    required this.recentOffline,
    required this.libraryTotalCount,
    required this.guardrailSummary,
    required this.freeSpaceText,
    this.guardrailNeededText,
    this.guardrailTight = false,
    this.waitingForNetwork = false,
    required this.attentionCount,
    required this.attentionSubtitle,
    this.attentionTitles = const [],
    this.attentionCauses = const [],
    this.attentionQueuedCount = 0,
    required this.maxSlots,
    this.libraryTotalBytes = 0,
  });

  /// Downloads occupying concurrency slots, in priority order.
  final List<DownloadSlotItem> slots;

  /// The top queued batches (the hub shows a capped preview).
  final List<DownloadQueueBatch> queue;

  /// Total queued units across every batch, for the `View all` label.
  final int queueTotalCount;

  /// Recently finished entries (the hub shows a capped preview).
  final List<DownloadLibraryEntry> recentOffline;

  /// Total finished entries, for the `View all` label.
  final int libraryTotalCount;

  /// e.g. `Wi-Fi only · 112 queued`.
  final String guardrailSummary;

  /// True when the device's interfaces do not satisfy the stored network
  /// policy; the guardrail's wifi half renders in the attention colour and
  /// taps into the setting.
  final bool waitingForNetwork;
  final String freeSpaceText;

  /// The design's second strip line: "~X needed" beside the free budget.
  /// Null (fixtures, empty queue) drops the line.
  final String? guardrailNeededText;

  /// True when the queue's estimate exceeds the free budget: the budget
  /// line turns amber then, not all the time.
  final bool guardrailTight;

  /// Failed units needing a retry or a source switch.
  final int attentionCount;
  final String attentionSubtitle;

  /// The series names of the failed units, so the attention banner can say
  /// WHICH downloads need attention instead of only how many.
  ///
  /// The banner is the user's first warning that something went wrong, and
  /// a bare count sends them hunting through the queue for it. Naming the
  /// series answers the question in place.
  final List<String> attentionTitles;

  /// The distinct failure reasons, from the backend's own error text.
  ///
  /// The summary line used to hard-code one fixed cause; the backend
  /// already carries the real reason per task, and naming it is what turns
  /// "4 failed links" into something the user can act on.
  final List<String> attentionCauses;

  /// Queued units hidden from Up Next because their batch has failures.
  ///
  /// Up Next deliberately keeps partial-failure batches out, so their
  /// still-queued episodes have no row anywhere on the hub — the attention
  /// banner's "· N still queued" is the only place they surface.
  final int attentionQueuedCount;
  final int maxSlots;

  /// Total bytes stored across EVERY offline series, not just the rows the
  /// hub previews — the header's `28.4 GB` figure. Zero falls back to the
  /// sum of the visible rows.
  final int libraryTotalBytes;
}

class OfflineEpisodeItem {
  const OfflineEpisodeItem({
    required this.id,
    required this.num,
    required this.title,
    required this.extLabel,
    required this.formatLabel,
    required this.state,
    required this.watched,
    required this.savedBytes,
    required this.totalBytes,
    this.ordinal,
    this.mediaType = proto.DownloadMediaType.mp4,
    this.pagesDone = 0,
    this.pagesTotal = 0,
    this.paused = false,
  });

  final String id;

  /// `Ep 07` / `Ch 128` / `Vol 15`.
  final String num;

  /// The bare ordinal of the episode, zero padded: `07`.
  ///
  /// The mobile detail page leads every episode row with this ordinal in its
  /// prefix box, and the downloads screens follow that convention: a row
  /// whose title sits right next to the badge does not need the badge to
  /// spell out "Ep" a second time.
  ///
  /// Null when the source carries no number for the episode, in which case
  /// the row falls back to [num].
  final String? ordinal;
  final String title;
  final String extLabel;
  final String formatLabel;
  final OfflineEpisodeState state;
  final bool watched;
  final int savedBytes;
  final int totalBytes;

  /// The media type of the row, which decides what its progress counter is
  /// counted in.
  final proto.DownloadMediaType mediaType;

  /// How many PAGES of the chapter have landed, and how many it has in all.
  ///
  /// A manga/novel download is a page-list task: the backend counts the
  /// pages it fetched, so its progress pair is a page count and not a byte
  /// count. Both are zero for a video row, whose progress is measured in
  /// bytes.
  final int pagesDone;
  final int pagesTotal;

  /// A mid-download episode the user (or the network hold) stopped.
  ///
  /// Only a [state] of `downloading` carries it; the row then offers RESUME
  /// instead of PAUSE. A paused transfer still occupies its series' entry
  /// slot, so it is not queue work.
  final bool paused;

  /// What the row's badge shows: the bare ordinal when the source has one,
  /// otherwise the full label.
  String get badgeLabel => ordinal ?? num;

  double get progress {
    if (pagesTotal > 0) {
      return (pagesDone / pagesTotal).clamp(0.0, 1.0);
    }
    return totalBytes <= 0 ? 0 : (savedBytes / totalBytes).clamp(0.0, 1.0);
  }
}
