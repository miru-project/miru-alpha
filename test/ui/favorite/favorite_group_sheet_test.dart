// Favorite group sheet: drag reorder (live), drag-to-delete zone with
// deferred delete + undo, Edit × twin, auto-scroll while dragging.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_group_sheet.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class _Fake extends FavoritePageNotifier {
  _Fake(this._initial);
  final FavoritePageState _initial;
  final dbDeletes = <String>[];

  @override
  FavoritePageState build() => _initial;

  @override
  Future<void> refreshFavoritesAndGroup() async {}

  @override
  Future<bool> deleteFavoriteGroup(FavoriteGroup favoriateGroup) async {
    dbDeletes.add(favoriateGroup.name);
    return true;
  }
}

/// [_Fake] whose DB write is stubbed: the real create logic runs.
class _CreatingFake extends _Fake {
  _CreatingFake(super.initial);
  final dbCreates = <String>[];

  @override
  Future<FavoriteGroup> persistNewGroup(String name) async {
    dbCreates.add(name);
    return _g(name);
  }
}

FavoriteGroup _g(String name) =>
    FavoriteGroup(name: name, date: DateTime(2026));

Future<(ProviderContainer, _Fake)> _pump(
  WidgetTester tester,
  List<String> names, {
  List<String> selected = const [],
  bool creating = false,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final groups = [for (final n in names) _g(n)];
  late _Fake fake;
  final container = ProviderContainer(
    overrides: [
      favoritePageProvider.overrideWith(() {
        return fake = (creating ? _CreatingFake.new : _Fake.new)(
          FavoritePageState(
            favorites: const [],
            favoriteGroups: groups,
            filteredFavorites: const [],
            selectedFavoriteGroups: [
              for (final g in groups)
                if (selected.contains(g.name)) g,
            ],
          ),
        );
      }),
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
            body: Align(
              alignment: Alignment.bottomCenter,
              child: FavoriteGroupSheet(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  container.read(favoritePageProvider);
  return (container, fake);
}

List<String> _names(ProviderContainer c) => [
  for (final g in c.read(favoritePageProvider).favoriteGroups) g.name,
];

/// Long-press [name]'s chip, then glide (small steps) to [to].
Future<TestGesture> _pickUp(WidgetTester tester, String name) async {
  final gesture = await tester.startGesture(tester.getCenter(find.text(name)));
  await tester.pump(const Duration(milliseconds: 600));
  return gesture;
}

Future<void> _glide(TestGesture g, WidgetTester tester, Offset to) async {
  for (var i = 0; i < 12; i++) {
    await g.moveTo(to);
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUp(MiruSettings.seedDefaultsForTest);

  group('orderFavoriteGroups', () {
    test('known keys sorted, unknown (new) ones lead', () {
      final out = orderFavoriteGroups(
        [_g('A'), _g('New'), _g('B'), _g('C')],
        const ['c', 'a', 'b'],
      );
      expect([for (final g in out) g.name], ['New', 'C', 'A', 'B']);
    });
    test('no saved order → unchanged', () {
      final groups = [_g('B'), _g('A')];
      expect(orderFavoriteGroups(groups, const []), groups);
    });
  });

  testWidgets('tap toggles; no reflow (same chip width both states)', (
    tester,
  ) async {
    final (c, _) = await _pump(tester, ['Alpha', 'Beta']);
    final before = tester.getSize(find.text('Alpha'));
    final chipBefore = tester.getRect(find.text('Beta'));
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    expect(
      c.read(favoritePageProvider).selectedFavoriteGroups.single.name,
      'Alpha',
    );
    expect(tester.getSize(find.text('Alpha')), before);
    expect(tester.getRect(find.text('Beta')), chipBefore);
  });

  testWidgets('drag: zone appears, chips reorder live, release persists', (
    tester,
  ) async {
    final (c, _) = await _pump(tester, ['Alpha', 'Beta', 'Gamma']);
    expect(find.text('favorite.drop_to_delete'), findsNothing);

    final g = await _pickUp(tester, 'Alpha');
    await _glide(
      g,
      tester,
      tester.getCenter(find.text('Gamma')) + const Offset(30, 0),
    );
    // Drag mode: zone shown; Alpha's placeholder now sits after Gamma.
    expect(find.text('favorite.drop_to_delete'), findsOneWidget);
    await tester.pumpAndSettle();
    final xs = {
      for (final n in ['Beta', 'Gamma'])
        n: tester.getCenter(find.text(n).first).dx,
    };
    expect(xs['Beta']! < xs['Gamma']!, isTrue);

    await g.up();
    await tester.pumpAndSettle();
    expect(find.text('favorite.drop_to_delete'), findsNothing);
    expect(_names(c), ['Beta', 'Gamma', 'Alpha']);
    expect(MiruSettings.getFavoriteGroupOrder(), ['beta', 'gamma', 'alpha']);
  });

  testWidgets('drop on the zone → hidden now, DB delete after the window', (
    tester,
  ) async {
    final (c, fake) = await _pump(
      tester,
      ['Alpha', 'Beta'],
      selected: ['Alpha'],
    );
    final g = await _pickUp(tester, 'Alpha');
    await _glide(g, tester, const Offset(200, 10)); // pass the sheet top
    final zone = tester.getCenter(find.text('favorite.drop_to_delete'));
    await _glide(g, tester, zone);
    expect(find.text('favorite.release_to_delete'), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle();

    expect(_names(c), ['Beta']);
    expect(c.read(favoritePageProvider).selectedFavoriteGroups, isEmpty);
    expect(fake.dbDeletes, isEmpty); // still undoable
    await tester.pump(kFavoriteGroupUndoWindow);
    expect(fake.dbDeletes, ['Alpha']);
  });

  testWidgets('undo restores the group in place and re-selects it', (
    tester,
  ) async {
    final (c, fake) = await _pump(
      tester,
      ['Alpha', 'Beta', 'Gamma'],
      selected: ['Beta'],
    );
    final n = c.read(favoritePageProvider.notifier);
    n.deleteGroupDeferred(c.read(favoritePageProvider).favoriteGroups[1]);
    expect(_names(c), ['Alpha', 'Gamma']);
    n.undoGroupDelete('Beta');
    expect(_names(c), ['Alpha', 'Beta', 'Gamma']);
    expect(
      c.read(favoritePageProvider).selectedFavoriteGroups.single.name,
      'Beta',
    );
    await tester.pump(kFavoriteGroupUndoWindow * 2);
    expect(fake.dbDeletes, isEmpty);
  });

  testWidgets('Edit shows × (tap twin); × deletes', (tester) async {
    final (c, _) = await _pump(tester, ['Alpha', 'Beta']);
    expect(find.byIcon(FLucideIcons.x), findsNothing);
    final chip = find.widgetWithText(FButton, 'Alpha');
    final height = tester.getSize(chip).height;
    await tester.tap(find.text('common.edit'));
    await tester.pumpAndSettle();
    expect(find.byIcon(FLucideIcons.x), findsNWidgets(2));
    // × fits the stock chip height: Edit doesn't reflow the rows.
    expect(tester.getSize(chip).height, height);
    await tester.tap(find.byIcon(FLucideIcons.x).first);
    await tester.pumpAndSettle();
    expect(_names(c), ['Beta']);
    await tester.pump(kFavoriteGroupUndoWindow);
  });

  testWidgets('dragging at the list edge auto-scrolls', (tester) async {
    await _pump(tester, [for (var i = 0; i < 40; i++) 'Group $i']);
    final scrollable = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.pixels, 0);
    final viewport = tester.getRect(find.byType(SingleChildScrollView));

    final g = await _pickUp(tester, 'Group 0');
    await _glide(g, tester, Offset(viewport.center.dx, viewport.bottom - 4));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(position.pixels, greaterThan(0));
    await g.up();
    await tester.pumpAndSettle();
  });

  testWidgets('same-row reorder is stable (no ping-pong) while held', (
    tester,
  ) async {
    final (c, _) = await _pump(tester, ['A', 'B', 'C']);
    // Short names share one row.
    expect(
      tester.getCenter(find.text('A')).dy,
      tester.getCenter(find.text('C')).dy,
    );
    final g = await _pickUp(tester, 'A');
    final target = tester.getRect(find.text('C')).centerRight;
    // Hold still over C's right half through the whole slide animation.
    for (var i = 0; i < 30; i++) {
      await g.moveTo(target + Offset(0, i.isEven ? 0.5 : -0.5));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(_names(c), ['B', 'C', 'A']);
  });

  testWidgets('empty space after the last chip snaps to the end', (
    tester,
  ) async {
    final (c, _) = await _pump(tester, ['A', 'B', 'C']);
    final g = await _pickUp(tester, 'A');
    final last = tester.getRect(find.text('C'));
    await _glide(g, tester, Offset(370, last.center.dy));
    await g.up();
    await tester.pumpAndSettle();
    expect(_names(c), ['B', 'C', 'A']);
  });

  testWidgets('dragged off the list → order springs back, nothing saved', (
    tester,
  ) async {
    final (c, _) = await _pump(tester, ['A', 'B', 'C']);
    final home = tester.getCenter(find.text('A'));
    final g = await _pickUp(tester, 'A');
    await _glide(g, tester, tester.getRect(find.text('C')).centerRight);
    await _glide(g, tester, const Offset(200, 100));
    await g.up();
    await tester.pumpAndSettle();
    expect(_names(c), ['A', 'B', 'C']);
    expect(MiruSettings.getFavoriteGroupOrder(), isEmpty);
    expect(tester.getCenter(find.text('A')), home);
  });

  testWidgets('a released chip slides from the finger into its gap', (
    tester,
  ) async {
    await _pump(tester, ['A', 'B', 'C']);
    final home = tester.getCenter(find.text('A'));
    final g = await _pickUp(tester, 'A');
    await g.moveBy(const Offset(14, 0));
    await tester.pumpAndSettle();
    await g.up();
    await tester.pump();
    await tester.pump();
    expect(tester.getCenter(find.text('A')).dx, greaterThan(home.dx));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('A')), home);
  });

  testWidgets('system back leaves Edit first; barrier tap still closes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favoritePageProvider.overrideWith(
            () => _Fake(
              FavoritePageState(
                favorites: const [],
                favoriteGroups: [_g('A')],
                filteredFavorites: const [],
                selectedFavoriteGroups: const [],
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: Scaffold(
              body: Builder(
                builder: (context) => GestureDetector(
                  onTap: () => showFavoriteGroupSheet(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> openInEdit() async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('common.edit'));
      await tester.pumpAndSettle();
    }

    await openInEdit();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('common.edit'), findsOneWidget); // Edit off, sheet open
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FavoriteGroupSheet), findsNothing);

    await openInEdit();
    await tester.tapAt(const Offset(200, 200));
    await tester.pumpAndSettle();
    expect(find.byType(FavoriteGroupSheet), findsNothing);
  });

  testWidgets('6-dot knob: drags at once (no hold); a tap still toggles', (
    tester,
  ) async {
    final (c, _) = await _pump(tester, ['A', 'B', 'C']);
    final knobs = find.byIcon(FLucideIcons.gripVertical);
    expect(knobs, findsNWidgets(3));

    // Tap on the knob → selection, not a drag.
    await tester.tap(knobs.at(1));
    await tester.pumpAndSettle();
    expect(
      c.read(favoritePageProvider).selectedFavoriteGroups.single.name,
      'B',
    );

    // Press + move right away: drag mode with no long-press delay.
    final g = await tester.startGesture(tester.getCenter(knobs.first));
    await g.moveBy(const Offset(0, -20));
    await tester.pump();
    expect(find.text('favorite.drop_to_delete'), findsOneWidget);
    final target = tester.getRect(find.text('C')).centerRight;
    for (var i = 0; i < 20; i++) {
      await g.moveTo(target);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(_names(c), ['B', 'C', 'A']);
    expect(find.text('favorite.drop_to_delete'), findsNothing);
  });

  testWidgets('keyboard up: the add field stays above it (real showFSheet)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        favoritePageProvider.overrideWith(
          () => _Fake(
            FavoritePageState(
              favorites: const [],
              favoriteGroups: [for (var i = 0; i < 30; i++) _g('Group $i')],
              filteredFavorites: const [],
              selectedFavoriteGroups: const [],
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: GestureDetector(
                    onTap: () => showFavoriteGroupSheet(context),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    const keyboard = 300.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    await tester.pumpAndSettle();

    final field = tester.getRect(find.byType(FTextField));
    expect(field.bottom, lessThanOrEqualTo(900 - keyboard));
    // The feed keeps a visible strip above the sheet.
    final top = tester.getRect(find.text('favorite.select_groups')).top;
    expect(top, greaterThan(100));
  });

  group('createFavoriteGroup', () {
    testWidgets('blank / taken (case-insensitive) names never reach the DB', (
      tester,
    ) async {
      final (c, _) = await _pump(tester, ['Alpha']);
      final n = c.read(favoritePageProvider.notifier);
      expect(await n.createFavoriteGroup('   '), FavoriteGroupCreate.empty);
      expect(
        await n.createFavoriteGroup(' alpha '),
        FavoriteGroupCreate.exists,
      );
      expect(_names(c), ['Alpha']);
    });

    testWidgets('re-adding a name in its undo window flushes that delete', (
      tester,
    ) async {
      final (c, fake) = await _pump(tester, ['Alpha', 'Beta'], creating: true);
      final n = c.read(favoritePageProvider.notifier);
      n.deleteGroupDeferred(c.read(favoritePageProvider).favoriteGroups.first);
      expect(await n.createFavoriteGroup('Alpha'), FavoriteGroupCreate.created);
      // Old row deleted first, then the new one written; no late timer.
      expect(fake.dbDeletes, ['Alpha']);
      expect((fake as _CreatingFake).dbCreates, ['Alpha']);
      await tester.pump(kFavoriteGroupUndoWindow * 2);
      expect(fake.dbDeletes, ['Alpha']);
    });
  });

  testWidgets('Add persists through the provider and clears the field', (
    tester,
  ) async {
    final (c, fake) = await _pump(tester, ['Alpha'], creating: true);
    await tester.enterText(find.byType(EditableText), '  Beta ');
    await tester.pump();
    await tester.tap(find.text('common.add'));
    await tester.pumpAndSettle();
    expect((fake as _CreatingFake).dbCreates, ['Beta']);
    expect(_names(c), ['Beta', 'Alpha']);
    expect(find.text('Beta'), findsOneWidget); // chip shown
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      isEmpty,
    );
  });

  testWidgets('a taken name is flagged inline and Add is disabled', (
    tester,
  ) async {
    final (_, fake) = await _pump(tester, ['Alpha'], creating: true);
    expect(find.text('favorite.name_exists'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'ALPHA');
    await tester.pumpAndSettle();
    expect(find.text('favorite.name_exists'), findsOneWidget);
    await tester.tap(find.text('common.add'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect((fake as _CreatingFake).dbCreates, isEmpty);
  });
}
