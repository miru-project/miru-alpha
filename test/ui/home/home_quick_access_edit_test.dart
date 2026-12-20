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

  testWidgets('drag a tile onto another slot → they swap', (tester) async {
    final container = await _pump(tester);
    await _drag(tester, find.text(_downloads), find.text(_trackers));
    expect(container.read(homeShortcutsProvider), [
      HomeShortcut.recentSource,
      HomeShortcut.trackers,
      HomeShortcut.downloads,
    ]);
    // The long-press drag entered edit mode.
    expect(find.text('common.done'), findsOneWidget);
  });

  testWidgets('drag a tray chip onto a slot → allocated there', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    await _drag(tester, find.text(_history), find.text(_downloads));
    expect(container.read(homeShortcutsProvider), [
      HomeShortcut.recentSource,
      HomeShortcut.history,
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
