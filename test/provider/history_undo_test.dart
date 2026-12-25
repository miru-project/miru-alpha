// Series removal: hidden now, DB delete after the undo window.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';

class _Fake extends HistoryPageNotifier {
  _Fake(this.rows);
  final List<History> rows;
  final deleted = <String>[];
  final written = <int>[];
  bool fail = false;

  @override
  HistoryPageState build() =>
      HistoryPageState(history: rows, filteredHistory: rows);

  @override
  Future<void> persistRemoval(List<History> rows) async =>
      deleted.addAll([for (final r in rows) r.url]);

  @override
  Future<void> persistMark(History row, History? next) async {
    if (fail) throw StateError('offline');
    next == null ? await persistRemoval([row]) : written.add(next.progress);
  }
}

History _row(String series, int episode) => History(
  package: 'p',
  url: '$series/$episode',
  detailUrl: series,
  type: 'manga',
  episodeGroupId: 0,
  episodeId: episode,
  title: series,
  episodeTitle: '$episode',
  progress: 1,
  totalProgress: 10,
  date: DateTime(2026, 1, episode),
);

void main() {
  (ProviderContainer, _Fake) setup() {
    final fake = _Fake([_row('A', 2), _row('A', 1), _row('B', 3)]);
    final c = ProviderContainer(
      overrides: [historyPageProvider.overrideWith(() => fake)],
    );
    addTearDown(c.dispose);
    c.read(historyPageProvider);
    return (c, fake);
  }

  List<String> urls(ProviderContainer c) => [
    for (final h in c.read(historyPageProvider).history) h.url,
  ];

  testWidgets('past the window every episode row is deleted', (tester) async {
    final (c, fake) = setup();
    fake.removeSeriesDeferred(_row('A', 2));
    expect(urls(c), ['B/3']);
    expect(c.read(historyPageProvider).latestBySeries, hasLength(1));
    expect(fake.deleted, isEmpty);
    await tester.pump(kHistoryUndoWindow);
    expect(fake.deleted, unorderedEquals(['A/2', 'A/1']));
  });

  group('marks', () {
    final log = <Object?>[];
    void Function() mark(_Fake fake, {bool watched = true}) {
      final row = fake.state.history.firstWhere((h) => h.url == 'A/2');
      return fake.markDeferred(
        row,
        previous: row,
        next: watched ? (_row('A', 2)..progress = 10) : null,
        onBack: (h) => log.add(h?.progress),
        onFailed: () => log.add('failed'),
      );
    }

    int? progress(ProviderContainer c) => c
        .read(historyPageProvider)
        .history
        .where((h) => h.url == 'A/2')
        .firstOrNull
        ?.progress;
    setUp(log.clear);

    testWidgets('shown now, written once the undo is over', (tester) async {
      final (c, fake) = setup();
      mark(fake);
      expect(progress(c), 10);
      expect(fake.written, isEmpty);
      await tester.pump(kHistoryUndoWindow * 2);
      expect(fake.written, [10]);
    });

    testWidgets('undo writes nothing: the old date stands', (tester) async {
      final (c, fake) = setup();
      mark(fake, watched: false)();
      await tester.pump(kHistoryUndoWindow * 2);
      expect([...fake.written, ...fake.deleted], isEmpty);
      final row = c.read(historyPageProvider).history.first;
      expect((row.url, row.date), ('A/2', DateTime(2026, 1, 2)));
      expect(log, [1]);
    });

    testWidgets('marked twice: undo goes back one step', (tester) async {
      final (c, fake) = setup();
      final first = mark(fake);
      final second = mark(fake, watched: false);
      first();
      expect(progress(c), isNull, reason: 'the later mark stands');
      second();
      expect(progress(c), 10);
      await tester.pump(kHistoryUndoWindow * 2);
      expect([...fake.written, ...fake.deleted], [10]);
    });

    testWidgets('a failed write takes the mark back', (tester) async {
      final (c, fake) = setup();
      fake.fail = true;
      mark(fake);
      await tester.pump(kHistoryUndoWindow * 2);
      expect(progress(c), 1);
      expect(log, [1, 'failed']);
    });
  });

  testWidgets(
    'undo restores dates and the latest episode; nothing is deleted',
    (tester) async {
      final (c, fake) = setup();
      fake
        ..removeSeriesDeferred(_row('A', 2))
        ..undoSeriesRemoval(historySeriesKey(_row('A', 2)));
      await tester.pump(kHistoryUndoWindow * 2);
      expect(fake.deleted, isEmpty);
      final latest = c.read(historyPageProvider).latestBySeries;
      expect([for (final h in latest) h.url], ['B/3', 'A/2']);
      expect(latest.last.date, DateTime(2026, 1, 2));
    },
  );
}
