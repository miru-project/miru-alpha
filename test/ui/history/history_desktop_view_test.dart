// Desktop History: rows / covers, filters, menus, remove + undo, extremes.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/history/views/history_desktop_view.dart';
import 'package:miru_alpha/ui/features/history/widget/desktop_history_row.dart';
import 'package:miru_alpha/ui/features/history/widget/desktop_history_tile.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

final _theme = ThemeUtils.resolveDarkTheme('neutral', 'none').desktop;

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
    themeText: 'dark',
    baseColor: 'neutral',
    primaryColor: 'none',
    themeData: _theme,
    themeMode: ThemeMode.dark,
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
  int daysAgo = 0,
  String episode = '1',
}) => History(
  package: package,
  url: '$title/ep',
  detailUrl: title,
  type: type,
  episodeGroupId: 0,
  episodeId: 0,
  title: title,
  episodeTitle: episode,
  progress: progress,
  totalProgress: 10,
  date: _now.subtract(Duration(days: daysAgo)),
);

final _rows = [
  _row('Berserk'),
  _row('Frieren', package: 'ani', type: 'bangumi', daysAgo: 1),
  _row('Dungeon Meshi', progress: 10, daysAgo: 400),
];

Future<ProviderContainer> _pump(
  WidgetTester tester,
  List<History> rows, {
  bool loading = false,
  double textScale = 1,
  Size size = const Size(1280, 1600),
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
          child: FTheme(data: _theme, child: child!),
        ),
        home: const HistoryDesktopView(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  return c;
}

List<String> _titles(WidgetTester tester) => [
  for (final r in tester.widgetList<DesktopHistoryRow>(
    find.byType(DesktopHistoryRow),
  ))
    r.item.title,
];

final _linux = TargetPlatformVariant.only(TargetPlatform.linux);

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  testWidgets('rows say how far, which source, when; dated sections', (
    tester,
  ) async {
    await _pump(tester, _rows);
    expect(_titles(tester), ['Berserk', 'Frieren', 'Dungeon Meshi']);
    expect(find.text('3 titles'), findsOneWidget);
    expect(find.text('50% read'), findsOneWidget);
    expect(find.text('Finished'), findsOneWidget);
    expect(find.text('AniGoGo'), findsOneWidget);
    for (final section in ['Today', 'Yesterday', 'Earlier']) {
      expect(find.textContaining(section), findsOneWidget);
    }
    // columns: every row's bar starts on one line; covers on the page edge
    final bars = find.byType(FDeterminateProgress);
    expect(tester.getTopLeft(bars.at(0)).dx, tester.getTopLeft(bars.at(1)).dx);
  }, variant: _linux);

  testWidgets('release names: cleaned, never the same line twice', (
    tester,
  ) async {
    const name =
        '[ToonsHub] Daemons of the Shadow Realm S01E17 1080p NF WEB-DL';
    await _pump(tester, [
      _row(name, type: 'bangumi', episode: 'Watch $name'),
      _row('[Doomdos] - Conan - 第1269话 - [1080p]', type: 'bangumi'),
    ]);
    expect(find.text('Daemons of the Shadow Realm S01E17'), findsOneWidget);
    expect(find.text('Ep 17'), findsOneWidget);
    expect(find.text('Conan - 第1269话'), findsOneWidget);
    expect(find.text('['), findsNothing);
  }, variant: _linux);

  testWidgets('search, status, clear; the count follows', (tester) async {
    await _pump(tester, _rows);
    await tester.enterText(find.byType(EditableText).first, ' FRIE ');
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Frieren']);
    expect(find.text('1 of 3 titles'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(3));
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .controller
          .text,
      isEmpty,
    );
    await tester.tap(find.text('Finished · 1'));
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Dungeon Meshi']);
  }, variant: _linux);

  testWidgets('source picked from the select; type from the top bar', (
    tester,
  ) async {
    final c = await _pump(tester, _rows);
    await tester.tap(find.byWidgetPredicate((w) => w is FSelect<String>));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(of: find.byType(FItem), matching: find.text('AniGoGo'))
          .first,
    );
    await tester.pumpAndSettle();
    expect(c.read(historyBrowseProvider).package, 'ani');
    expect(_titles(tester), ['Frieren']);

    // AniGoGo has no manga: the source gives way, not an empty page
    c.read(homeDashboardProvider.notifier).setType(ExtensionType.manga);
    await tester.pumpAndSettle();
    expect(_titles(tester), ['Berserk', 'Dungeon Meshi']);
    // here only: the home rails keep every row
    expect(c.read(historyPageProvider).latestBySeries, hasLength(3));
    expect(find.text('2 of 3 titles'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(c.read(homeDashboardProvider).type, ExtensionType.all);
    expect(_titles(tester), hasLength(3));
  }, variant: _linux);

  testWidgets('nothing matches: one way back', (tester) async {
    await _pump(tester, _rows);
    await tester.enterText(find.byType(EditableText).first, 'zzz');
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(DesktopLibraryEmpty),
        matching: find.text('Clear filters'),
      ),
    );
    await tester.pumpAndSettle();
    expect(_titles(tester), hasLength(3));
  }, variant: _linux);

  for (final grid in [false, true]) {
    testWidgets('${grid ? 'covers' : 'rows'}: ⋯ and right-click share a menu', (
      tester,
    ) async {
      MiruSettings.setSettingSync(
        SettingKey.historyLayout,
        grid ? 'grid' : 'list',
      );
      final c = await _pump(tester, _rows);
      final item = grid
          ? find.byType(DesktopHistoryTile)
          : find.byType(DesktopHistoryRow);
      expect(item, findsNWidgets(3));

      await tester.tap(item.first, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      expect(find.text('Go to detail'), findsOneWidget);
      expect(find.text('Go to source'), findsOneWidget);
      await tester.tapAt(const Offset(2, 1590));
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsNothing);

      if (grid) {
        // the button shows on hover
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(item.first));
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find
            .descendant(
              of: item.first,
              matching: find.byIcon(FLucideIcons.ellipsis),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from history'));
      await tester.pumpAndSettle();
      expect(item, findsNWidgets(2));
      c
          .read(historyPageProvider.notifier)
          .undoSeriesRemoval(historySeriesKey(_rows.first));
      await tester.pumpAndSettle();
      expect(item, findsNWidgets(3));
    }, variant: _linux);
  }

  testWidgets('layout switch is remembered', (tester) async {
    await _pump(tester, _rows);
    await tester.tap(find.byIcon(FLucideIcons.layoutGrid));
    await tester.pumpAndSettle();
    expect(find.byType(DesktopHistoryTile), findsNWidgets(3));
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, _rows);
    expect(find.byType(DesktopHistoryTile), findsNWidgets(3));
  }, variant: _linux);

  testWidgets('source gone: said on the row, only remove is offered', (
    tester,
  ) async {
    await _pump(tester, [_row('Lost', package: 'gone')]);
    expect(find.text('Source not installed'), findsOneWidget);
    await tester.tap(find.byType(DesktopHistoryRow), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    FItem item(String label) => tester.widget(
      find.ancestor(of: find.text(label), matching: find.byType(FItem)).first,
    );
    expect(item('Resume').enabled, isFalse);
    expect(item('Go to source').enabled, isFalse);
    expect(item('Remove from history').enabled, isNot(false));
  }, variant: _linux);

  testWidgets('empty and loading: no controls', (tester) async {
    await _pump(tester, const []);
    expect(find.text('No history yet'), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    expect(find.byType(FTabs), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, const [], loading: true);
    expect(find.text('No history yet'), findsNothing);
  }, variant: _linux);

  for (final layout in ['list', 'grid']) {
    testWidgets('$layout: 500 titles lazy; narrow + large text fit', (
      tester,
    ) async {
      MiruSettings.setSettingSync(SettingKey.historyLayout, layout);
      final many = [
        for (var i = 0; i < 500; i++)
          _row(
            'A long series title that keeps going $i',
            package: i.isEven ? 'raw' : 'ani',
            progress: i % 11,
          ),
      ];
      await _pump(tester, many, size: const Size(640, 800), textScale: 1.5);
      expect(tester.takeException(), isNull);
      expect(find.byType(FContextMenu).evaluate().length, lessThan(40));
    }, variant: _linux);
  }
}
