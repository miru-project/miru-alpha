import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/manga_reader.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/manga_page_error.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_canvas_theme.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_page_scrubber.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_top_bar.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _Episodes extends EpisodeNotifier {
  @override
  Future<void> Function() prepareHistorySave({
    required int progress,
    required int totalProgress,
    int? episodeIndex,
  }) => () async {};
}

class _History extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);
}

final _meta = ExtensionMeta(
  name: 'T',
  version: '1',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: 't.pkg',
  webSite: 'https://example.com',
  tags: const [],
  api: 'v2',
  type: ExtensionType.manga,
);

WatchParams _params() => WatchParams(
  meta: _meta,
  type: ExtensionType.manga,
  url: 'https://example.com/c1',
  selectedGroupIndex: 0,
  selectedEpisodeIndex: 1,
  name: 'Title',
  detailImageUrl: '',
  detailUrl: 'https://example.com/d',
  savePath: null,
  epGroup: [
    ExtensionEpisodeGroup(
      title: 'V',
      urls: [
        for (var i = 1; i <= 3; i++)
          ExtensionEpisode(name: 'C$i', url: 'https://example.com/c$i'),
      ],
    ),
  ],
);

void main() {
  late ProviderContainer container;
  late WatchParams params;

  setUpAll(() => MiruRequest.ensureInitalized(host: 'http://127.0.0.1:1'));

  Future<MangaReader> open(
    WidgetTester tester, {
    MangaReadMode mode = MangaReadMode.standard,
    Size size = const Size(412, 915),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    MiruSettings.seedDefaultsForTest();
    MiruSettings.setSettingSync(SettingKey.mangaReadingMode, mode.name);
    params = _params();
    container = ProviderContainer(
      overrides: [
        episodeProvider(params).overrideWith(_Episodes.new),
        historyPageProvider.overrideWith(_History.new),
      ],
    );
    addTearDown(container.dispose);
    final theme = ThemeUtils.getThemeData(MiruThemes.zinc.light);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (_, child) => FTheme(data: theme, child: child!),
          home: MiruMangaReader(
            value: ExtensionMangaWatch(
              urls: [
                for (var i = 0; i < 12; i++) 'https://example.com/p$i.png',
              ],
            ),
            name: 'Title',
            meta: _meta,
            url: 'https://example.com/c1',
            detailUrl: 'https://example.com/d',
            epProvider: episodeProvider(params),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    return container.read(mangaReaderProvider.notifier);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  int page() => container.read(mangaReaderProvider).page;

  testWidgets('HUD: every button is 44+, none dead, none overlapping', (
    tester,
  ) async {
    final reader = await open(tester, size: const Size(320, 640));
    reader.setHudVisible(true);
    await settle(tester);
    final buttons = find.byType(FButton).evaluate().where((e) {
      return e.findAncestorWidgetOfExactType<MangaPageError>() == null;
    }).toList();
    expect(buttons, hasLength(5)); // back, settings, skip x2, chapter
    final boxes = [
      for (final b in buttons)
        tester.getRect(find.byElementPredicate((e) => e == b)),
    ];
    for (final (i, box) in boxes.indexed) {
      expect(box.width, greaterThanOrEqualTo(44));
      expect(box.height, greaterThanOrEqualTo(44));
      expect((buttons[i].widget as FButton).onPress, isNotNull);
      for (final other in boxes.skip(i + 1)) {
        expect(box.overlaps(other), isFalse);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('edge taps and scrubber follow the reading direction', (
    tester,
  ) async {
    for (final (mode, nextX) in [
      (MangaReadMode.standard, 400.0),
      (MangaReadMode.rightToLeft, 12.0),
    ]) {
      final reader = await open(tester, mode: mode);
      expect(page(), 1);
      await tester.tapAt(Offset(nextX, 200));
      await settle(tester);
      expect(page(), 2, reason: '${mode.name} next edge');
      await tester.tapAt(Offset(412 - nextX, 200));
      await settle(tester);
      expect(page(), 1, reason: '${mode.name} previous edge');

      reader.setHudVisible(true);
      await settle(tester);
      // 3 px under the row's top: outside forui's own 25 px hit box
      final box = tester.getRect(
        find
            .descendant(
              of: find.byType(ReaderPageScrubber),
              matching: find.byType(LayoutBuilder),
            )
            .first,
      );
      expect(box.height, 44);
      final end = nextX > 200 ? box.right - 2 : box.left + 2;
      await tester.tapAt(Offset(end, box.top + 3));
      await settle(tester);
      expect(page(), 12, reason: '${mode.name} scrub to the end');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('skip buttons: forward is the side the pages come from', (
    tester,
  ) async {
    await open(tester, mode: MangaReadMode.rightToLeft);
    final tips = tester
        .widgetList<ReaderIconAction>(find.byType(ReaderIconAction))
        .map((a) => (a.icon, a.tooltip))
        .toList();
    expect(
      tips,
      contains((FLucideIcons.skipBack, 'reader.manga.next')),
      reason: '$tips',
    );
  });

  testWidgets('light app on the black canvas: what sits on it is readable', (
    tester,
  ) async {
    await open(tester);
    final canvas = tester.element(
      find
          .descendant(
            of: find.byType(ReaderCanvasTheme),
            matching: find.byType(PageView),
          )
          .first,
    );
    final colors = FTheme.of(canvas).colors;
    expect(contrastRatio(colors.foreground, Colors.black), greaterThan(7));
    expect(
      contrastRatio(colors.mutedForeground, Colors.black),
      greaterThan(4.5),
    );
  });

  testWidgets('changing the canvas keeps the page', (tester) async {
    final reader = await open(tester);
    reader.jumpTo(4);
    await settle(tester);
    final before = tester.state(find.byType(PageView));
    reader.setCanvasBackground(MangaCanvasBackground.light);
    await settle(tester);
    expect(page(), 5);
    expect(tester.state(find.byType(PageView)), same(before));
  });

  testWidgets('drag bubble: page number readable, slider does not shift', (
    tester,
  ) async {
    final reader = await open(tester);
    reader.setHudVisible(true);
    await settle(tester);
    final slider = find.descendant(
      of: find.byType(ReaderPageScrubber),
      matching: find.byType(FSlider),
    );
    final rest = tester.getRect(slider);
    final drag = await tester.startGesture(
      rest.centerLeft + const Offset(12, 0),
    );
    await drag.moveBy(const Offset(40, 0));
    await drag.moveTo(rest.centerRight - const Offset(40, 0));
    await settle(tester);
    expect(tester.getRect(slider), rest);

    final shown = tester
        .widget<Text>(find.byKey(const ValueKey('scrub-page-label')))
        .data!;
    final bubble = find.descendant(
      of: find.byType(Overlay),
      matching: find.byWidgetPredicate(
        (w) => w is Text && w.data == shown && w.key == null,
      ),
    );
    expect(bubble, findsOneWidget);
    final text = tester.renderObject<RenderParagraph>(
      find.descendant(of: bubble, matching: find.byType(RichText)),
    );
    final colors = FTheme.of(tester.element(slider)).colors;
    // forui fills the bubble with `foreground`
    expect(
      contrastRatio(text.text.style!.color!, colors.foreground),
      greaterThan(4.5),
    );
    await drag.up();
    await settle(tester);
  });

  test('ticks: every page while they fit, then round page numbers', () {
    expect(scrubberTickPages(12, 260), [for (var p = 1; p <= 12; p++) p]);
    expect(scrubberTickPages(40, 260), [5, 10, 15, 20, 25, 30, 35, 40]);
    expect(scrubberTickPages(1, 260), isEmpty);
    for (var total = 2; total <= 2000; total++) {
      final pages = scrubberTickPages(total, 260);
      if (pages.length < 2) continue;
      final gap = (pages[1] - pages[0]) * 260 / (total - 1);
      expect(gap, greaterThanOrEqualTo(14), reason: '$total pages');
    }
  });
}
