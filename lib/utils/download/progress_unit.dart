import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;

/// The unit a download's progress counter is counted in.
///
/// The backend counts DIFFERENT things per media type, and the raw pair on
/// the wire ("13 / 14") is meaningless without knowing which:
///
/// - **video (mp4 / torrent / magnet)** — BYTES. The downloader tracks the
///   bytes written to disk (`p.Progrss = int(downloadedBytes)`).
/// - **HLS** — SEGMENTS. The downloader counts the playlist's entries
///   (`Total: len(playList.Segments)`).
/// - **manga / novel** — PAGES. The page-list downloader fetches one page at
///   a time and counts them (`Total: len(urls)`, `p.Progrss = i + 1`).
///
/// Printing a page count with a byte unit ("13 / 14 B") is nonsense, and a
/// page count with NO unit ("13 / 14") reads as bytes. So every progress
/// line asks this enum for its word.
enum DownloadProgressUnit {
  /// Bytes on disk.
  bytes,

  /// HLS playlist segments.
  segments,

  /// Pages of a manga chapter or a novel chapter.
  pages;

  /// The word the progress line ends with.
  ///
  /// The plural is the odd one out: a single segment reads as "1 segment"
  /// and a single page as "1 page", but the app's own progress line puts the
  /// unit after both numbers, so "1 / 1 segments" is avoided by the singular.
  String get label => switch (this) {
    DownloadProgressUnit.bytes => 'bytes',
    DownloadProgressUnit.segments => 'segments',
    DownloadProgressUnit.pages => 'pages',
  };

  /// The unit for a media type's progress counter.
  ///
  /// The media type is the ONLY thing that decides this — the counter itself
  /// carries no unit, and a byte total and a page total are both plain
  /// integers.
  static DownloadProgressUnit forMediaType(proto.DownloadMediaType mediaType) =>
      switch (mediaType) {
        proto.DownloadMediaType.hls => DownloadProgressUnit.segments,
        proto.DownloadMediaType.media_type_manga ||
        proto.DownloadMediaType.media_type_novel => DownloadProgressUnit.pages,
        _ => DownloadProgressUnit.bytes,
      };
}

/// The unit word for a progress pair, with the singular when there is only
/// one of them.
///
/// A one-page chapter reads "1 / 1 page" and a one-segment stream reads
/// "1 / 1 segment": the plural is what the pair normally uses, but "1 / 1
/// segments" is the sort of thing that makes a reader distrust the number
/// next to it.
String downloadProgressUnitLabel(
  DownloadProgressUnit unit,
  int total, {
  bool plural = true,
}) {
  if (!plural) return unit.label;
  if (total == 1) {
    return switch (unit) {
      DownloadProgressUnit.bytes => 'byte',
      DownloadProgressUnit.segments => 'segment',
      DownloadProgressUnit.pages => 'page',
    };
  }
  return unit.label;
}
