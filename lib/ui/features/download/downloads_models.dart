import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/core/i18n.dart';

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

  bool get failed => state != DownloadQueueSampleState.queued;
}

enum DownloadQueueSampleState { queued, expired, rateLimited }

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
  }) => DownloadQueueBatch(
    id: id,
    title: title,
    count: count,
    sizeBytes: sizeBytes,
    extLabel: extLabel,
    formatLabel: formatLabel,
    paused: paused ?? this.paused,
    expanded: expanded ?? this.expanded,
    issues: issues ?? this.issues,
    samples: samples ?? this.samples,
    category: category,
    sizeLabel: sizeLabel,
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
    required this.coverUrl,
    required this.unitLabel,
    required this.extLabel,
    required this.formatLabel,
    required this.progress,
    required this.metaText,
    required this.paused,
    this.rateText = '',
    this.etaText = '',
    this.url = '',
    this.category = proto.DownloadCategory.video,
  });

  final String id;
  final String title;

  /// Media facet the chips filter on.
  final proto.DownloadCategory category;

  /// Series cover; empty falls back to the muted placeholder tile.
  final String coverUrl;

  /// e.g. `Ep 03 · 1 of 24`.
  final String unitLabel;
  final String extLabel;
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
  /// the reader actually looks, so the content identity leads here (NLM
  /// review 2026-12-05, severe #2). Null falls back to [title].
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
    this.waitingForNetwork = false,
    required this.attentionCount,
    required this.attentionSubtitle,
    this.attentionTitles = const [],
    this.attentionCauses = const [],
    required this.maxSlots,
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
  final int maxSlots;

  int get runningSlots => slots.where((s) => !s.paused).length;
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
