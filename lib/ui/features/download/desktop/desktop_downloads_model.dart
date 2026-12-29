/// Desktop Downloads: queue entries and saved titles, from the live state.
library;

import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/download/download_series_identity.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

enum QueueState { downloading, waiting, paused, failed }

QueueState queueStateOf(proto.DownloadStatus status) => switch (status) {
  proto.DownloadStatus.DOWNLOADING ||
  proto.DownloadStatus.CONVERTING => QueueState.downloading,
  proto.DownloadStatus.PAUSED => QueueState.paused,
  proto.DownloadStatus.FAILED => QueueState.failed,
  _ => QueueState.waiting,
};

bool matchesType(proto.DownloadCategory category, ExtensionType type) =>
    switch (type) {
      ExtensionType.all => true,
      ExtensionType.bangumi => category == proto.DownloadCategory.video,
      ExtensionType.manga => category == proto.DownloadCategory.manga,
      ExtensionType.fikushon => category == proto.DownloadCategory.novel,
    };

String episodeOf(proto.DownloadProgress t) =>
    seriesAndEpisodeOf(t.title, package: t.package, key: t.key).episode;

String episodeOfRow(proto.Download d) =>
    seriesAndEpisodeOf(d.title, package: d.package, key: d.key).episode;

/// One title in the queue: every task of a `package|detailUrl`.
class QueueEntry {
  QueueEntry(this.id, this.tasks)
    : title = seriesTitleOf(
        tasks.first.title,
        package: tasks.first.package,
        key: tasks.first.key,
      );

  final String id;
  final String title;

  /// Queue order.
  final List<proto.DownloadProgress> tasks;

  String get package => tasks.first.package;
  proto.DownloadCategory get category => tasks.first.category;

  int count(QueueState s) =>
      tasks.where((t) => queueStateOf(t.status) == s).length;

  /// The busiest task speaks for the title.
  late final QueueState state = QueueState.values.firstWhere(
    (s) => count(s) > 0,
  );

  late final proto.DownloadProgress lead = tasks.firstWhere(
    (t) => queueStateOf(t.status) == state,
  );
}

/// One entry per title, in the user's order: a state change never moves a row.
List<QueueEntry> queueEntries(
  Iterable<proto.DownloadProgress> active, {
  ExtensionType type = ExtensionType.all,
}) {
  final groups = <String, List<proto.DownloadProgress>>{};
  for (final t in active) {
    if (matchesType(t.category, type)) {
      groups.putIfAbsent(detailEntryKeyOf(t), () => []).add(t);
    }
  }
  return [for (final e in groups.entries) QueueEntry(e.key, e.value)];
}

/// Sum of the measured rates; segment counters carry none.
double totalRate(Map<int, DownloadRate> rates, Iterable<QueueEntry> entries) =>
    entries
        .expand((e) => e.tasks)
        .where((t) => t.status == proto.DownloadStatus.DOWNLOADING)
        .fold(0, (sum, t) => sum + (rates[t.taskId]?.bytesPerSecond ?? 0));

/// One title on disk.
class SavedTitle {
  SavedTitle(this.id, this.rows, Map<String, int> sizes)
    : title = seriesTitleOf(
        rows.first.title,
        package: rows.first.package,
        key: rows.first.key,
      ),
      bytes = rows.fold(0, (sum, d) => sum + (sizes['${d.id}'] ?? 0));

  final String id;
  final String title;

  /// Episode order.
  final List<proto.Download> rows;
  final int bytes;

  String get package => rows.first.package;
  String get detailUrl => rows.first.detailUrl;
  proto.DownloadCategory get category => rows.first.category;
}

List<SavedTitle> savedTitles(
  Iterable<proto.Download> history, {
  required Map<String, int> sizes,
  ExtensionType type = ExtensionType.all,
  String query = '',
  LibrarySort sort = LibrarySort.newest,
}) {
  final groups = <String, List<proto.Download>>{};
  for (final d in history) {
    if (d.status == proto.DownloadStatus.COMPLETED &&
        matchesType(d.category, type)) {
      groups.putIfAbsent(detailEntryKeyOfRow(d), () => []).add(d);
    }
  }
  final q = query.trim().toLowerCase();
  final titles = [
    for (final e in groups.entries)
      SavedTitle(
        e.key,
        e.value
          ..sort((a, b) => compareNatural(episodeOfRow(a), episodeOfRow(b))),
        sizes,
      ),
  ].where((t) => t.title.toLowerCase().contains(q)).toList();
  // newest: the history's own order
  switch (sort) {
    case LibrarySort.newest:
      break;
    case LibrarySort.az:
      titles.sort((a, b) => compareNatural(a.title, b.title));
    case LibrarySort.size:
      titles.sort((a, b) => b.bytes.compareTo(a.bytes));
  }
  return titles;
}

final _chunks = RegExp(r'\d+|\D+');

/// "Ep 2" before "Ep 10".
int compareNatural(String a, String b) {
  final x = _chunks.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final y = _chunks.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final m = BigInt.tryParse(x[i]);
    final n = BigInt.tryParse(y[i]);
    final c = m != null && n != null ? m.compareTo(n) : x[i].compareTo(y[i]);
    if (c != 0) return c;
  }
  return x.length.compareTo(y.length);
}

/// Where to go on: the episode last opened, the next one once it is
/// finished, else the first. [resumes] = opened before.
({proto.Download row, bool resumes}) nextToPlay(
  SavedTitle title,
  Iterable<History> history,
) {
  History? last;
  for (final h in history) {
    if (h.package != title.package || h.detailUrl != title.detailUrl) continue;
    if (last == null || h.date.isAfter(last.date)) last = h;
  }
  final i = last == null
      ? -1
      : title.rows.indexWhere((d) => episodeOfRow(d) == last!.episodeTitle);
  if (i < 0) return (row: title.rows.first, resumes: false);
  if (!isHistoryFinished(last!)) return (row: title.rows[i], resumes: true);
  return i + 1 < title.rows.length
      ? (row: title.rows[i + 1], resumes: false)
      : (row: title.rows.first, resumes: false);
}
