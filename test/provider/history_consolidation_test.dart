import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';

History _row({
  required String package,
  required String detailUrl,
  required String url,
  required DateTime date,
  String title = 'Show',
  String type = 'bangumi',
  int episodeId = 0,
  int progress = 10,
  int totalProgress = 100,
}) => History(
  package: package,
  url: url,
  detailUrl: detailUrl,
  type: type,
  episodeGroupId: 0,
  episodeId: episodeId,
  title: title,
  episodeTitle: 'EP ${episodeId + 1}',
  progress: progress,
  totalProgress: totalProgress,
  date: date,
);

void main() {
  group('consolidateLatestBySeries', () {
    test('keeps only the newest episode row per series', () {
      final ep1 = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 1),
        episodeId: 0,
      );
      final ep3 = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/3',
        date: DateTime(2026, 1, 3),
        episodeId: 2,
        progress: 55,
      );
      final ep2 = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/2',
        date: DateTime(2026, 1, 2),
        episodeId: 1,
      );

      final out = consolidateLatestBySeries([ep1, ep3, ep2]);

      expect(out, hasLength(1));
      expect(out.single.url, 'https://ep/3');
      expect(out.single.episodeId, 2);
      expect(out.single.progress, 55);
    });

    test('orders series newest-first by their latest row', () {
      final aOld = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://a/1',
        date: DateTime(2026, 1, 1),
      );
      final b = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/b',
        url: 'https://b/1',
        date: DateTime(2026, 1, 2),
        title: 'Other',
      );
      final aNew = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://a/2',
        date: DateTime(2026, 1, 4),
        episodeId: 1,
      );

      final out = consolidateLatestBySeries([aOld, b, aNew]);

      expect(out.map((h) => h.url), ['https://a/2', 'https://b/1']);
    });

    test('same detail URL under different packages stays separate', () {
      final one = _row(
        package: 'pkg.one',
        detailUrl: 'https://detail/shared',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 3),
      );
      final two = _row(
        package: 'pkg.two',
        detailUrl: 'https://detail/shared',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 2),
      );

      final out = consolidateLatestBySeries([two, one]);

      expect(out.map((h) => h.package), ['pkg.one', 'pkg.two']);
    });

    test('same title under different detail URLs stays separate', () {
      // The desktop rail used to dedupe by title; two series sharing a
      // title must not collapse into one entry.
      final first = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/one',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 3),
      );
      final second = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/two',
        url: 'https://ep/2',
        date: DateTime(2026, 1, 2),
      );

      final out = consolidateLatestBySeries([second, first]);

      expect(out.map((h) => h.detailUrl), [
        'https://detail/one',
        'https://detail/two',
      ]);
    });

    test('rows without a detail URL keep their own series', () {
      final legacy1 = _row(
        package: 'test.pkg',
        detailUrl: '',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 3),
      );
      final legacy2 = _row(
        package: 'test.pkg',
        detailUrl: '',
        url: 'https://ep/2',
        date: DateTime(2026, 1, 2),
      );
      final legacy1Again = _row(
        package: 'test.pkg',
        detailUrl: '',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 4),
      );

      final out = consolidateLatestBySeries([legacy1, legacy2, legacy1Again]);

      // The refreshed ep/1 row wins its own (fallback) series; ep/2 is a
      // different fallback series and survives.
      expect(out.map((h) => h.url), ['https://ep/1', 'https://ep/2']);
      expect(out.first.date, DateTime(2026, 1, 4));
    });

    test('does not mutate the input list', () {
      final older = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 1),
      );
      final newer = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/2',
        date: DateTime(2026, 1, 2),
      );
      final input = [older, newer];

      consolidateLatestBySeries(input);

      expect(input, [older, newer]);
    });

    test('empty and single-row inputs pass through', () {
      expect(consolidateLatestBySeries(const []), isEmpty);
      final only = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 1),
      );
      expect(consolidateLatestBySeries([only]), [only]);
    });

    test(
      'a series appears at its latest row even when filtered rows remain',
      () {
        // The History page filters client-side (type/keyword/duration) before
        // consolidation. Title and type are series-level fields, so filtering
        // before consolidating keeps the same survivor as consolidating the
        // full list — this pins that contract.
        final mangaOld = _row(
          package: 'test.pkg',
          detailUrl: 'https://detail/m',
          url: 'https://m/1',
          date: DateTime(2026, 1, 1),
          type: 'manga',
        );
        final mangaNew = _row(
          package: 'test.pkg',
          detailUrl: 'https://detail/m',
          url: 'https://m/2',
          date: DateTime(2026, 1, 5),
          type: 'manga',
          episodeId: 1,
        );
        final video = _row(
          package: 'test.pkg',
          detailUrl: 'https://detail/v',
          url: 'https://v/1',
          date: DateTime(2026, 1, 3),
          type: 'bangumi',
        );

        final mangaOnly = consolidateLatestBySeries(
          [mangaOld, video, mangaNew].where((h) => h.type == 'manga').toList(),
        );

        expect(mangaOnly.map((h) => h.url), ['https://m/2']);
      },
    );
  });

  group('HistoryPageState.latestBySeries', () {
    test('derives from filteredHistory, leaves raw history untouched', () {
      final ep1 = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 1),
      );
      final ep2 = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/2',
        date: DateTime(2026, 1, 2),
        episodeId: 1,
      );
      final state = HistoryPageState(
        history: [ep1, ep2],
        filteredHistory: [ep2],
      );

      expect(state.latestBySeries.map((h) => h.url), ['https://ep/2']);
      // Readers/detail badges consume the raw list: every episode row must
      // still be there.
      expect(state.history, [ep1, ep2]);
      expect(state.filteredHistory, [ep2]);
    });
  });

  group('historySeriesKey', () {
    test('prefers detailUrl and falls back to the episode URL', () {
      final withDetail = _row(
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
        url: 'https://ep/1',
        date: DateTime(2026, 1, 1),
      );
      final legacy = _row(
        package: 'test.pkg',
        detailUrl: '',
        url: 'https://ep/9',
        date: DateTime(2026, 1, 1),
      );

      expect(historySeriesKey(withDetail), (
        package: 'test.pkg',
        detailUrl: 'https://detail/a',
      ));
      expect(historySeriesKey(legacy), (
        package: 'test.pkg',
        detailUrl: 'https://ep/9',
      ));
    });
  });
}
