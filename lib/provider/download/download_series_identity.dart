/// The identity of a download SERIES inside a task title.
///
/// A queued task's title is composed as `Series-Group-Episode` (the detail
/// page builds it that way) and the progress row carries no series field, so
/// the series has to be recovered from the title — with the task KEY as the
/// exact source when it is available.
///
/// This lives in the provider layer, not in the UI adapters: the download
/// provider needs the same identity to resolve a detail url for a re-queue,
/// and a provider that imports the UI layer for it is a layering violation.
library;

import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;

/// The series and the episode of one download task.
typedef SeriesIdentity = ({String series, String episode});

/// The series prefix and the episode label of a composed task title.
///
/// The composed format is `Series-Group-Episode` and the group is often
/// empty (`Series--Ep 15`), so the split lands on the final dash and the
/// prefix is trimmed of the dangling separator the empty group leaves.
///
/// This is the HEURISTIC split: it cannot see a dash inside a segment, so an
/// episode named `episode-1` is cut to `1`. Use [seriesAndEpisodeOf] with
/// the task key when one is available — the key carries the exact segment
/// names.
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

/// The series and episode of a task, exactly when the KEY can supply them.
///
/// The composed title joins its segments with a dash (`Series-Group-Episode`)
/// and the key joins the same segments with an underscore
/// (`package_group_episode`). A segment that CONTAINS a dash — an episode
/// named `episode-1`, a group named `Arc-Episodes` — therefore cannot be
/// recovered from the title alone: the dash split cuts inside it. The key
/// keeps the segment names intact, so the two are matched against each other:
/// the key remainder is split at an underscore and the resulting
/// `-group-episode` tail must match the title's end. The underscore is the
/// separator the title never contains, so exactly one split can match.
///
/// A shape mismatch (an old row, a requeue whose key predates the
/// composition) falls back to the heuristic split.
SeriesIdentity seriesAndEpisodeOf(
  String title, {
  String package = '',
  String key = '',
}) {
  final heuristic = splitTaskTitle(title);
  if (package.isEmpty || key.isEmpty) return heuristic;
  final prefix = '${package}_';
  if (!key.startsWith(prefix)) return heuristic;
  final remainder = key.substring(prefix.length);
  // Every underscore in the remainder is a candidate boundary: the first
  // segment is the group, the rest is the episode (an episode name may
  // itself contain underscores).
  for (
    var i = remainder.indexOf('_');
    i >= 0;
    i = remainder.indexOf('_', i + 1)
  ) {
    final group = remainder.substring(0, i);
    final episode = remainder.substring(i + 1);
    if (group.isEmpty || episode.isEmpty) continue;
    final tail = '-$group-$episode';
    if (!title.endsWith(tail)) continue;
    return (
      series: title.substring(0, title.length - tail.length).trim(),
      episode: episode,
    );
  }
  return heuristic;
}

/// The series DISPLAY name of a composed task title.
///
/// See [seriesAndEpisodeOf] for how the identity is recovered — this is the
/// series half of it.
String seriesTitleOf(String title, {String package = '', String key = ''}) =>
    seriesAndEpisodeOf(title, package: package, key: key).series;

/// The detail ENTRY identity of a download task: `package|detailUrl`.
///
/// One detail page can register several download entries (the backend keys
/// its rows by package+watchUrl+detailUrl), and they all belong to the same
/// queue — the backend scheduler holds one running task per detail entry and
/// the screens group them into one batch. The composed title is only a
/// display label; the url is the identity.
///
/// A task without a detail url (queued before the field existed) falls back
/// to the title-derived series key so old shapes keep grouping.
String detailEntryKeyOf(proto.DownloadProgress task) {
  if (task.detailUrl.isNotEmpty) {
    return '${task.package}|${task.detailUrl}';
  }
  return '${task.package}|${seriesTitleOf(task.title, package: task.package, key: task.key)}';
}

/// The detail ENTRY identity of a finished history row: `package|detailUrl`,
/// matching [detailEntryKeyOf] for a live task of the same entry.
String detailEntryKeyOfRow(proto.Download row) =>
    '${row.package}|${row.detailUrl}';

/// The detail url of an already-finished row of the same series, or '' when
/// no completed row can supply it.
///
/// A progress row carries no detail url, so a re-queue has to recover it from
/// the history of the same series.
String detailUrlForSeries(
  Iterable<proto.Download> history,
  String package,
  String seriesTitle,
) {
  for (final row in history) {
    if (row.package == package &&
        seriesTitleOf(row.title, package: row.package, key: row.key) ==
            seriesTitle &&
        row.detailUrl.isNotEmpty) {
      return row.detailUrl;
    }
  }
  return '';
}
