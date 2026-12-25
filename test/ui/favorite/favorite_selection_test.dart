// Batch editing on mobile Favorites: select mode, tags, removal.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/favorite_selection_provider.dart';
import 'package:miru_alpha/ui/features/favorite/views/favorite_view.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_selection_bar.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tags_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

Favorite _fav(String t, [String type = 'manga']) =>
    Favorite(package: 'p', url: t, type: type, title: t, date: DateTime(2026));

final _a = _fav('Alpha');
final _b = _fav('Beta');
final _c = _fav('Gamma', 'bangumi');

FavoriteGroup _group(String name, List<Favorite> favorites) =>
    FavoriteGroup(name: name, date: DateTime(2026), favorites: favorites);

class _Fake extends FavoritePageNotifier {
  final written = <String, List<String>>{};
  final deleted = <String>[];
  final refuse = <String>{};

  @override
  FavoritePageState build() => FavoritePageState(
    favorites: [_a, _b, _c],
    filteredFavorites: [_a, _b, _c],
    favoriteGroups: [
      _group('Action', [_a, _b]),
      _group('Later', [_a]),
      _group('Empty', []),
    ],
    selectedFavoriteGroups: const [],
  );

  @override
  Future<void> persistGroupMembers(List<FavoriteGroup> groups) async {
    for (final g in groups) {
      written[g.name] = [for (final f in g.favorites) f.title];
    }
  }

  @override
  Future<void> persistFavoriteDelete(Favorite favorite) async {
    if (refuse.contains(favorite.title)) throw StateError('down');
    deleted.add(favorite.title);
  }

  @override
  Future<void> refreshFavoritesAndGroup() async {
    state = state.copyWith(
      favorites: [
        for (final f in state.favorites)
          if (!deleted.contains(f.title)) f,
      ],
    );
    setTypeFilter(state.selectedTypes.firstOrNull);
  }
}

