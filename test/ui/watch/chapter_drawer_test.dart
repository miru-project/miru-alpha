import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/chapter_drawer.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _History extends HistoryPageNotifier {
  @override
  HistoryPageState build() {
    final rows = [
      for (var i = 1; i <= 143; i++)
        History(
          package: 'p',
          url: 'u$i',
          detailUrl: 'd',
          type: 'manga',
          episodeGroupId: 0,
          episodeId: 0,
          title: 'T',
          episodeTitle: 'Chapter $i',
          progress: i == 143 ? 8 : 20,
          totalProgress: 20,
          date: DateTime(2026),
        ),
    ];
    return HistoryPageState(history: rows, filteredHistory: rows);
  }
}

class _Downloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  /// 240 chapters, on 142, listed as the source does.
  Future<ProviderContainer> open(
    WidgetTester tester, {
    bool newestFirst = false,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var urls = [
      for (var i = 1; i <= 240; i++)
        ExtensionEpisode(name: 'Chapter $i', url: 'u$i'),
    ];
    if (newestFirst) urls = urls.reversed.toList();
    final param = WatchParams(
      meta: ExtensionMeta(
        name: 'S',
        version: '1',
        author: 't',
        license: 'MIT',
        lang: 'en',
        packageName: 'p',
        webSite: '',
        tags: const [],
        api: 'v2',
        type: ExtensionType.manga,
      ),
      type: ExtensionType.manga,
      url: 'u142',
      selectedGroupIndex: 0,
      selectedEpisodeIndex: urls.indexWhere((e) => e.url == 'u142'),
      name: 'T',
      detailImageUrl: '',
      detailUrl: 'd',
      savePath: null,
      epGroup: [
        ExtensionEpisodeGroup(title: 'Main', urls: urls),
        ExtensionEpisodeGroup(
          title: 'Side',
          urls: [ExtensionEpisode(name: 'Bonus', url: 'b1')],
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        historyPageProvider.overrideWith(_History.new),
        downloadProvider.overrideWith(_Downloads.new),
      ],
    );
    addTearDown(container.dispose);
    container.listen(episodeProvider(param), (_, _) {});
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
              child: child!,
            ),
          ),
          home: Builder(
            builder: (context) => Center(
              child: GestureDetector(
                onTap: () => showChapterDrawer(
                  context,
                  epProvider: episodeProvider(param),
                  openPosition: 6,
                  openTotal: 20,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await _settle(tester);
    _selected = () {
      final s = container.read(episodeProvider(param));
      return s.epGroup[s.selectedGroupIndex].urls[s.selectedEpisodeIndex].url;
    };
    return container;
  }

  MobileDetailTile row(WidgetTester tester, String url) => tester.widget(
    find.byWidgetPredicate((w) => w is MobileDetailTile && w.item.url == url),
  );

  for (final newestFirst in [false, true]) {
    testWidgets('opens on the open chapter, in story order '
        '(source newest first: $newestFirst)', (tester) async {
      await open(tester, newestFirst: newestFirst);
      expect(row(tester, 'u142').selected, isTrue);
      expect(find.text('30% read'), findsOneWidget);
      // half read, told apart from read
      expect(find.text('40% read'), findsOneWidget);
      expect(find.text('Read'), findsWidgets);
      final before = tester.getTopLeft(find.text('Chapter 141')).dy;
      expect(
        tester.getTopLeft(find.text('Chapter 142')).dy,
        greaterThan(before),
      );
      // the name says the number: no second one
      expect(row(tester, 'u142').ordinal, isFalse);
      // one text edge, glyph or not
      expect(
        tester.getTopLeft(find.text('Chapter 144')).dx,
        tester.getTopLeft(find.text('Chapter 141')).dx,
      );
    });
  }

  testWidgets('ranges jump, the target brings the open chapter back', (
    tester,
  ) async {
    await open(tester);
    // test fonts are wide: the first range may lie outside its scroller
    await tester.ensureVisible(find.text('1–100'));
    await _settle(tester);
    await tester.tap(find.text('1–100'));
    await _settle(tester);
    expect(find.text('Chapter 1'), findsOneWidget);
    expect(find.text('Chapter 142'), findsNothing);
    await tester.tap(find.byIcon(FLucideIcons.locateFixed));
    await _settle(tester);
    expect(find.text('Chapter 142'), findsOneWidget);
  });

  testWidgets('unread leaves read chapters out, not the open one', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Unread'));
    await _settle(tester);
    expect(find.text('Chapter 141'), findsNothing);
    expect(find.text('Chapter 142'), findsOneWidget);
    expect(find.text('Chapter 143'), findsOneWidget);
  });

  testWidgets('looking at another group keeps the chapter; a row opens', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Main'));
    await _settle(tester);
    await tester.tap(find.text('Side'));
    await _settle(tester);
    expect(find.text('Bonus'), findsOneWidget);
    expect(_selected(), 'u142');
    await tester.tap(find.text('Bonus'));
    await _settle(tester);
    expect(_selected(), 'b1');
    expect(find.byType(MobileDetailTile), findsNothing);
  });

  testWidgets('a row has the detail page menu', (tester) async {
    await open(tester);
    await tester.longPress(find.text('Chapter 144'));
    await _settle(tester);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    expect(_selected(), 'u142');
  });

  testWidgets('search finds a chapter by number', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(EditableText), '237');
    await _settle(tester);
    expect(find.byType(MobileDetailTile), findsOneWidget);
  });

  testWidgets('narrow phone, large text: nothing overflows', (tester) async {
    await open(tester, size: const Size(320, 640), textScale: 1.6);
    expect(tester.takeException(), isNull);
    expect(find.text('Chapter 142'), findsOneWidget);
  });
}

late String Function() _selected;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
