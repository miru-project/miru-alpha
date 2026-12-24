import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_browse_view_model.g.dart';

enum HistoryStatus { inProgress, finished }

/// Date sections, newest first.
enum HistorySection { today, yesterday, last7Days, last30Days, earlier }

/// The History page's own search + filters. Kept off [historyPageProvider]:
/// the home rails read that one, so a filter there would leak onto home.
class HistoryFilter {
  const HistoryFilter({this.query = '', this.type, this.status, this.package});

  final String query;
  final ExtensionType? type;
  final HistoryStatus? status;
  final String? package;

  bool get active =>
      query.trim().isNotEmpty ||
      type != null ||
      status != null ||
      package != null;
}

@riverpod
class HistoryBrowse extends _$HistoryBrowse {
  @override
  HistoryFilter build() => const HistoryFilter();

  void setQuery(String query) => state = HistoryFilter(
    query: query,
    type: state.type,
    status: state.status,
    package: state.package,
  );

  /// Drops the source: it may not carry the new type.
  void setType(ExtensionType? type) => state = HistoryFilter(
    query: state.query,
    type: type == ExtensionType.all ? null : type,
    status: state.status,
  );

  /// Same value again clears it.
  void toggleStatus(HistoryStatus status) => state = HistoryFilter(
    query: state.query,
    type: state.type,
    status: state.status == status ? null : status,
    package: state.package,
  );

  /// Null = every source.
  void setPackage(String? package) => state = HistoryFilter(
    query: state.query,
    type: state.type,
    status: state.status,
    package: package,
  );

  /// Same value again clears it.
  void togglePackage(String package) =>
      setPackage(state.package == package ? null : package);

  void clear() => state = const HistoryFilter();
}

/// Rows passing a [HistoryFilter] + the counts its pills show.
class HistoryBrowseResult {
  const HistoryBrowseResult({
    required this.sections,
    required this.count,
    required this.statusCounts,
    required this.packageCounts,
  });

  /// Non-empty sections only, in [HistorySection] order.
  final Map<HistorySection, List<History>> sections;
  final int count;

  /// Per pill: what picking it would list (every other filter applied).
  final Map<HistoryStatus, int> statusCounts;

  /// Most-used source first; order ignores query and status, so pills hold
  /// still while typing.
  final Map<String, int> packageCounts;
}

/// Pure filter over [rows] (one per series, newest first). [sourceName] maps
/// a package to what the user sees, so a search matches it too.
HistoryBrowseResult browseHistory(
  List<History> rows,
  HistoryFilter filter, {
  required String Function(String package) sourceName,
  required DateTime now,
}) {
  final q = filter.query.trim().toLowerCase();
  bool matches(History h) =>
      q.isEmpty ||
      h.title.toLowerCase().contains(q) ||
      h.episodeTitle.toLowerCase().contains(q) ||
      sourceName(h.package).toLowerCase().contains(q);
  HistoryStatus statusOf(History h) =>
      isHistoryFinished(h) ? HistoryStatus.finished : HistoryStatus.inProgress;

  final typed = [
    for (final h in rows)
      if (filter.type == null || h.extensionType == filter.type) h,
  ];
  final totals = <String, int>{};
  for (final h in typed) {
    totals[h.package] = (totals[h.package] ?? 0) + 1;
  }
  final order = [...totals.keys]
    ..sort((a, b) {
      final byCount = totals[b]!.compareTo(totals[a]!);
      return byCount != 0 ? byCount : sourceName(a).compareTo(sourceName(b));
    });

  final statusCounts = {for (final s in HistoryStatus.values) s: 0};
  final packageCounts = {for (final p in order) p: 0};
  final sections = <HistorySection, List<History>>{
    for (final s in HistorySection.values) s: [],
  };
  var count = 0;
  for (final h in typed.where(matches)) {
    final status = statusOf(h);
    final statusOk = filter.status == null || filter.status == status;
    final packageOk = filter.package == null || filter.package == h.package;
    if (packageOk) statusCounts[status] = statusCounts[status]! + 1;
    if (statusOk) packageCounts[h.package] = packageCounts[h.package]! + 1;
    if (!statusOk || !packageOk) continue;
    sections[historySectionOf(h.date, now)]!.add(h);
    count++;
  }
  sections.removeWhere((_, items) => items.isEmpty);
  return HistoryBrowseResult(
    sections: sections,
    count: count,
    statusCounts: statusCounts,
    packageCounts: packageCounts,
  );
}

/// By local calendar day, not elapsed hours: 23:50 is "yesterday" at 00:10.
HistorySection historySectionOf(DateTime date, DateTime now) {
  final d = date.toLocal();
  final n = now.toLocal();
  // UTC midnights: DST can't make a day 23h long.
  final days = DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  return switch (days) {
    <= 0 => HistorySection.today,
    1 => HistorySection.yesterday,
    < 7 => HistorySection.last7Days,
    < 30 => HistorySection.last30Days,
    _ => HistorySection.earlier,
  };
}
