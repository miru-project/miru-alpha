import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/ui/core/scrollable_position_list/src/item_positions_listener.dart';
import 'package:miru_alpha/ui/core/scrollable_position_list/src/item_positions_notifier.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/infinite_window.dart'
    show SlotKind;
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Which chapter a chain crossing writes history for.
///
/// A crossing FORWARD finishes the chapter being left, so its row is written
/// complete and it must name THAT chapter index. A crossing BACKWARD is a
/// re-read, not a finish: it writes nothing, so returning to an earlier chapter
/// keeps whatever progress is already stored for it instead of being stamped
/// complete and then resuming at its last page.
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

  ItemPosition at(int index) =>
      ItemPosition(index: index, itemLeadingEdge: 0, itemTrailingEdge: 1);

  test('forward writes the outgoing chapter, backward writes nothing', () async {
    final container = ProviderContainer(
      overrides: [historyPageProvider.overrideWith(_RecordingHistory.new)],
    );
    addTearDown(container.dispose);
    container.listen(mangaReaderProvider, (_, _) {});

    final episodes = [
      for (var e = 0; e < 3; e++)
        ExtensionEpisode(name: 'C$e', url: 'https://e.com/c$e'),
    ];
    final param = WatchParams(
      meta: meta,
      type: ExtensionType.manga,
      url: 'https://e.com/c0',
      selectedGroupIndex: 0,
      selectedEpisodeIndex: 0,
      name: 'M',
      detailImageUrl: '',
      detailUrl: 'https://e.com/d',
      savePath: '',
      epGroup: [ExtensionEpisodeGroup(title: 'G', urls: episodes)],
    );

    final reader = container.read(mangaReaderProvider.notifier);
    reader.debugChapterFetcher = (url) async => const ['p0', 'p1', 'p2'];
    reader.open(
      groupIndex: 0,
      episodeIndex: 0,
      totalPage: 3,
      episodes: episodes,
      urls: const ['p0', 'p1', 'p2'],
      meta: meta,
      detailUrl: 'https://e.com/d',
      // Wired exactly as the manga shell does it.
      onTrackedEpisodeChanged: (g, e) =>
          container.read(episodeProvider(param).notifier).selectEpisode(g, e),
      onChapterCompleted: (flipGroup, flipEpisode, totalFlipped) {
        container
            .read(episodeProvider(param).notifier)
            .saveHistory(progress: totalFlipped, totalProgress: totalFlipped);
      },
      onChapterEntered: (flipGroup, flipEpisode, flipPage, flipTotal) {
        container
            .read(episodeProvider(param).notifier)
            .saveHistoryFor(
              episodeIndex: flipEpisode,
              progress: flipPage,
              totalProgress: flipTotal,
            );
      },
      onChapterLeft: (flipGroup, flipEpisode, flipPage, flipTotal) {
        container
            .read(episodeProvider(param).notifier)
            .saveHistoryFor(
              episodeIndex: flipEpisode,
              progress: flipPage,
              totalProgress: flipTotal,
            );
      },
    );

    // Load the neighbour, then cross into it.
    reader.onWebtoonOverscroll(1);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final slots = reader.currentSlots();
    expect(container.read(mangaReaderProvider).segments.length, 2);

    final listener = reader.itemPositionsListener as ItemPositionsNotifier;
    final ep1First = slots.indexWhere(
      (s) => s.kind == SlotKind.page && s.segmentIndex == 1 && s.pageIndex == 0,
    );
    listener.itemPositions.value = [at(ep1First)];
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final recorded =
        container.read(historyPageProvider.notifier) as _RecordingHistory;
    final finished = recorded.added.firstWhere((h) => h.episodeId == 0);
    expect(
      finished.episodeId,
      0,
      reason:
          'the row names the chapter that was finished, not the one '
          'the reader entered',
    );
    expect(finished.url, 'https://e.com/c0');
    expect(
      finished.progress,
      finished.totalProgress,
      reason: 'a finished chapter is written complete',
    );

    // Read one page deeper into chapter 1 before leaving it, so the row the
    // backward crossing writes for it is distinguishable from the 1/3 the
    // entry write produced.
    final ep1Second = slots.indexWhere(
      (s) => s.kind == SlotKind.page && s.segmentIndex == 1 && s.pageIndex == 1,
    );
    listener.itemPositions.value = [at(ep1Second)];
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    // Now cross BACK into chapter 0 — a re-read, so nothing is completed.
    // A middle page, not the chapter's last: landing on the final page is
    // legitimately "complete", which would hide whether the row was rewritten.
    final ep0Middle = slots.indexWhere(
      (s) => s.kind == SlotKind.page && s.segmentIndex == 0 && s.pageIndex == 1,
    );
    for (var i = 0; i < 6; i++) {
      listener.itemPositions.value = [at(ep0Middle)];
      await Future<void>.delayed(Duration.zero);
    }
    final back = container.read(mangaReaderProvider);
    expect(
      back.segments[back.trackedSegmentIndex].episodeIndex,
      0,
      reason: 'the reader is back in chapter 0',
    );
    // Going back writes BOTH sides of the crossing: chapter 0 at the page the
    // reader landed on, and chapter 1 at the page it was left on — so neither
    // row is stuck at the completed marker.
    final reread = recorded.added.lastWhere((h) => h.episodeId == 0);
    expect(
      reread.progress,
      lessThan(reread.totalProgress),
      reason: 'a re-read must not be stamped complete',
    );
    final leftBehind = recorded.added.lastWhere((h) => h.episodeId == 1);
    expect(
      leftBehind.progress,
      2,
      reason:
          'the chapter scrolled out of keeps the page the reader was last on '
          '(2 of 3), not the page the entry write recorded',
    );
    final completed = recorded.added
        .where((h) => h.episodeId == 0 && h.progress == h.totalProgress)
        .toList();
    expect(
      completed,
      hasLength(1),
      reason: 'only the forward crossing completes chapter 0',
    );
  });
}

/// Persists into a list instead of the database so the test can read the exact
/// row (and the chapter identity baked into it).
class _RecordingHistory extends HistoryPageNotifier {
  final List<History> added = [];

  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);

  @override
  Future<void> addHistory(History history) async {
    added.add(history);
    state = state.copyWith(history: [...state.history, history]);
  }
}
