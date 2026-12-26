import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderContainer;
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/infinite_window.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Pure window-math tests for the manga reader's infinite scroll.
///
/// The reader runs against a bare container: no widget tree, no network.
ProviderContainer _container() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

final _meta = ExtensionMeta(
  name: 'Synthetic manga',
  version: '1',
  author: 'test',
  license: 'MIT',
  lang: 'en',
  packageName: 'test.manga',
  webSite: 'https://example.com',
  tags: [],
  api: 'v2',
  type: ExtensionType.manga,
);

List<ExtensionEpisode> _episodes(int count) => [
  for (var i = 0; i < count; i++)
    ExtensionEpisode(name: 'Chapter ${i + 1}', url: 'chapter-${i + 1}'),
];

List<String> _pages(String chapter, int count) => [
  for (var i = 0; i < count; i++) '$chapter-p$i',
];

/// Opens the reader in webtoon mode.
void _open(
  ProviderContainer container, {
  required List<ExtensionEpisode> episodes,
  required int episodeIndex,
  List<String>? urls,
}) {
  // Hold a subscription for the whole test: without one the auto-dispose
  // provider is torn down between `read` calls across an await, wiping the
  // window.
  container.listen(mangaReaderProvider, (_, _) {});
  final notifier = container.read(mangaReaderProvider.notifier);
  notifier.open(
    groupIndex: 0,
    episodeIndex: episodeIndex,
    totalPage: urls?.length ?? 3,
    episodes: episodes,
    urls: urls,
    meta: _meta,
    detailUrl: 'detail',
  );
}

void main() {
  setUp(() {
    MiruSettings.seedDefaultsForTest();
    MiruSettings.setSettingSync(SettingKey.mangaReadingMode, 'webToon');
  });

  group('slot math', () {
    test('single loaded anchor yields pages only (no junctions)', () {
      final container = _container();
      _open(
        container,
        episodes: _episodes(3),
        episodeIndex: 0,
        urls: _pages('chapter-1', 3),
      );
      final slots = container.read(mangaReaderProvider.notifier).currentSlots();
      expect(slots.map((s) => s.kind).toList(), [
        SlotKind.seriesStart,
        SlotKind.page,
        SlotKind.page,
        SlotKind.page,
      ]);
    });

    test('junction lands between the two loaded chapters', () {
      final slots = buildSlots(
        [
          ChapterSegment<String>(
            episodeIndex: 0,
            name: 'A',
            url: 'a',
            items: const ['a0', 'a1'],
          ),
          ChapterSegment<String>(
            episodeIndex: 1,
            name: 'B',
            url: 'b',
            items: const ['b0'],
          ),
        ],
        atSeriesStart: true,
        atSeriesEnd: true,
      );
      expect(slots.map((s) => s.kind).toList(), [
        SlotKind.seriesStart,
        SlotKind.page,
        SlotKind.page,
        SlotKind.junction,
        SlotKind.page,
        SlotKind.seriesEnd,
      ]);
    });

    test('loading segment contributes one placeholder slot', () {
      final slots = buildSlots(
        [
          ChapterSegment<String>(
            episodeIndex: 1,
            name: 'B',
            url: 'b',
            items: const ['b0'],
          ),
          ChapterSegment<String>(
            episodeIndex: 2,
            name: 'C',
            url: 'c',
            items: null,
            loading: true,
          ),
        ],
        atSeriesStart: false,
        atSeriesEnd: false,
      );
      expect(slots.map((s) => s.kind).toList(), [
        SlotKind.page,
        SlotKind.junction,
        SlotKind.loading,
      ]);
    });

    test('failed segment contributes one error slot', () {
      final slots = buildSlots(
        [
          ChapterSegment<String>(
            episodeIndex: 1,
            name: 'B',
            url: 'b',
            items: const ['b0'],
          ),
          ChapterSegment<String>(
            episodeIndex: 2,
            name: 'C',
            url: 'c',
            items: null,
            failed: true,
          ),
        ],
        atSeriesStart: false,
        atSeriesEnd: false,
      );
      expect(slots.last.kind, SlotKind.error);
    });
  });

  group('infinite window', () {
    test('opening seeds the anchor chapter with real pages', () {
      final container = _container();
      _open(
        container,
        episodes: _episodes(3),
        episodeIndex: 1,
        urls: _pages('chapter-2', 4),
      );
      final state = container.read(mangaReaderProvider);
      expect(state.segments, hasLength(1));
      expect(state.segments.single.episodeIndex, 1);
      expect(state.totalPage, 4);
      expect(state.itemPosition, 0);
      expect(state.trackedSegmentIndex, 0);
    });
  });
}
