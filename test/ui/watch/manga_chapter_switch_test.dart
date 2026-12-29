import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/chapter_watch_cache.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/watch/load_entry.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/manag_image.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_bottom_bar.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_chapter_label.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _History extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);

  @override
  Future<void> addHistory(History history) async {
    final rows = [
      history,
      for (final h in state.history)
        if (h.url != history.url) h,
    ];
    state = HistoryPageState(history: rows, filteredHistory: rows);
  }
}

class _Downloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

/// Next, Previous and the chapter list, through the real watch entry.
void main() {
  late ProviderContainer container;
  late WatchParams param;
  late MangaReader reader;

  setUpAll(() async {
    await I18nStatic.warmUp();
    MiruRequest.ensureInitalized(host: 'http://127.0.0.1:1');
  });

  // chapter i (0-based): 6 + i pages, named after it; one chapter has as many
  // pages as its neighbour in [same]
  List<String> pagesOf(int i, {bool same = false}) => [
    for (var p = 0; p < (same ? 6 : 6 + i); p++) 'https://e.com/c$i/p$p',
  ];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  final slow = <String, Completer<void>>{};

  Future<void> enter(
    WidgetTester tester, {
    required MangaReadMode mode,
    int at = 1,
    bool same = false,
  }) async {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    MiruSettings.seedDefaultsForTest();
    MiruSettings.setSettingSync(SettingKey.mangaReadingMode, mode.name);
    slow.clear();
    WatchChapterCache.clear();
    final resolver = WatchChapterCache.resolver;
    addTearDown(() {
      WatchChapterCache.resolver = resolver;
      WatchChapterCache.clear();
    });
    WatchChapterCache.resolver =
        ({
          required watchUrl,
          required detailUrl,
          required meta,
          mirrorUrl,
        }) async {
          await slow[watchUrl]?.future;
          return WatchResult(
            data: ExtensionMangaWatch(
              urls: pagesOf(int.parse(watchUrl.split('c').last), same: same),
            ),
          );
        };
    param = WatchParams(
      meta: ExtensionMeta(
        name: 'M',
        version: '1',
        author: 't',
        license: 'MIT',
        lang: 'en',
        packageName: 'p',
        webSite: '',
        tags: const [],
        api: 'v1',
        type: ExtensionType.manga,
      ),
      type: ExtensionType.manga,
      url: 'c$at',
      selectedGroupIndex: 0,
      selectedEpisodeIndex: at,
      name: 'Title',
      detailImageUrl: '',
      detailUrl: 'd',
      savePath: null,
      epGroup: [
        for (final title in ['Main', 'Side'])
          ExtensionEpisodeGroup(
            title: title,
            urls: [
              for (var i = 0; i < 6; i++)
                ExtensionEpisode(
                  name: '$title $i',
                  url: title == 'Main' ? 'c$i' : 'side-c${i + 10}',
                ),
            ],
          ),
      ],
    );
    container = ProviderContainer(
      overrides: [
        historyPageProvider.overrideWith(_History.new),
        downloadProvider.overrideWith(_Downloads.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (_, child) => FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
            child: child!,
          ),
          home: WatchLoadEntry(param: param),
        ),
      ),
    );
    await settle(tester);
    reader = container.read(mangaReaderProvider.notifier);
  }

  int chapter() => container.read(episodeProvider(param)).selectedEpisodeIndex;

  /// Page the canvas really shows at the top.
  String onScreen(WidgetTester tester) {
    final shown =
        find
            .byType(MangaImage)
            .evaluate()
            .map((e) => (e.widget as MangaImage, e.renderObject! as RenderBox))
            .where((e) => e.$2.hasSize)
            .map(
              (e) =>
                  (e.$1.imageUrl, e.$2.localToGlobal(Offset.zero) & e.$2.size),
            )
            .where(
              (e) =>
                  e.$2.bottom > 1 &&
                  e.$2.top < 914 &&
                  e.$2.right > 1 &&
                  e.$2.left < 411,
            )
            .toList()
          ..sort((a, b) => a.$2.top.compareTo(b.$2.top));
    return shown.first.$1.replaceFirst('https://e.com/', '');
  }

  void agrees(WidgetTester tester, int ep, {int page = 0}) {
    expect(chapter(), ep);
    final state = container.read(mangaReaderProvider);
    expect(state.segments[state.trackedSegmentIndex].episodeIndex, ep);
    expect(state.itemPosition, page);
    expect(onScreen(tester), 'c$ep/p$page');
    expect(tester.takeException(), isNull);
  }

  Future<void> press(WidgetTester tester, IconData icon) async {
    reader.setHudVisible(true);
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(ReaderBottomBar),
        matching: find.byIcon(icon),
      ),
    );
    await settle(tester);
  }

  /// Scrolls until the reader itself has gone on to [ep].
  Future<void> cross(WidgetTester tester, int ep) async {
    final dy = ep > chapter() ? -300.0 : 300.0;
    for (var i = 0; i < 60 && chapter() != ep; i++) {
      await tester.dragFrom(const Offset(200, 450), Offset(0, dy));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle(tester);
    expect(chapter(), ep);
  }

  for (final mode in MangaReadMode.values) {
    for (final same in [false, true]) {
      testWidgets('${mode.name}: next and previous open the chapter '
          '(same page count: $same)', (tester) async {
        await enter(tester, mode: mode, same: same);
        agrees(tester, 1);
        await press(tester, FLucideIcons.skipForward);
        final next = mode == MangaReadMode.rightToLeft ? 0 : 2;
        agrees(tester, next);
        // cached by now: no loading pass
        await press(tester, FLucideIcons.skipBack);
        agrees(tester, 1);
        await press(tester, FLucideIcons.skipForward);
        agrees(tester, next);
      });
    }
  }

  testWidgets('paged: a chapter opens on its own page, not the last one\'s', (
    tester,
  ) async {
    await enter(tester, mode: MangaReadMode.standard);
    reader.jumpTo(3);
    await settle(tester);
    await press(tester, FLucideIcons.skipForward);
    agrees(tester, 2);
    reader.jumpTo(5);
    await settle(tester);
    await press(tester, FLucideIcons.skipBack);
    agrees(tester, 1, page: 3);
    await press(tester, FLucideIcons.skipForward);
    agrees(tester, 2, page: 5);
  });

  testWidgets('webtoon: next and previous work after scrolling across', (
    tester,
  ) async {
    await enter(tester, mode: MangaReadMode.webToon);
    await cross(tester, 2);
    // the chapter left is still in the window, and finished: from its start
    await press(tester, FLucideIcons.skipBack);
    agrees(tester, 1);
    await press(tester, FLucideIcons.skipForward);
    expect(chapter(), 2);
    expect(onScreen(tester), startsWith('c2/'));
    await press(tester, FLucideIcons.skipForward);
    agrees(tester, 3);
    await press(tester, FLucideIcons.skipForward);
    agrees(tester, 4);
    // scrolling still goes on from there
    await cross(tester, 5);
  });

  testWidgets('the chapter list opens a chapter of the window', (tester) async {
    await enter(tester, mode: MangaReadMode.webToon);
    await cross(tester, 2);
    reader.setHudVisible(true);
    await settle(tester);
    MobileDetailTile row(String url) => tester.widget(
      find.byWidgetPredicate((w) => w is MobileDetailTile && w.item.url == url),
    );
    await tester.tap(find.byIcon(FLucideIcons.tableOfContents));
    await settle(tester);
    expect(row('c2').selected, isTrue);
    row('c1').onPress!();
    await settle(tester);
    agrees(tester, 1);
    await tester.tap(find.byIcon(FLucideIcons.tableOfContents));
    await settle(tester);
    expect(row('c1').selected, isTrue);
    expect(row('c2').selected, isFalse);
  });

  testWidgets('a slow chapter keeps the HUD up and never shows the old pages '
      'as its own', (tester) async {
    await enter(tester, mode: MangaReadMode.webToon);
    slow['c2'] = Completer();
    await press(tester, FLucideIcons.skipForward);
    expect(chapter(), 2);
    expect(find.byType(ReaderBottomBar), findsOneWidget);
    expect(container.read(mangaReaderProvider).hudVisible, isTrue);
    expect(find.byType(MangaImage), findsNothing);
    expect(find.byType(FCircularProgress), findsWidgets);
    slow['c2']!.complete();
    await settle(tester);
    agrees(tester, 2);
    expect(container.read(mangaReaderProvider).hudVisible, isTrue);
  });

  testWidgets('another group with the same place opens', (tester) async {
    await enter(tester, mode: MangaReadMode.webToon);
    container.read(episodeProvider(param).notifier).selectEpisode(1, 1);
    await settle(tester);
    expect(onScreen(tester), 'c11/p0');
  });

  testWidgets('the name slides in from the side it was gone to', (
    tester,
  ) async {
    await enter(tester, mode: MangaReadMode.webToon);
    reader.setHudVisible(true);
    await settle(tester);
    Finder name(String text) => find.descendant(
      of: find.byType(ReaderChapterLabel),
      matching: find.text(text),
    );
    final rest = tester.getTopLeft(name('Main 1')).dx;

    Future<void> go(
      IconData icon, {
      required String to,
      required int side,
    }) async {
      final from = tester
          .widget<ReaderChapterLabel>(find.byType(ReaderChapterLabel))
          .label;
      await tester.tap(
        find.descendant(
          of: find.byType(ReaderBottomBar),
          matching: find.byIcon(icon),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect((tester.getTopLeft(name(to)).dx - rest).sign, side);
      expect((tester.getTopLeft(name(from)).dx - rest).sign, -side);
      await settle(tester);
      expect(name(from), findsNothing);
      expect(tester.getTopLeft(name(to)).dx, rest);
    }

    await go(FLucideIcons.skipForward, to: 'Main 2', side: 1);
    await go(FLucideIcons.skipBack, to: 'Main 1', side: -1);
  });
}
