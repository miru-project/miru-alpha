import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// A local (.cbz) chapter opens its anchor BEFORE the archive is read, so the
/// first `open` carries 0 pages. When the page list arrives the shell's open
/// effect re-runs, and the "already open" guard swallowed it — the reader
/// stayed at 0/0 with a black canvas forever.
///
/// `isOpenWithEmptyAnchorFor` is the discriminator that lets that re-open
/// through while still refusing a mid-flip empty-segment list.
void main() {
  setUp(() {
    MiruSettings.seedDefaultsForTest();
    MiruSettings.setSettingSync(SettingKey.mangaReadingMode, 'webToon');
  });

  final meta = ExtensionMeta(
    name: 'M',
    version: '1',
    author: 't',
    license: 'MIT',
    lang: 'en',
    packageName: 'p',
    webSite: 'https://e.com',
    tags: [],
    api: 'v2',
    type: ExtensionType.manga,
  );

  ProviderContainer fresh() {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(mangaReaderProvider, (_, _) {});
    return c;
  }

  test('an open session with a page-less anchor reports "needs re-open"', () {
    final c = fresh();
    final reader = c.read(mangaReaderProvider.notifier);

    // First open: the archive has not been read yet, so totalPage is 0.
    reader.open(
      groupIndex: 0,
      episodeIndex: 3,
      totalPage: 0,
      episodes: [
        for (var e = 0; e < 5; e++)
          ExtensionEpisode(name: 'C$e', url: 'https://e.com/c$e'),
      ],
      meta: meta,
      detailUrl: 'https://e.com/d',
    );

    expect(reader.isOpenFor(0, 3), isTrue);
    expect(
      reader.isOpenWithEmptyAnchorFor(0, 3),
      isTrue,
      reason: 'the anchor has no pages, so the page list has not arrived',
    );
    expect(reader.tracksEpisode(3), isFalse);
  });

  test('re-opening with the real page list fills the anchor', () {
    final c = fresh();
    final reader = c.read(mangaReaderProvider.notifier);

    reader.open(
      groupIndex: 0,
      episodeIndex: 3,
      totalPage: 0,
      episodes: [
        for (var e = 0; e < 5; e++)
          ExtensionEpisode(name: 'C$e', url: 'https://e.com/c$e'),
      ],
      meta: meta,
      detailUrl: 'https://e.com/d',
    );

    // The archive loaded: the shell re-runs open with the page list.
    final pages = List<String>.generate(33, (i) => 'local:/x.cbz:$i');
    reader.open(
      groupIndex: 0,
      episodeIndex: 3,
      totalPage: pages.length,
      episodes: [
        for (var e = 0; e < 5; e++)
          ExtensionEpisode(name: 'C$e', url: 'https://e.com/c$e'),
      ],
      urls: pages,
      meta: meta,
      detailUrl: 'https://e.com/d',
    );

    final state = c.read(mangaReaderProvider);
    expect(
      state.totalPage,
      33,
      reason: 'the page list must replace the anchor',
    );
    expect(state.segments.single.items!.length, 33);
    expect(reader.isOpenWithEmptyAnchorFor(0, 3), isFalse);
    expect(reader.tracksEpisode(3), isTrue);
  });

  test('a NON-empty anchor is not treated as needing a re-open', () {
    final c = fresh();
    final reader = c.read(mangaReaderProvider.notifier);

    reader.open(
      groupIndex: 0,
      episodeIndex: 1,
      totalPage: 18,
      urls: List<String>.generate(18, (i) => 'https://e.com/p$i.jpg'),
      episodes: [
        for (var e = 0; e < 5; e++)
          ExtensionEpisode(name: 'C$e', url: 'https://e.com/c$e'),
      ],
      meta: meta,
      detailUrl: 'https://e.com/d',
    );

    expect(reader.isOpenFor(0, 1), isTrue);
    expect(
      reader.isOpenWithEmptyAnchorFor(0, 1),
      isFalse,
      reason: 'a real page list must NOT re-open every effect run',
    );
  });

  /// The shell's actual skip decision, inlined here so a regression in either
  /// half of the predicate goes red. Returns true when the open effect would
  /// bail out (i.e. NOT re-open).
  bool shellSkipsReopen(
    MangaReader reader, {
    required int group,
    required int episode,
    required int? resumePage,
  }) {
    if (reader.tracksEpisode(episode) && !reader.needsResumeAdopt(resumePage)) {
      return true;
    }
    if (reader.isOpenFor(group, episode) &&
        !reader.isOpenWithEmptyAnchorFor(group, episode) &&
        !reader.needsResumeAdopt(resumePage)) {
      return true;
    }
    return false;
  }

  test(
    'NEGATIVE CONTROL: the shell skips re-open only for a NON-empty anchor',
    () {
      final c = fresh();
      final reader = c.read(mangaReaderProvider.notifier);
      final episodes = [
        for (var e = 0; e < 5; e++)
          ExtensionEpisode(name: 'C$e', url: 'https://e.com/c$e'),
      ];

      // Page-less local anchor: the shell MUST re-open when pages land.
      reader.open(
        groupIndex: 0,
        episodeIndex: 3,
        totalPage: 0,
        episodes: episodes,
        meta: meta,
        detailUrl: 'https://e.com/d',
      );
      expect(
        shellSkipsReopen(reader, group: 0, episode: 3, resumePage: null),
        isFalse,
        reason: 'an empty anchor must let the refill re-open through',
      );

      // Same session, pages now present: the shell must NOT re-open again.
      final pages = List<String>.generate(33, (i) => 'local:/x.cbz:$i');
      reader.open(
        groupIndex: 0,
        episodeIndex: 3,
        totalPage: pages.length,
        urls: pages,
        episodes: episodes,
        meta: meta,
        detailUrl: 'https://e.com/d',
      );
      expect(
        shellSkipsReopen(reader, group: 0, episode: 3, resumePage: null),
        isTrue,
        reason: 'once filled, the session must not be torn down every run',
      );
    },
  );
}