Future<(ProviderContainer, _Fake)> _pump(
  WidgetTester tester, {
  double textScale = 1,
  double width = 400,
}) async {
  tester.view
    ..physicalSize = Size(width, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fake = _Fake();
  final c = ProviderContainer(
    overrides: [favoritePageProvider.overrideWith(() => fake)],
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
        // As in the shell: the bar under the page.
        home: Column(
          children: [
            const Expanded(child: FavoriteView()),
            Consumer(
              builder: (context, ref, _) =>
                  ref.watch(favoriteSelectionProvider) == null
                  ? const SizedBox()
                  : const FavoriteSelectionBar(),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (c, fake);
}

Set<String>? _ticked(ProviderContainer c) =>
    c.read(favoriteSelectionProvider)?.map((f) => f.title).toSet();

Finder _button(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(FButton));

void main() {
  setUp(() async {
    MiruSettings.seedDefaultsForTest();
    await I18nStatic.warmUp();
  });

  test('tags: most titles first, then by name', () {
    final tags = [
      _group('b', [_a]),
      _group('empty', []),
      _group('a', [_a]),
      _group('z', [_a, _b]),
    ]..sort(compareFavoriteTagsBySize);
    expect([for (final t in tags) t.name], ['z', 'a', 'b', 'empty']);
  });

  testWidgets('tile menu: Tags shows the current ones; Select ticks it', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    // The cover fallback repeats the title; the tile's own is last.
    await tester.longPress(find.text('Alpha').last);
    await tester.pumpAndSettle();
    expect(find.text('Action · Later'), findsOneWidget);
    await tester.tap(find.text('Select').last);
    await tester.pumpAndSettle();
    expect(_ticked(c), {'Alpha'});
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Remove 1'), findsOneWidget);
  });

  testWidgets('rail button starts empty; taps toggle; Done and back leave', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    final select = find.text('Select');
    await tester.tap(select);
    await tester.pumpAndSettle();
    expect(_ticked(c), isEmpty);
    // nothing ticked: nothing to act on
    for (final label in ['Tags', 'Remove']) {
      final action = find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<FTappable>(),
      );
      expect(tester.widget<FTappable>(action.first).onPress, isNull);
      expect(tester.getSize(action.first).height, greaterThanOrEqualTo(44));
    }

    await tester.tap(find.text('Alpha').last);
    await tester.tap(find.text('Beta').last);
    await tester.pumpAndSettle();
    expect(_ticked(c), {'Alpha', 'Beta'});
    await tester.tap(find.text('Alpha').last);
    await tester.pumpAndSettle();
    expect(_ticked(c), {'Beta'});

    // swipe is off in this mode
    await tester.fling(find.text('Beta').last, const Offset(-150, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.byIcon(FLucideIcons.heartMinus), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_ticked(c), isNull);
    expect(find.byType(FavoriteView), findsOneWidget);

    await tester.tap(select);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(_ticked(c), isNull);
  });

  testWidgets('select all takes the filtered titles; hidden ticks are told', (
    tester,
  ) async {
    final (c, fake) = await _pump(tester);
    c.read(favoriteSelectionProvider.notifier).start(_c);
    fake.setTypeFilter(ExtensionType.manga);
    await tester.pumpAndSettle();
    expect(find.text('1 selected but hidden by filters'), findsOneWidget);
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(_ticked(c), {'Alpha', 'Beta', 'Gamma'});
    await tester.tap(find.text('Deselect all'));
    await tester.pumpAndSettle();
    expect(_ticked(c), {'Gamma'});
  });

  testWidgets('batch tags: a mixed tag is untouched unless tapped', (
    tester,
  ) async {
    final (c, fake) = await _pump(tester);
    c.read(favoriteSelectionProvider.notifier)
      ..start(_a)
      ..toggle(_b);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    expect(find.text('Tags for 2 titles'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget); // Later
    expect(tester.widget<FButton>(_button('Save')).onPress, isNull);

    Finder row(String t) => find.descendant(
      of: find.byType(FavoriteTagsSheet),
      matching: find.text(t),
    );
    // some → all → none → some: back where it was, nothing to save
    for (var i = 0; i < 3; i++) {
      await tester.tap(row('Later'));
      await tester.pumpAndSettle();
    }
    expect(tester.widget<FButton>(_button('Save')).onPress, isNull);

    await tester.tap(row('Action')); // all → none
    await tester.tap(row('Empty')); // none → all
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(fake.written, {
      'Action': <String>[],
      'Empty': ['Alpha', 'Beta'],
    });
    expect(_ticked(c), isNull);
  });

  testWidgets('remove asks once; a refused title stays ticked', (tester) async {
    final (c, fake) = await _pump(tester);
    c.read(favoriteSelectionProvider.notifier)
      ..start(_a)
      ..toggle(_b);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove 2'));
    await tester.pumpAndSettle();
    expect(find.text('Remove 2 favorites?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(fake.deleted, isEmpty);
    expect(_ticked(c), {'Alpha', 'Beta'});

    fake.refuse.add('Beta');
    await tester.tap(find.text('Remove 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove 2').last);
    await tester.pumpAndSettle();
    expect(fake.deleted, ['Alpha']);
    expect(_ticked(c), {'Beta'});

    fake.refuse.clear();
    await tester.tap(find.text('Remove 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove 1').last);
    await tester.pumpAndSettle();
    expect(fake.deleted, ['Alpha', 'Beta']);
    expect(_ticked(c), isNull);
  });

  testWidgets('scrolled away title bar: selecting pins the count', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Alpha').last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Select titles').hitTestable(), findsOneWidget);
  });

  testWidgets('320 wide at 2× text: no overflow', (tester) async {
    final (c, _) = await _pump(tester, textScale: 2, width: 320);
    expect(tester.takeException(), isNull, reason: 'before selecting');
    c.read(favoriteSelectionProvider.notifier).start(_a);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
