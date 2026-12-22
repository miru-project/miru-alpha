import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/store/database_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'history_page_provider.g.dart';

/// The series a history row belongs to: one extension + one detail page.
///
/// Rows with no [History.detailUrl] (legacy rows written before the field
/// existed) fall back to their own episode URL, so each stays its own series
/// instead of collapsing every legacy row of a package into one.
typedef HistorySeriesKey = ({String package, String detailUrl});

HistorySeriesKey historySeriesKey(History row) => (
  package: row.package,
  detailUrl: row.detailUrl.isNotEmpty ? row.detailUrl : row.url,
);

/// Collapses per-episode history rows to the newest row of each series.
///
/// The store keeps one row per episode watched, which is what the readers
/// need (per-episode resume + read badges), but a history list rendering
/// every row shows the same series once per episode. List surfaces (the
/// History page, the home continue rails) render this instead: one entry
/// per series, carrying the latest episode's progress, newest first. The
/// input is not mutated and need not be pre-sorted.
List<History> consolidateLatestBySeries(List<History> rows) {
  final sorted = [...rows]..sort((a, b) => b.date.compareTo(a.date));
  final seen = <HistorySeriesKey>{};
  return [
    for (final row in sorted)
      if (seen.add(historySeriesKey(row))) row,
  ];
}

class HistoryPageState {
  final List<History> history;
  final List<History> filteredHistory;

  /// First DB read still running.
  final bool loading;

  HistoryPageState({
    required this.history,
    required this.filteredHistory,
    this.loading = false,
  });

  /// [filteredHistory] collapsed to one entry per series (see
  /// [consolidateLatestBySeries]) — what the History page and the home
  /// continue rails render, so a series appears once, at its latest
  /// episode. Derived on read rather than stored, so it can never drift
  /// from [filteredHistory] when the notifier rewrites the other fields.
  List<History> get latestBySeries =>
      consolidateLatestBySeries(filteredHistory);

  HistoryPageState copyWith({
    List<History>? history,
    List<History>? filteredHistory,
    bool? loading,
  }) {
    return HistoryPageState(
      filteredHistory: filteredHistory ?? this.filteredHistory,
      history: history ?? this.history,
      loading: loading ?? this.loading,
    );
  }
}

@Riverpod(keepAlive: true)
class HistoryPageNotifier extends _$HistoryPageNotifier {
  String keyword = '';
  Duration duration = const Duration(days: 36500);
  Set<ExtensionType> _type = {};
  @override
  HistoryPageState build() {
    Future.microtask(() async {
      try {
        // History reads the backend DB; hold on the connection gate so a
        // cold start shows the section's loading state instead of a failed
        // fetch.
        await ref.read(backendConnectionProvider.future);
        final history = await DatabaseService.getHistoriesByType();
        if (!ref.mounted) return;
        final savedKeys = {
          for (final entry in state.history) (entry.package, entry.url),
        };
        state = state.copyWith(
          loading: false,
          history: [
            ...state.history,
            ...history.where(
              (entry) => !savedKeys.contains((entry.package, entry.url)),
            ),
          ],
        );
        filter(_type, keyword, duration);
      } catch (error, stack) {
        logger.severe('Failed to load history', error, stack);
        if (ref.mounted) state = state.copyWith(loading: false);
      }
    });
    return HistoryPageState(history: [], filteredHistory: [], loading: true);
  }

  Future<void> addHistory(History history) async {
    await DatabaseService.putHistory(history);
    if (!ref.mounted) return;
    state = state.copyWith(
      history: [
        history,
        ...state.history.where(
          (entry) =>
              entry.package != history.package || entry.url != history.url,
        ),
      ],
    );
    filter(_type, keyword, duration);
    logger.fine('register history ${history.title}');
  }

  void deleteHistory(History history) {
    state = state.copyWith(
      history: state.history.where((e) => e.id != history.id).toList(),
      filteredHistory: state.filteredHistory
          .where((e) => e.id != history.id)
          .toList(),
    );
    DatabaseService.deleteHistoryByPackageAndUrl(history.package, history.url);
  }

  /// Removes a whole series (every episode row sharing [History]'s series
  /// key), mirroring what the consolidated list entry represents: deleting
  /// only the shown row would resurrect the series at its previous episode.
  ///
  /// The backend deletes by `(package, url)`, so each row goes through its
  /// own call; state drops the rows first so the entry vanishes immediately.
  void deleteHistorySeries(History history) {
    final key = historySeriesKey(history);
    final removed = state.history
        .where((e) => historySeriesKey(e) == key)
        .toList();
    if (removed.isEmpty) return;
    state = state.copyWith(
      history: state.history.where((e) => historySeriesKey(e) != key).toList(),
      filteredHistory: state.filteredHistory
          .where((e) => historySeriesKey(e) != key)
          .toList(),
    );
    for (final row in removed) {
      DatabaseService.deleteHistoryByPackageAndUrl(row.package, row.url);
    }
  }

  void filterWithDuration(Duration duration) {
    this.duration = duration;
    final history = state.history;
    final filteredHistory = history
        .where((e) => e.date.isAfter(DateTime.now().subtract(duration)))
        .toList();
    state = HistoryPageState(
      history: history,
      filteredHistory: filteredHistory,
    );
  }

  void filterWithType(Set<ExtensionType> type) {
    _type = type;
    final history = state.history;
    final filteredHistory = history
        .where((e) => _type.contains(stringToExtensionType(e.type)))
        .toList();
    state = HistoryPageState(
      history: history,
      filteredHistory: filteredHistory,
    );
  }

  /// Convenience used by the router-driven list views. `null` or
  /// [ExtensionType.all] clears the type filter; otherwise a single type is
  /// applied.
  void setTypeFilter(ExtensionType? type) {
    filterWithType(type == null || type == ExtensionType.all ? {} : {type});
  }

  void filter(Set<ExtensionType> type, String keyword, Duration duration) {
    _type = Set.of(type);
    this.keyword = keyword;
    this.duration = duration;
    final now = DateTime.now();
    List<History> typeResult = state.history;
    if (type.isNotEmpty) {
      typeResult = state.history
          .where((e) => type.contains(stringToExtensionType(e.type)))
          .toList();
    }
    List<History> keywordResult = typeResult;
    if (keyword.isNotEmpty) {
      keywordResult = typeResult
          .where((e) => e.title.contains(keyword))
          .toList();
    }
    List<History> durationResult = keywordResult;
    if (duration != const Duration(days: 36500)) {
      durationResult = keywordResult
          .where((e) => now.difference(e.date) <= duration)
          .toList();
    }
    state = state.copyWith(filteredHistory: durationResult);
  }

  void filterWithKeyword(String keyword) {
    this.keyword = keyword;
    final history = state.history;
    final filteredHistory = history
        .where((e) => e.title.contains(keyword))
        .toList();
    state = HistoryPageState(
      history: history,
      filteredHistory: filteredHistory,
    );
  }
}
