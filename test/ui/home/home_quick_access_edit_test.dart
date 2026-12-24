// Home Quick Access: allocatable + draggable slots (edit mode), persisted.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_shortcuts_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_quick_access_grid.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class _FakeHistory extends HistoryPageNotifier {
  @override
  HistoryPageState build() =>
      HistoryPageState(history: const [], filteredHistory: const []);
}

class _FakeDownloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(
    DownloadState(history: const [], active: const [], page: 1, hasMore: false),
  );
}

class _FakeExtensions extends ExtensionPageNotifier {
  @override
  ExtensionPageModel build() => ExtensionPageModel(
    fetchedRepo: const [],
    extensionList: const [],
    installedPackages: const [],
    metaData: [_demoSource],
    sourceIndex: 0,
  );
}

final _demoSource = ExtensionMeta(
  name: 'Demo Source',
  version: '1.0.0',
  author: '',
  license: '',
  lang: 'en',
  packageName: 'demo.pkg',
  webSite: '',
  tags: const [],
  api: '1',
  type: ExtensionType.bangumi,
);

class _FakeAccount extends AnilistAccount {
  @override
  Future<AnilistUser?> build() async => null;
}

Future<ProviderContainer> _pump(WidgetTester tester) async {
  final container = ProviderContainer(
    overrides: [
      historyPageProvider.overrideWith(_FakeHistory.new),
      downloadProvider.overrideWith(_FakeDownloads.new),
      extensionPageProvider.overrideWith(_FakeExtensions.new),
      anilistAccountProvider.overrideWith(_FakeAccount.new),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: FTheme(
          data: FThemeData(touch: true, colors: FColors.neutralLight),
          child: const Scaffold(
            body: SingleChildScrollView(child: HomeQuickAccessGrid()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Long-press [from] past the drag delay, move onto [to], release.
Future<void> _drag(WidgetTester tester, Finder from, Finder to) async {
  final gesture = await tester.startGesture(tester.getCenter(from));
  await tester.pump(const Duration(milliseconds: 600));
  await gesture.moveTo(tester.getCenter(to));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

// i18n renders raw keys under test: tile labels are their keys.
const _recent = 'extension.name'; // no recent yet: Extensions fallback
const _downloads = 'download.name';
const _trackers = 'home.trackers';
const _history = 'common.history';

void main() {
  setUp(MiruSettings.seedDefaultsForTest);

  group('sanitizeHomeShortcuts', () {
    test('empty → default layout', () {
      expect(sanitizeHomeShortcuts(const []), kDefaultHomeShortcuts);
    });
    test('unknown (retired settings) + duplicate ids dropped', () {
      expect(sanitizeHomeShortcuts(const ['history', 'settings', 'history']), [
        HomeShortcut.history,
      ]);
      expect(sanitizeHomeShortcuts(const ['settings']), kDefaultHomeShortcuts);
    });
    test('pinned sources round-trip by id, capped at the max', () {
      const pinned = HomeShortcut.source('a.b');
      expect(HomeShortcut.fromId(pinned.id), pinned);
      expect(HomeShortcut.fromId('source:'), isNull);
      final many = [for (var i = 0; i < 12; i++) 'source:p$i'];
      expect(sanitizeHomeShortcuts(many), hasLength(kHomeShortcutMax));
    });
  });

  testWidgets('tray only appears in edit mode', (tester) async {
    await _pump(tester);
    expect(find.text('home.shortcuts_hint'), findsNothing);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    expect(find.text('home.shortcuts_hint'), findsOneWidget);
    await tester.tap(find.text('common.done'));
    await tester.pumpAndSettle();
    expect(find.text('home.shortcuts_hint'), findsNothing);
  });

  testWidgets('tap a slot, then a tray chip → allocated and persisted', (
    tester,
  ) async {
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();

    // Edit mode absorbs the tile's own hits; the slot's tap selects it.
    await tester.tap(find.text(_trackers), warnIfMissed: false); // slot 3
    await tester.pumpAndSettle();
    await tester.tap(find.text(_history)); // tray chip
    await tester.pumpAndSettle();

    expect(container.read(homeShortcutsProvider), [
      HomeShortcut.recentSource,
      HomeShortcut.downloads,
      HomeShortcut.history,
    ]);
    expect(MiruSettings.getHomeShortcuts(), [
      'recentSource',
      'downloads',
      'history',
    ]);
    // Trackers went back to the tray.
    expect(find.text(_trackers), findsOneWidget);
  });

  testWidgets('drag the last tile to the front → the rest shift along', (
    tester,
  ) async {
    final container = await _pump(tester);
    await _drag(tester, find.text(_trackers), find.text(_recent).first);
    expect(container.read(homeShortcutsProvider), [
      HomeShortcut.trackers,
      HomeShortcut.recentSource,
      HomeShortcut.downloads,
    ]);
    // The long-press drag entered edit mode.
    expect(find.text('common.done'), findsOneWidget);
  });

  testWidgets('the gap opens before release; off the grid it closes', (
    tester,
  ) async {
    final container = await _pump(tester);
    final first = tester.getTopLeft(find.text(_recent).first);
    final second = tester.getTopLeft(find.text(_downloads));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text(_trackers)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(tester.getCenter(find.text(_recent).first));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(_recent).first), second);
    expect(container.read(homeShortcutsProvider), kDefaultHomeShortcuts);

    await gesture.moveTo(const Offset(400, 590));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(_recent).first), first);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(container.read(homeShortcutsProvider), kDefaultHomeShortcuts);
  });

  testWidgets('dragging across rows keeps the grid packed', (tester) async {
    MiruSettings.setHomeShortcuts([
      'downloads',
      for (var i = 1; i < 5; i++) 'source:p$i',
      'trackers',
    ]);
    final container = await _pump(tester);
    List<String> ids() => [
      for (final s in container.read(homeShortcutsProvider)) s.id,
    ];
    await _drag(tester, find.text(_downloads), find.text('p4'));
    expect(ids(), [
      for (var i = 1; i < 5; i++) 'source:p$i',
      'downloads',
      'trackers',
    ]);
    await _drag(tester, find.text(_trackers), find.text('p1'));
    expect(ids(), [
      'trackers',
      for (var i = 1; i < 5; i++) 'source:p$i',
      'downloads',
    ]);
  });

  testWidgets('a released tile slides from the finger into its cell', (
    tester,
  ) async {
    await _pump(tester);
    final home = tester.getTopLeft(find.text(_downloads));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text(_downloads)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveBy(const Offset(30, 10));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pump();
    await tester.pump();
    expect(tester.getTopLeft(find.text(_downloads)).dx, greaterThan(home.dx));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(_downloads)), home);
  });

  testWidgets('system back leaves edit mode, then pops as usual', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(await navigator.maybePop(), isTrue); // handled: app stays
    await tester.pumpAndSettle();
    expect(find.text('common.edit'), findsOneWidget);
    expect(find.text('home.shortcuts_hint'), findsNothing);
    expect(await navigator.maybePop(), isFalse); // root: system exits
  });

  testWidgets('Edit ⇄ Done: both labels slide mid-way', (tester) async {
    await _pump(tester);
    final rest = tester.getTopLeft(find.text('common.edit')).dy;
    await tester.tap(find.text('common.edit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getTopLeft(find.text('common.edit')).dy, lessThan(rest));
    expect(tester.getTopLeft(find.text('common.done')).dy, greaterThan(rest));
    await tester.pumpAndSettle();
    expect(find.text('common.edit'), findsNothing);
    expect(tester.getTopLeft(find.text('common.done')).dy, rest);
  });

  testWidgets('full grid: a dropped chip replaces the tile under it', (
    tester,
  ) async {
    MiruSettings.setHomeShortcuts([
      'downloads',
      for (var i = 1; i < kHomeShortcutMax; i++) 'source:p$i',
    ]);
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    await _drag(tester, find.text(_history), find.text(_downloads));
    final slots = container.read(homeShortcutsProvider);
    expect(slots.first, HomeShortcut.history);
    expect(slots, hasLength(kHomeShortcutMax));
    expect(slots, isNot(contains(HomeShortcut.downloads)));
  });

  testWidgets('drag a tray chip onto a slot → inserted there', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    await _drag(tester, find.text(_history), find.text(_downloads));
    expect(container.read(homeShortcutsProvider), [
      HomeShortcut.recentSource,
      HomeShortcut.history,
      HomeShortcut.downloads,
      HomeShortcut.trackers,
    ]);
  });

  testWidgets('reset restores the default layout', (tester) async {
    final container = await _pump(tester);
    container
        .read(homeShortcutsProvider.notifier)
        .assign(0, HomeShortcut.history);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('common.reset'));
    await tester.pumpAndSettle();
    expect(container.read(homeShortcutsProvider), kDefaultHomeShortcuts);
  });

  testWidgets('+ tile, then source chips → pinned sources appended', (
    tester,
  ) async {
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('common.add')); // select +
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo Source')); // source chip
    await tester.pumpAndSettle();
    await tester.tap(find.text(_history)); // + stays selected → adds again
    await tester.pumpAndSettle();

    expect(container.read(homeShortcutsProvider), [
      ...kDefaultHomeShortcuts,
      const HomeShortcut.source('demo.pkg'),
      HomeShortcut.history,
    ]);
    expect(MiruSettings.getHomeShortcuts(), contains('source:demo.pkg'));
    // Placed: the chip left the tray, the tile shows the source.
    expect(find.text('Demo Source'), findsOneWidget);
  });

  testWidgets('drag a source chip onto + → appended', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    await _drag(tester, find.text('Demo Source'), find.text('common.add'));
    expect(
      container.read(homeShortcutsProvider).last,
      const HomeShortcut.source('demo.pkg'),
    );
  });

  testWidgets('× removes a tile; the last one has no ×', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    expect(find.byIcon(FLucideIcons.x), findsNWidgets(3));

    await tester.tap(find.byIcon(FLucideIcons.x).at(1));
    await tester.pumpAndSettle();
    expect(container.read(homeShortcutsProvider), [
      HomeShortcut.recentSource,
      HomeShortcut.trackers,
    ]);

    await tester.tap(find.byIcon(FLucideIcons.x).first);
    await tester.pumpAndSettle();
    expect(container.read(homeShortcutsProvider), [HomeShortcut.trackers]);
    expect(find.byIcon(FLucideIcons.x), findsNothing);
  });

  testWidgets('drag a tile onto the tray → removed', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    await _drag(tester, find.text(_downloads), find.text('home.shortcuts'));
    expect(container.read(homeShortcutsProvider), [
      HomeShortcut.recentSource,
      HomeShortcut.trackers,
    ]);
  });

  testWidgets('+ only shows in edit mode', (tester) async {
    await _pump(tester);
    expect(find.text('common.add'), findsNothing);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    expect(find.text('common.add'), findsOneWidget);
    await tester.tap(find.text('common.done'));
    await tester.pumpAndSettle();
    expect(find.text('common.add'), findsNothing);
  });

  testWidgets('no + once the grid is full', (tester) async {
    MiruSettings.setHomeShortcuts([
      for (var i = 0; i < kHomeShortcutMax; i++) 'source:p$i',
    ]);
    await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    expect(find.text('common.add'), findsNothing);
  });

  testWidgets('reorder slides the tile (FLIP) and settles in place', (
    tester,
  ) async {
    await _pump(tester);
    final before = tester.getTopLeft(find.text(_trackers));
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    await _drag(tester, find.text(_downloads), find.text(_trackers));
    // Settled: trackers now sits where downloads was.
    expect(tester.getTopLeft(find.text(_trackers)).dx, lessThan(before.dx));
  });
}
