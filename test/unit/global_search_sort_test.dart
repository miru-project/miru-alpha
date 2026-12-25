// The three result orders, and reading a date out of a free-text `update`.
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/search/global_search_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';

GlobalSearchEntry _e(
  String title, {
  String source = 'A',
  bool pinned = false,
  String update = '',
  int origin = 0,
  int page = 1,
}) => GlobalSearchEntry(
  meta: ExtensionMeta(
    name: source,
    version: '1',
    author: '',
    license: '',
    lang: 'en',
    packageName: source,
    webSite: '',
    tags: const [],
    api: '1',
    type: ExtensionType.manga,
  ),
  item: ExtensionListItem(title: title, url: title, cover: '', update: update),
  sourcePinned: pinned,
  origin: origin,
  page: page,
);

List<String> _order(List<GlobalSearchEntry> entries, SearchSortMode sort) => [
  for (final e in orderGlobalResults(entries, sort, 'Frieren')) e.item.title,
];

void main() {
  test('relevance: exact, starts with, contains; pinned wins a tie', () {
    expect(
      _order([
        _e('Other'),
        _e('Sousou no Frieren'),
        _e('Frieren S2'),
        _e('Frieren S3', source: 'B', pinned: true, origin: 5),
        _e('frieren'),
      ], .relevance),
      ['frieren', 'Frieren S3', 'Frieren S2', 'Sousou no Frieren', 'Other'],
    );
  });

  test('latest: dates and ages together, undated last by relevance', () {
    String ago(Duration d) => DateTime.now().subtract(d).toIso8601String();
    expect(
      _order([
        _e('months', update: '3 months ago'),
        _e('Other', update: 'Episode 12'),
        _e('Frieren'),
        _e('days', update: ago(const Duration(days: 2))),
        _e('minutes', update: '5 minutes ago'),
        _e('old', update: '2020-01-01'),
        _e('hour', update: 'an hour ago'),
      ], .latest),
      ['minutes', 'hour', 'days', 'months', 'old', 'Frieren', 'Other'],
    );
  });

  test('source priority: pinned, then by name whatever the case', () {
    expect(
      _order([
        _e('1', source: 'beta'),
        _e('2', source: 'Alpha'),
        _e('3', source: 'Zulu', pinned: true),
      ], .sourcePriority),
      ['3', '2', '1'],
    );
  });

  test('ties keep the source order across pages, however many', () {
    final entries = [
      for (var page = 1; page <= 3; page++)
        for (var i = 0; i < 30; i++)
          _e('Frieren $page-$i', page: page, origin: i),
    ];
    final want = [for (final e in entries) e.item.title];
    for (final sort in SearchSortMode.values) {
      expect(_order(entries.reversed.toList(), sort), want, reason: '$sort');
    }
  });

  test('parseUpdateDate reads dates and ages, not other numbers', () {
    final now = DateTime(2026, 6, 1, 12);
    DateTime? at(String raw) => parseUpdateDate(raw, now: now);
    expect(at('2024-01-15'), DateTime(2024, 1, 15));
    expect(at('2024/01/15'), DateTime(2024, 1, 15));
    expect(at('2024-01-15 10:30:00'), DateTime(2024, 1, 15, 10, 30));
    expect(at('2024-01-15T10:30:00Z'), DateTime.utc(2024, 1, 15, 10, 30));
    expect(at('3h'), now.subtract(const Duration(hours: 3)));
    expect(at('Ch. 5 - 2 days ago'), now.subtract(const Duration(days: 2)));
    expect(at('1 month ago'), now.subtract(const Duration(days: 30)));
    expect(at('Yesterday'), now.subtract(const Duration(days: 1)));
    for (final raw in [
      '',
      'Episode 12',
      'Season 2 Movie',
      '12 Days of Christmas',
      '20240115',
      'Vol. 3',
    ]) {
      expect(at(raw), isNull, reason: raw);
    }
  });
}
