import 'dart:async';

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

/// How long a removed series can be brought back: the undo toast's lifetime.
const kHistoryUndoWindow = Duration(seconds: 5);

/// A watched mark still waiting for its undo window.
class _PendingMark {
  _PendingMark(this.row, this.next);

  final History row;
  final History? next;
  late final Timer timer;

  /// Written early because the provider went away; undo has to write too.
  bool flushed = false;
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
    // Refresh / teardown inside an undo window: the removal stands.
    ref.onDispose(_flushRemovals);
    Future.microtask(() async {
      try {
        await _flushing;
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
              (entry) =>
                  !savedKeys.contains((entry.package, entry.url)) &&
                  // marked unwatched, not deleted there yet
                  !_pendingMarks.containsKey((entry.package, entry.url)),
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
    _pendingMarks.remove((history.package, history.url))?.timer.cancel();
    // Watched again inside the undo window: this row must outlive it.
    _pendingRemovals[historySeriesKey(history)]?.rows.removeWhere(
      (row) => row.url == history.url,
    );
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

  /// Removes one episode's row. By URL, the store's own key: rows added this
  /// session have no id yet.
  Future<void> deleteHistory(History history) async {
    _pendingMarks.remove((history.package, history.url))?.timer.cancel();
    await persistRemoval([history]);
    if (!ref.mounted) return;
    state = state.copyWith(
      history: state.history
          .where((e) => e.package != history.package || e.url != history.url)
          .toList(),
    );
    filter(_type, keyword, duration);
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
    _commitMarks(key).then((_) => persistRemoval(removed));
  }

  final _pendingMarks = <(String, String), _PendingMark>{};

  /// DB half of a mark. Overridable: tests run without the backend.
  Future<void> persistMark(History row, History? next) =>
      next == null ? persistRemoval([row]) : DatabaseService.putHistory(next);

  /// Puts [next] in [row]'s place now, or drops [row]; the DB write waits for
  /// the undo window, for the reason [removeSeriesDeferred] gives. Returns the
  /// undo, which works without the page that asked. [onBack] gets what stands
  /// again after an undo or a failed write, [onFailed] only the latter.
  void Function() markDeferred(
    History row, {
    required History? previous,
    required History? next,
    required void Function(History? row) onBack,
    required void Function() onFailed,
  }) {
    final key = (row.package, row.url);
    _commitMark(key);
    if (next != null) {
      _pendingRemovals[historySeriesKey(row)]?.rows.removeWhere(
        (r) => r.url == row.url,
      );
    }
    void back() {
      _show(row, previous);
      onBack(previous);
    }

    final mark = _pendingMarks[key] = _PendingMark(row, next);
    // Past the toast, so its button never comes too late.
    mark.timer = Timer(
      kHistoryUndoWindow + const Duration(milliseconds: 500),
      () async {
        _pendingMarks.remove(key);
        try {
          await persistMark(row, next);
        } catch (error, stack) {
          logger.severe('Failed to update watch history', error, stack);
          if (!ref.mounted) return;
          back();
          onFailed();
        }
      },
    );
    _show(row, next);
    return () {
      if (identical(_pendingMarks[key], mark)) {
        _pendingMarks.remove(key);
        mark.timer.cancel();
        back();
      } else if (mark.flushed) {
        mark.flushed = false;
        persistMark(row, previous).catchError((Object error, StackTrace s) {
          logger.severe('Failed to undo a mark', error, s);
          onFailed();
        });
        back();
      }
      // else marked or watched again since: that stands
    };
  }

  void _show(History row, History? next) {
    if (!ref.mounted) return;
    state = state.copyWith(
      history: [
        ?next,
        ...state.history.where(
          (e) => e.package != row.package || e.url != row.url,
        ),
      ],
    );
    filter(_type, keyword, duration);
  }

  /// Writes a waiting mark now.
  Future<void> _commitMark((String, String) key, {bool flush = false}) async {
    final mark = _pendingMarks.remove(key);
    if (mark == null) return;
    mark.timer.cancel();
    mark.flushed = flush;
    try {
      await persistMark(mark.row, mark.next);
    } catch (error, stack) {
      logger.severe('Failed to update watch history', error, stack);
    }
  }

  Future<void> _commitMarks(HistorySeriesKey series) => Future.wait([
    for (final MapEntry(:key, :value) in [..._pendingMarks.entries])
      if (historySeriesKey(value.row) == series) _commitMark(key),
  ]);

  final _pendingRemovals =
      <HistorySeriesKey, ({List<History> rows, Timer timer})>{};
  Future<void>? _flushing;

  /// DB half of a removal. Overridable: tests run without the backend.
  Future<void> persistRemoval(List<History> rows) => Future.wait([
    for (final row in rows)
      DatabaseService.deleteHistoryByPackageAndUrl(row.package, row.url),
  ]);

  /// Drops [history]'s series now; the DB delete waits [kHistoryUndoWindow]
  /// unless [undoSeriesRemoval] comes first. Deferred, not re-added on undo:
  /// the backend stamps every write with the current time, which would lose
  /// each row's date and reorder its episodes.
  void removeSeriesDeferred(History history) {
    final key = historySeriesKey(history);
    final rows = state.history
        .where((e) => historySeriesKey(e) == key)
        .toList();
    if (rows.isEmpty) return;
    _commitMarks(key);
    final earlier = _pendingRemovals.remove(key);
    earlier?.timer.cancel();
    _pendingRemovals[key] = (
      rows: [...rows, ...?earlier?.rows],
      timer: Timer(kHistoryUndoWindow, () {
        final pending = _pendingRemovals.remove(key);
        if (pending != null) persistRemoval(pending.rows);
      }),
    );
    state = state.copyWith(
      history: state.history.where((e) => historySeriesKey(e) != key).toList(),
    );
    filter(_type, keyword, duration);
  }

  void undoSeriesRemoval(HistorySeriesKey key) {
    final pending = _pendingRemovals.remove(key);
    if (pending == null) return;
    pending.timer.cancel();
    state = state.copyWith(history: [...state.history, ...pending.rows]);
    filter(_type, keyword, duration);
  }

  void _flushRemovals() {
    final rows = [for (final p in _pendingRemovals.values) ...p.rows];
    for (final p in _pendingRemovals.values) {
      p.timer.cancel();
    }
    _pendingRemovals.clear();
    final marks = [
      for (final key in [..._pendingMarks.keys]) _commitMark(key, flush: true),
    ];
    if (rows.isNotEmpty || marks.isNotEmpty) {
      _flushing =
          Future.wait([...marks, if (rows.isNotEmpty) persistRemoval(rows)])
              .then<void>((_) {})
              .catchError((Object error, StackTrace s) {
                logger.severe('Failed to delete history', error, s);
              });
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
