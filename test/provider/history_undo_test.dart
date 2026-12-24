// Series removal: hidden now, DB delete after the undo window.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';

class _Fake extends HistoryPageNotifier {
  _Fake(this.rows);
  final List<History> rows;
  final deleted = <String>[];

  @override
  HistoryPageState build() =>
      HistoryPageState(history: rows, filteredHistory: rows);

  @override
  Future<void> persistRemoval(List<History> rows) async =>
      deleted.addAll([for (final r in rows) r.url]);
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
