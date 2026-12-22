import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_banner.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/display_title.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_continue.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';

/// Pure conversion logic behind the desktop main page.
///
/// These are the derived values the page's layout depends on: the scraped
/// title cleanup, the resume order, and the hero dock's slot
/// count. They are computed, not rendered, so they stay covered while the
/// render tests below only assert the page builds.
void main() {
  group('displayTitle', () {
    test('strips bracketed group tags', () {
      expect(
        displayTitle('[ToonsHub] Daemons of the Shadow Realm S01E17'),
        'Daemons of the Shadow Realm S01E17',
      );
    });

    test('drops everything from the first quality token onward', () {
      expect(
        displayTitle('Daemons of the Shadow Realm S01E17 1080p WEB-DL H.264'),
        'Daemons of the Shadow Realm S01E17',
      );
    });

    test('removes a leading Watch site prefix', () {
      expect(displayTitle('Watch Frieren S01E01'), 'Frieren S01E01');
    });

    test('collapses doubled spaces left by stripped segments', () {
      expect(displayTitle('[A]  [B]  Show'), 'Show');
    });

    test('falls back to the trimmed raw string when nothing survives', () {
      expect(displayTitle('  1080p  '), '1080p');
      expect(displayTitle(''), '');
    });

    test('keeps a short title whose only token is early in the string', () {
      // The quality-token cut requires start > 3, so a 4-char title before a
      // quality token is preserved rather than truncated to nothing.
      expect(displayTitle('Show 1080p'), 'Show');
    });
  });

  group('continue queue', () {
    History row(String url, int progress) => History(
      package: 'p',
      url: url,
      detailUrl: 'd',
      type: 'bangumi',
      episodeGroupId: 0,
      episodeId: 0,
      title: url,
      episodeTitle: url,
      progress: progress,
      totalProgress: 100,
      date: DateTime(2026),
    );
    final detail = Detail(
      title: 't',
      detailUrl: 'd',
      package: 'p',
      episodes: [
        ExtensionEpisodeGroup(
          title: 'g',
          urls: [
            ExtensionEpisode(name: 'One', url: 'e1'),
            ExtensionEpisode(name: 'Two', url: 'e2'),
          ],
        ),
      ],
    );

    test('unfinished rows lead, order kept inside each part', () {
      final rows = [row('a', 100), row('b', 10), row('c', 95), row('d', 0)];
      expect(continueOrder(rows).map((h) => h.url), ['b', 'd', 'a', 'c']);
    });

    test('next episode starts from zero; none after the last', () {
      final next = nextEpisodeOf(row('e1', 100), detail)!;
      expect((next.url, next.episodeTitle, next.episodeId), ('e2', 'Two', 1));
      expect(next.progress, 0);
      expect(nextEpisodeOf(row('e2', 100), detail), isNull);
      expect(nextEpisodeOf(row('gone', 100), detail), isNull);
      expect(nextEpisodeOf(row('e1', 100), null), isNull);
    });
  });

  group('next follows the story, not the list', () {
    History at(String url) => History(
      package: 'p',
      url: url,
      detailUrl: 'd',
      type: 'manga',
      episodeGroupId: 0,
      episodeId: 0,
      title: 't',
      episodeTitle: url,
      progress: 1,
      totalProgress: 10,
      date: DateTime(2026),
    );
    Detail list(List<String> names) => Detail(
      title: 't',
      detailUrl: 'd',
      package: 'p',
      episodes: [
        ExtensionEpisodeGroup(
          title: 'g',
          urls: [for (final n in names) ExtensionEpisode(name: n, url: n)],
        ),
      ],
    );

    test('newest first', () {
      final d = list(['Chapter 290', 'Chapter 289', 'Chapter 288.5', 'Ch 288']);
      expect(nextEpisodeOf(at('Chapter 289'), d)!.url, 'Chapter 290');
      expect(nextEpisodeOf(at('Chapter 289'), d)!.episodeId, 0);
      expect(nextEpisodeOf(at('Chapter 290'), d), isNull, reason: 'latest');
    });

    test('oldest first, volumes and unnumbered names', () {
      final d = list(['Vol.1 Ch.1', 'Vol.1 Ch.2', 'Vol.2 Ch.3', 'Extra']);
      expect(nextEpisodeOf(at('Vol.1 Ch.2'), d)!.url, 'Vol.2 Ch.3');
      expect(nextEpisodeOf(at('Vol.2 Ch.3'), d)!.url, 'Extra');
      expect(isNewestFirst(list(['One', 'Two']).episodes!.first.urls), isFalse);
    });
  });

  group('bannerDockSlots', () {
    test('clamps to at least one slot on a very narrow canvas', () {
      // (100 - 150) ~/ 72 is negative; the clamp is what keeps it sane.
      expect(bannerDockSlots(100), 1);
      expect(bannerDockSlots(0), 1);
    });

    test('grows by one slot per 72px of header budget', () {
      expect(bannerDockSlots(300), 2);
      expect(bannerDockSlots(444), 4);
    });

    test('caps at four slots on a wide canvas', () {
      expect(bannerDockSlots(1600), 4);
      expect(bannerDockSlots(4000), 4);
    });

    test('is monotonic across the range', () {
      var previous = bannerDockSlots(200);
      for (var w = 200.0; w <= 2000; w += 50) {
        final slots = bannerDockSlots(w);
        expect(slots, greaterThanOrEqualTo(previous));
        previous = slots;
      }
    });
  });
}
