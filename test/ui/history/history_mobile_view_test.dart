// Mobile History: search, facet counts, date sections, remove + undo path.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/widget/swipe_reveal.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/history/views/history_mobile_view.dart';
import 'package:miru_alpha/ui/features/history/widget/history_grid_tile.dart';
import 'package:miru_alpha/ui/features/history/widget/history_row.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class _History extends HistoryPageNotifier {
  _History(this.rows, this.isLoading);
  final List<History> rows;
  final bool isLoading;

  @override
  HistoryPageState build() => HistoryPageState(
    history: rows,
    filteredHistory: rows,
    loading: isLoading,
  );

  @override
  Future<void> persistRemoval(List<History> rows) async {}
}

class _Extensions extends ExtensionPageNotifier {
  @override
  ExtensionPageModel build() => ExtensionPageModel(
    fetchedRepo: const [],
    extensionList: const [],
    installedPackages: const [],
    metaData: [_meta('raw', 'Rawkuma'), _meta('ani', 'AniGoGo')],
    sourceIndex: 0,
  );
}

class _App extends ApplicationController {
  @override
  ApplicationState build() => ApplicationState(
    themeText: 'light',
    baseColor: 'zinc',
    primaryColor: 'zinc',
    themeData: FThemeData(touch: true, colors: FColors.neutralLight),
    themeMode: ThemeMode.system,
    language: 'en',
  );
}

ExtensionMeta _meta(String package, String name) => ExtensionMeta(
  name: name,
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: package,
  webSite: '',
  tags: const [],
  api: '1',
  type: ExtensionType.manga,
);

final _now = DateTime.now();

History _row(
  String title, {
  String package = 'raw',
  String type = 'manga',
  int progress = 5,
  DateTime? date,
}) => History(
  package: package,
  url: '$title/ep',
  detailUrl: title,
  type: type,
  episodeGroupId: 0,
  episodeId: 0,
  title: title,
  episodeTitle: '1',
  progress: progress,
  totalProgress: 10,
  date: date ?? _now,
);

final _rows = [
  _row('Berserk'),
  _row('Frieren', package: 'ani', type: 'bangumi'),
  _row('Dungeon Meshi', progress: 10),
];

