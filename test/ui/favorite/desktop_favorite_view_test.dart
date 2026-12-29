// Desktop favorites: sort order, per-title tag membership, tolerant filter.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/features/main_page.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_search_bar.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_view.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

Favorite _f(String title, {int day = 1, String pkg = 'p'}) => Favorite(
  package: pkg,
  url: '/$title',
  type: 'manga',
  title: title,
  date: DateTime(2026, 1, day),
);

FavoriteGroup _g(String name, [List<Favorite> favorites = const []]) =>
    FavoriteGroup(name: name, date: DateTime(2026), favorites: favorites);

class _Fake extends FavoritePageNotifier {
  _Fake(this._initial);
  final FavoritePageState _initial;
  final written = <List<String>>[];

  @override
  FavoritePageState build() => _initial;

  @override
  Future<void> refreshFavoritesAndGroup() async {}

  @override
  Future<void> persistGroupMembers(List<FavoriteGroup> groups) async {
    written.add([for (final g in groups) g.name]);
  }
}

(ProviderContainer, _Fake) _container(FavoritePageState initial) {
  late _Fake fake;
  final c = ProviderContainer(
    overrides: [favoritePageProvider.overrideWith(() => fake = _Fake(initial))],
  );
  addTearDown(c.dispose);
  final sub = c.listen(favoritePageProvider, (_, _) {});
  addTearDown(sub.close);
  return (c, fake);
}

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
  });

  group('sortFavorites', () {
    final items = [
      _f('beta', day: 2),
      _f('Alpha', day: 3),
      _f('gamma', day: 1),
    ];
    List<String> titles(FavoriteSort s) => [
      for (final f in sortFavorites(items, s)) f.title,
    ];

    test('recent first, oldest first, title case-insensitive', () {
      expect(titles(FavoriteSort.recent), ['Alpha', 'beta', 'gamma']);
      expect(titles(FavoriteSort.oldest), ['gamma', 'beta', 'Alpha']);
      expect(titles(FavoriteSort.title), ['Alpha', 'beta', 'gamma']);
    });

    test('input untouched', () {
      sortFavorites(items, FavoriteSort.title);
      expect(items.first.title, 'beta');
    });
  });

  group('setFavoriteGroups', () {
    test('adds and removes; writes only the groups that change', () async {
      final a = _f('A');
      final (c, fake) = _container(
        FavoritePageState(
          favorites: [a],
          filteredFavorites: [a],
          favoriteGroups: [
            _g('keep', [a]),
            _g('drop', [a]),
            _g('add'),
            _g('idle'),
          ],
          selectedFavoriteGroups: const [],
        ),
      );
      final n = c.read(favoritePageProvider.notifier);

      await n.setFavoriteGroups(a, {'keep', 'ADD '});

      expect(fake.written, [
        ['drop', 'add'],
      ]);
      final byName = {
        for (final g in c.read(favoritePageProvider).favoriteGroups)
          g.name: g.favorites.map((f) => f.title).toList(),
      };
      expect(byName, {
        'keep': ['A'],
        'drop': <String>[],
        'add': ['A'],
        'idle': <String>[],
      });
    });

    test('no change, no write', () async {
      final a = _f('A');
      final (c, fake) = _container(
        FavoritePageState(
          favorites: [a],
          filteredFavorites: [a],
          favoriteGroups: [
            _g('keep', [a]),
          ],
          selectedFavoriteGroups: const [],
        ),
      );
      await c.read(favoritePageProvider.notifier).setFavoriteGroups(a, {
        'keep',
      });
      expect(fake.written, isEmpty);
    });

    test('a selected tag refilters with the new membership', () async {
      final a = _f('A');
      final b = _f('B');
      final tag = _g('tag', [a]);
      final (c, _) = _container(
        FavoritePageState(
          favorites: [a, b],
          filteredFavorites: [a],
          favoriteGroups: [tag],
          selectedFavoriteGroups: [tag],
        ),
      );
      await c.read(favoritePageProvider.notifier).setFavoriteGroups(b, {'tag'});
      expect([
        for (final f in c.read(favoritePageProvider).filteredFavorites) f.title,
      ], unorderedEquals(['A', 'B']));
    });
  });

  test('keyword filter trims and ignores case', () {
    final (c, _) = _container(
      FavoritePageState(
        favorites: [_f('Re:ZERO'), _f('Overgeared'), _f('Frieren')],
        filteredFavorites: const [],
        favoriteGroups: const [],
        selectedFavoriteGroups: const [],
      ),
    );
    c.read(favoritePageProvider.notifier).filterWithKeyword('  re ');
    expect(
      [for (final f in c.read(favoritePageProvider).filteredFavorites) f.title],
      ['Re:ZERO', 'Overgeared', 'Frieren'],
    );
    c.read(favoritePageProvider.notifier).filterWithKeyword('FRIE');
    expect(
      [for (final f in c.read(favoritePageProvider).filteredFavorites) f.title],
      ['Frieren'],
    );
  });

  group('tags dialog', () {
    Future<_Fake> open(WidgetTester tester, Favorite a) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late _Fake fake;
      final c = ProviderContainer(
        overrides: [
          favoritePageProvider.overrideWith(
            () => fake = _Fake(
              FavoritePageState(
                favorites: [a],
                filteredFavorites: [a],
                selectedFavoriteGroups: const [],
                favoriteGroups: [
                  _g('kept', [a]),
                  _g('other'),
                ],
              ),
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            home: FTheme(
              data: FThemeData(touch: false, colors: FColors.neutralDark),
              child: Scaffold(
                body: Builder(
                  builder: (ctx) => Center(
                    child: TextButton(
                      onPressed: () => showFavoriteTagsDialog(ctx, a),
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
      return fake;
    }

    bool checked(WidgetTester tester, String label) => tester
        .widget<FCheckbox>(
          find.ancestor(of: find.text(label), matching: find.byType(FCheckbox)),
        )
        .value;

    FButton save(WidgetTester tester) => tester.widget<FButton>(
      find.ancestor(
        of: find.text('common.save'.i18n),
        matching: find.byType(FButton),
      ),
    );

    testWidgets('ticks and unticks; Save only when changed; saves', (
      tester,
    ) async {
      final a = _f('A');
      final fake = await open(tester, a);
      expect(checked(tester, 'kept'), isTrue);
      expect(checked(tester, 'other'), isFalse);
      expect(save(tester).onPress, isNull);

      // Regression: a cascade on the conditional undid every tick.
      await tester.tap(find.text('other'));
      await tester.pumpAndSettle();
      expect(checked(tester, 'other'), isTrue);
      expect(save(tester).onPress, isNotNull);

      await tester.tap(find.text('kept'));
      await tester.pumpAndSettle();
      expect(checked(tester, 'kept'), isFalse);

      await tester.tap(find.text('common.save'.i18n));
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(fake.written, [
        ['kept', 'other'],
      ]);
      expect(find.byType(FCheckbox), findsNothing); // closed
    });

    testWidgets('back to the start disables Save again', (tester) async {
      await open(tester, _f('A'));
      await tester.tap(find.text('other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('other'));
      await tester.pumpAndSettle();
      expect(save(tester).onPress, isNull);
    });
  });

  testWidgets('a query cleared elsewhere empties the field', (tester) async {
    final (c, _) = _container(
      FavoritePageState(
        favorites: const [],
        filteredFavorites: const [],
        favoriteGroups: const [],
        selectedFavoriteGroups: const [],
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: FTheme(
            data: FThemeData(touch: false, colors: FColors.neutralLight),
            child: const Material(child: DesktopFavoriteSearchBar()),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'abc');
    await tester.pumpAndSettle();
    c.read(favoritePageProvider.notifier).filterWithKeyword('');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('abc'), findsNothing);
  });

  testWidgets('type follows the top bar; Clear filters resets it', (
    tester,
  ) async {
    MiruSettings.seedDefaultsForTest();
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final manga = _f('Berserk');
    final video = Favorite(
      package: 'p',
      url: '/v',
      type: 'bangumi',
      title: 'Frieren',
      date: DateTime(2026),
    );
    final (c, _) = _container(
      FavoritePageState(
        favorites: [manga, video],
        filteredFavorites: [video],
        // left from the phone layout: dropped, not hidden
        selectedTypes: const {ExtensionType.bangumi},
        favoriteGroups: const [],
        selectedFavoriteGroups: const [],
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: FTheme(
            data: FThemeData(touch: false, colors: FColors.neutralDark),
            child: FavoriteDesktopView(onOpen: (_, _) {}, onRemove: (_, _) {}),
          ),
        ),
      ),
    );
    List<String> shown() => [
      for (final t in tester.widgetList<FavoriteDesktopTile>(
        find.byType(FavoriteDesktopTile),
      ))
        t.favorite.title,
    ];
    await tester.pump(const Duration(milliseconds: 300));
    expect(shown(), unorderedEquals(['Berserk', 'Frieren']));

    c.read(homeDashboardProvider.notifier).setType(ExtensionType.manga);
    await tester.pump(const Duration(milliseconds: 300));
    expect(shown(), ['Berserk']);
    expect(find.text('1 of 2 titles'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.read(homeDashboardProvider).type, ExtensionType.all);
    expect(shown(), hasLength(2));
  });

  test('top-bar type switch: library pages only', () {
    for (final on in [
      '/',
      '/home',
      '/home?x=1',
      '/home/history',
      '/home/favorite?type=manga',
      '/home/download',
      '/home/download/queue?tab=attention',
      '/home/download/library/series?package=a',
    ]) {
      expect(headerShowsFormatPills(on), isTrue, reason: on);
    }
    for (final off in ['/search', '/extension', '/settings/general']) {
      expect(headerShowsFormatPills(off), isFalse, reason: off);
    }
  });
}
