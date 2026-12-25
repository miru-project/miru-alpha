import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/watch/saved_place.dart';

List<ExtensionEpisode> _urls(int n, {bool newestFirst = false}) {
  final all = [
    for (var i = 1; i <= n; i++)
      ExtensionEpisode(name: 'Chapter $i', url: '$i'),
  ];
  return newestFirst ? all.reversed.toList() : all;
}

/// Chapter → percent; opened in the order given.
List<History> _read(Map<int, int> chapters) => [
  for (final (at, e) in chapters.entries.indexed)
    History(
      package: 'p',
      url: '${e.key}',
      detailUrl: 'd',
      type: 'manga',
      episodeGroupId: 0,
      episodeId: 0,
      title: '',
      episodeTitle: '',
      progress: e.value,
      totalProgress: 100,
      date: DateTime(2026, 1, 1).add(Duration(hours: at)),
    ),
];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await I18nStatic.warmUp();
  });

  String? next(List<ExtensionEpisode> urls, Map<int, int> read) {
    final i = resumeIndex(urls, _read(read));
    return i == null ? null : urls[i].url;
  }

  for (final newestFirst in [false, true]) {
    group(newestFirst ? 'newest first' : 'oldest first', () {
      final urls = _urls(10, newestFirst: newestFirst);
      test(
        'nothing read: the first chapter',
        () => expect(next(urls, {}), '1'),
      );
      test('the one opened last, not the first started', () {
        expect(next(urls, {2: 9, 4: 5, 3: 30}), '3');
      });
      test('finished: the next one', () => expect(next(urls, {5: 100}), '6'));
      test('finished: past what is already read', () {
        expect(next(urls, {6: 100, 5: 100}), '7');
      });
      test('caught up: an earlier gap, else the last', () {
        expect(next(urls, {3: 40, 10: 100}), '1');
        expect(next(urls, {for (var i = 1; i <= 10; i++) i: 100}), '10');
      });
    });
  }
  test('no episodes', () => expect(next([], {}), isNull));

  test('numbers come from the name, else from the place', () {
    expect(episodeNumber('Chapter 143: The 7th', 3), '143');
    expect(episodeNumber('Ep. 007', 0), '7');
    expect(episodeNumber('第12.5話', 0), '12.5');
    expect(episodeNumber('Romance Dawn 2', 4), '5');
    expect(episodeNumber('0', 0), '1');
  });

  test('the player says the number the source gives', () {
    List<ExtensionEpisode> urls(List<String> names) => [
      for (final n in names) ExtensionEpisode(name: n, url: n),
    ];
    // a second season
    final season = urls(['Episode 13', 'Episode 14: Home', 'Episode 14.5']);
    expect(episodeLineAt(season, 0), 'Episode 13');
    expect(episodeLineAt(season, 1), 'Episode 14 · Home');
    expect(episodeLineAt(season, 2), 'Episode 14.5');
    // newest first
    expect(episodeLineAt(urls(['Episode 3', 'Episode 2']), 0), 'Episode 3');
    // names without one: the place in the list
    expect(episodeLineAt(urls(['Pilot', 'Home']), 1), 'Episode 2 · Home');
    expect(episodeLineAt(season, 3), '');
    expect(episodeLineAt(null, 0), '');
  });

  test('a short look keeps a place and a finished mark', () {
    bool keeps(int progress, int total, int at) => keepsSavedPlace(
      _read({1: 0}).single
        ..progress = progress
        ..totalProgress = total,
      Duration(seconds: at),
    );
    expect(keeps(1, 1, 5), isTrue, reason: 'marked, never opened');
    expect(keeps(1400, 1400, 5), isTrue);
    expect(keeps(1, 1, 90), isFalse, reason: 'watching it again');
    expect(keeps(512, 1400, 5), isTrue);
    expect(keeps(5, 1400, 8), isFalse);
  });

  test('each title keeps its own group', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final a = detailPageProviderProvider((package: 'p', detailUrl: 'a'));
    final b = detailPageProviderProvider((package: 'p', detailUrl: 'b'));
    c
      ..listen(a, (_, _) {})
      ..listen(b, (_, _) {});
    c.read(a.notifier).setEpGroup(2);
    c.read(b.notifier).setEpGroup(0);
    expect(c.read(a).epGroupIdx, 2);
  });

  group('several groups', () {
    ExtensionEpisodeGroup group(String t, Iterable<int> chapters) =>
        ExtensionEpisodeGroup(
          title: t,
          urls: [
            for (final c in chapters) ExtensionEpisode(name: '$c', url: '$c'),
          ],
        );
    final seasons = [
      group('S1', [1, 2, 3]),
      group('S2', [4, 5, 6]),
    ];

    test('the one opened last', () {
      expect(resumeGroup(seasons, const []), 0);
      expect(resumeGroup([group('Sub', []), ...seasons], const []), 1);
      expect(resumeGroup([group('Sub', [])], const []), 0);
      expect(resumeGroup(seasons, _read({1: 100, 5: 20})), 1);
      expect(resumeGroup(seasons, _read({5: 20, 1: 100})), 0);
    });
    test('shared episodes: the group it was opened from', () {
      final both = [
        group('Sub', [1, 2]),
        group('Dub', [1, 2]),
      ];
      final row = _read({1: 20}).single..episodeGroupId = 1;
      expect(resumeGroup(both, [row]), 1);
      // stale index: the first that has it
      row.episodeGroupId = 9;
      expect(resumeGroup(both, [row]), 0);
    });
    test('progress is per group', () {
      final read = _read({1: 100, 2: 100, 4: 100, 5: 50});
      expect([for (final g in seasons) finishedCount(g.urls, read)], [2, 1]);
    });
  });
}