Future<ProviderContainer> _pump(
  WidgetTester tester,
  List<History> rows, {
  bool loading = false,
  double textScale = 1,
  Size size = const Size(400, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      historyPageProvider.overrideWith(() => _History(rows, loading)),
      extensionPageProvider.overrideWith(_Extensions.new),
      applicationControllerProvider.overrideWith(_App.new),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: child!,
          ),
        ),
        home: const HistoryMobileView(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  return c;
}

List<String> _titles(WidgetTester tester) => [
  for (final r in tester.widgetList<HistoryRow>(find.byType(HistoryRow)))
    r.item.title,
];

/// Rail scrolls: bring the pill in first.
Future<void> _tapPill(WidgetTester tester, String label) async {
  await tester.ensureVisible(_pill(label));
  await tester.pumpAndSettle();
  await tester.tap(_pill(label));
  await tester.pumpAndSettle();
}

/// 'label count'.
Finder _pill(String text) => find.byWidgetPredicate(
  (w) => w is SearchPill && '${w.label} ${w.count}' == text,
  skipOffstage: false,
);

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  group('historySectionOf', () {
    final now = DateTime(2026, 3, 10, 0, 10);
    test('calendar days, not elapsed hours', () {
      expect(
        historySectionOf(DateTime(2026, 3, 9, 23, 50), now),
        HistorySection.yesterday,
      );
      expect(historySectionOf(now, now), HistorySection.today);
      expect(
        historySectionOf(DateTime(2026, 3, 4), now),
        HistorySection.last7Days,
      );
      expect(
        historySectionOf(DateTime(2026, 3, 3), now),
        HistorySection.last30Days,
      );
      expect(historySectionOf(DateTime(2025), now), HistorySection.earlier);
    });
  });

  testWidgets('search: trimmed, any case, title or source', (tester) async {
    await _pump(tester, _rows);
    expect(_titles(tester), hasLength(3));
    await tester.enterText(find.byType(EditableText), '  FRIE ');
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Frieren']);
    await tester.enterText(find.byType(EditableText), 'rawk');
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Berserk', 'Dungeon Meshi']);
  });

  testWidgets('status and source pills combine; counts follow; tap clears', (
    tester,
  ) async {
    // Wide: the lazy rail keeps every pill mounted.
    await _pump(tester, _rows, size: const Size(900, 900));
    await _tapPill(tester, 'Rawkuma 2');
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Berserk', 'Dungeon Meshi']);
    await _tapPill(tester, 'Finished 1');
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Dungeon Meshi']);
    expect(_pill('Rawkuma 1'), findsOneWidget);
    await _tapPill(tester, 'Finished 1');
    await _tapPill(tester, 'Rawkuma 2');
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(3));
  });

  testWidgets('one status only: no status pill', (tester) async {
    await _pump(tester, _rows.take(2).toList());
    expect(find.textContaining('In progress'), findsNothing);
    expect(_pill('Rawkuma 1'), findsOneWidget);
  });

  group('24 sources', () {
    final many = [
      for (var i = 0; i < 24; i++)
        // src0 twice: the most used.
        for (var n = 0; n < (i == 0 ? 2 : 1); n++)
          _row('T$i-$n', package: 'src${'$i'.padLeft(2, '0')}'),
    ];

    testWidgets('rail keeps five; the sheet finds the rest', (tester) async {
      await _pump(tester, many, size: const Size(900, 900));
      expect(find.byType(SearchPill), findsNWidgets(5));

      await tester.tap(find.text('All 24'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, ' SRC17');
      await tester.pumpAndSettle();
      expect(find.byType(FTile), findsOneWidget);
      await tester.tap(find.byType(FTile));
      await tester.pumpAndSettle();
      expect(_titles(tester), ['T17-0']);
      // The pick leads the rail.
      final first = tester.widget<SearchPill>(find.byType(SearchPill).first);
      expect((first.label, first.selected), ('src17', true));

      await tester.tap(find.text('All 24'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All extensions'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPill), findsNWidgets(5));
      expect(_titles(tester).length, greaterThan(1));
    });

    testWidgets('sheet fits over the keyboard, 320 wide / 2× text', (
      tester,
    ) async {
      await _pump(tester, many, textScale: 2, size: const Size(320, 700));
      await tester.tap(find.text('All 24'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getBottomLeft(find.byType(EditableText).last).dy,
        lessThan(400),
      );
    });
  });

  testWidgets('type tab filters here only: home keeps its rows', (
    tester,
  ) async {
    final c = await _pump(tester, _rows);
    await tester.tap(find.byIcon(FLucideIcons.clapperboard));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Frieren']);
    expect(c.read(historyPageProvider).latestBySeries, hasLength(3));
  });

  testWidgets('no match → clear filters brings everything back', (
    tester,
  ) async {
    await _pump(tester, _rows);
    await tester.enterText(find.byType(EditableText), 'zzz');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(3));
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      isEmpty,
    );
  });

  final swipeButton = find.descendant(
    of: find.byType(SwipeReveal),
    matching: find.byIcon(FLucideIcons.trash2),
  );

  testWidgets('swipe only uncovers the button, its tap removes; undo', (
    tester,
  ) async {
    final c = await _pump(tester, _rows);
    // full-width and fast: still nothing removed
    await tester.fling(find.text('Berserk'), const Offset(-380, 0), 3000);
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(3));
    expect(swipeButton.hitTestable(), findsOneWidget);

    await tester.tap(swipeButton);
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Frieren', 'Dungeon Meshi']);
    expect(swipeButton, findsNothing);
    c
        .read(historyPageProvider.notifier)
        .undoSeriesRemoval(historySeriesKey(_rows.first));
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(3));
    expect(swipeButton, findsNothing);
  });

  testWidgets('swipe: short springs back; one open; tap, swipe back close', (
    tester,
  ) async {
    await _pump(tester, _rows);
    Future<void> swipe(String title, double dx) async {
      await tester.timedDrag(
        find.text(title),
        Offset(dx, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
    }

    await swipe('Berserk', -50);
    expect(swipeButton, findsNothing);

    await swipe('Berserk', -200);
    expect(swipeButton, findsOneWidget);
    await swipe('Frieren', -200);
    expect(swipeButton, findsOneWidget);

    // the open row closes on tap, it doesn't resume
    await tester.tap(find.text('Frieren'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(swipeButton, findsNothing);
    expect(tester.takeException(), isNull);

    await swipe('Berserk', -200);
    await swipe('Berserk', 100);
    expect(swipeButton, findsNothing);
    expect(_titles(tester), hasLength(3));
  });

  testWidgets('scrolling closes the open row', (tester) async {
    await _pump(tester, [for (var i = 0; i < 40; i++) _row('T$i')]);
    await tester.fling(
      find.byType(HistoryRow).at(1),
      const Offset(-200, 0),
      900,
    );
    await tester.pumpAndSettle();
    expect(swipeButton, findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(swipeButton, findsNothing);
  });

  testWidgets('⋯ lists resume, detail, remove; its box is ≥ 44', (
    tester,
  ) async {
    await _pump(tester, _rows);
    final more = find.widgetWithIcon(FButton, FLucideIcons.ellipsisVertical);
    expect(tester.getSize(more.first).shortestSide, greaterThanOrEqualTo(44));
    await tester.tap(more.first);
    await tester.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Go to detail'), findsOneWidget);
    await tester.tap(find.text('Remove from history'));
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(2));
    await tester.pump(kHistoryUndoWindow);
  });

  testWidgets('switch to grid, remembered; filters and long-press menu work', (
    tester,
  ) async {
    await _pump(tester, _rows);
    await tester.tap(find.byIcon(FLucideIcons.layoutGrid));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryRow), findsNothing);
    expect(find.byType(HistoryGridTile), findsNWidgets(3));
    // Island: episode number only, spoken in full; no repeated words.
    expect(
      find.descendant(
        of: find.byType(HistoryGridTile),
        matching: find.text('1'),
      ),
      findsNWidgets(3),
    );
    expect(find.textContaining('read'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('50% read')), findsOneWidget);

    // Fresh page: opens as the grid.
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, _rows);
    expect(find.byType(HistoryGridTile), findsNWidgets(3));

    await tester.enterText(find.byType(EditableText), 'berserk');
    await tester.pumpAndSettle();
    expect(find.byType(HistoryGridTile), findsOneWidget);
    expect(find.byIcon(FLucideIcons.ellipsisVertical), findsNothing);
    await tester.longPress(find.byType(HistoryGridTile));
    await tester.pumpAndSettle();
    expect(find.text('Remove from history'), findsOneWidget);
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(FLucideIcons.list));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryRow), findsOneWidget);
  });

  testWidgets('grid: lazy at 500, no overflow at 320 wide / 2× text', (
    tester,
  ) async {
    MiruSettings.setSettingSync(SettingKey.historyLayout, 'grid');
    await _pump(
      tester,
      [for (var i = 0; i < 500; i++) _row('A long series title $i')],
      textScale: 2,
      size: const Size(320, 700),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(HistoryGridTile).evaluate().length, lessThan(30));
  });

  testWidgets('no history: no search or filters', (tester) async {
    await _pump(tester, const []);
    expect(find.text('No history yet'), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    expect(find.byIcon(FLucideIcons.layers), findsNothing);
  });

  testWidgets('title scrolls away, search and filters stay, title returns', (
    tester,
  ) async {
    await _pump(tester, [for (var i = 0; i < 40; i++) _row('T$i')]);
    final title = find.text('History').hitTestable();
    final field = find.byType(EditableText).hitTestable();
    expect(title, findsOneWidget);
    final top = tester.getTopLeft(field).dy;

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(tester.getTopLeft(field).dy, top - 56);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
  });

  testWidgets('500 series build lazily', (tester) async {
    await _pump(tester, [for (var i = 0; i < 500; i++) _row('T$i')]);
    expect(find.byType(HistoryRow).evaluate().length, lessThan(30));
  });

  testWidgets('320 wide at 2× text: no overflow', (tester) async {
    await _pump(
      tester,
      [_row('A very long title that keeps going and going'), ..._rows],
      textScale: 2,
      size: const Size(320, 700),
    );
    expect(tester.takeException(), isNull);
  });
}
