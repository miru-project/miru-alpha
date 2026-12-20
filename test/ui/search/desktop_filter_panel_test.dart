import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_search_overlay.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

ExtensionFilter _select(Map<String, String> o, {String def = ''}) =>
    ExtensionFilter()
      ..select = (SelectFilter()
        ..title = 'Status'
        ..default_2 = def
        ..options.addAll({
          for (final e in o.entries) e.key: (FilterOption()..label = e.value),
        }));

ExtensionFilter _multi(Map<String, String> o, {int min = 0, int max = 8}) =>
    ExtensionFilter()
      ..multiSelect = (MultiSelectFilter()
        ..title = 'Genre'
        ..min = min
        ..max = max
        ..options.addAll({
          for (final e in o.entries) e.key: (FilterOption()..label = e.value),
        }));

ExtensionFilter _range() => ExtensionFilter()
  ..range = (RangeFilter()
    ..title = 'Year'
    ..min = 1990
    ..max = 2025
    ..defaultMin = 2000
    ..defaultMax = 2025);

ExtensionFilter _text() => ExtensionFilter()
  ..text = (TextFilter()
    ..title = 'Uploader'
    ..hint = 'e.g. subsplease');

class _Fake extends SearchPageSingleProvider {
  _Fake(this.filters, [this.selected = const {}]);
  final Map<String, ExtensionFilter> filters;
  final Map<String, List<String>> selected;

  @override
  SingleSearchPageState build() => SingleSearchPageState(
    filter: filters,
    filterOrder: filters.keys.toList(),
    selected: selected,
  );
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Map<String, ExtensionFilter> filters, [
  Map<String, List<String>> selected = const {},
]) async {
  final container = ProviderContainer(
    overrides: [
      searchPageSingleProviderProvider.overrideWith(
        () => _Fake(filters, selected),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: FTheme(
        data: ThemeUtils.resolveDarkTheme('zinc', 'none').desktop,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 728, child: DesktopFilterPanel()),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return container;
}

List<String> _sel(ProviderContainer c, String key) =>
    c.read(searchPageSingleProviderProvider).selected[key] ?? const [];

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
  });

  testWidgets('no filters shows the empty message', (tester) async {
    await _pump(tester, const {});
    expect(find.text('extension.no_filter'.i18n), findsOneWidget);
  });

  testWidgets('short multi-select: toggle buttons, count badge, sorted', (
    tester,
  ) async {
    final c = await _pump(tester, {
      'genre': _multi({'z': 'Zombie', 'a': 'Action', 'd': 'Drama'}),
    });
    expect(find.byWidgetPredicate((w) => w is FMultiSelect), findsNothing);
    // Options sort by label (proto map order is unstable).
    final xs = [
      for (final l in ['Action', 'Drama', 'Zombie'])
        tester.getTopLeft(find.text(l)).dx,
    ];
    expect(xs, orderedEquals([...xs]..sort()));

    await tester.tap(find.text('Drama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Action'));
    await tester.pumpAndSettle();
    expect(_sel(c, 'genre'), ['d', 'a']);
    // Count badge beside the title; state also shown by a check icon.
    expect(find.text('2'), findsOneWidget);
    expect(find.byIcon(FLucideIcons.check), findsNWidgets(2));

    await tester.tap(find.text('Drama'));
    await tester.pumpAndSettle();
    expect(_sel(c, 'genre'), ['a']);
  });

  testWidgets('multi-select at its cap disables the remaining options', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      {
        'genre': _multi({'a': 'Action', 'b': 'Comedy', 'c': 'Drama'}, max: 2),
      },
      {
        'genre': ['a', 'b'],
      },
    );
    expect(
      find.text('search.filter_max'.i18n.replaceAll('{max}', '2')),
      findsOneWidget,
    );
    await tester.tap(find.text('Drama'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_sel(c, 'genre'), ['a', 'b']);
    // A selected one still comes off.
    await tester.tap(find.text('Action'));
    await tester.pumpAndSettle();
    expect(_sel(c, 'genre'), ['b']);
  });

  testWidgets('optional single select: re-tap clears; required one stays', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      {
        'opt': _select({'a': 'Airing', 'f': 'Finished'}),
        'req': _select({'x': 'Newest', 'y': 'Oldest'}, def: 'x'),
      },
      {
        'opt': ['a'],
        'req': ['x'],
      },
    );
    await tester.tap(find.text('Airing'));
    await tester.pumpAndSettle();
    expect(_sel(c, 'opt'), isEmpty);

    await tester.tap(find.text('Newest'));
    await tester.pumpAndSettle();
    expect(_sel(c, 'req'), ['x']);
    await tester.tap(find.text('Oldest'));
    await tester.pumpAndSettle();
    expect(_sel(c, 'req'), ['y']);
  });

  testWidgets('long option lists become searchable forui selects', (
    tester,
  ) async {
    final many = {
      for (var i = 0; i <= kFilterChipLimit; i++) 'k$i': 'Option $i',
    };
    await _pump(tester, {'genre': _multi(many), 'studio': _select(many)});
    expect(find.byWidgetPredicate((w) => w is FMultiSelect), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is FSelect), findsOneWidget);
    expect(find.text('Option 3'), findsNothing);
  });

  testWidgets('duplicate option labels open without crashing', (tester) async {
    final dup = {for (var i = 0; i <= kFilterChipLimit; i++) 'k$i': 'Same'};
    await _pump(tester, {'genre': _multi(dup)});
    await tester.tap(find.byWidgetPredicate((w) => w is FMultiSelect));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Same'), findsWidgets);
  });

  testWidgets('per-row reset appears off-default and restores it', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      {
        'status': _select({'a': 'Airing', 'f': 'Finished'}, def: 'a'),
      },
      {
        'status': ['a'],
      },
    );
    final reset = find.bySemanticsLabel('search.filter_reset_row'.i18n);
    expect(reset, findsNothing);
    final before = tester.getTopLeft(find.text('Finished'));

    await tester.tap(find.text('Finished'));
    await tester.pumpAndSettle();
    expect(reset, findsOneWidget);
    // Reserved slot: the control did not move (U-35).
    expect(tester.getTopLeft(find.text('Finished')), before);

    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(_sel(c, 'status'), ['a']);
    expect(reset, findsNothing);
  });

  testWidgets('range shows its pair; text stages on every keystroke', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      {'year': _range(), 'up': _text()},
      {
        'year': ['2005', '2018'],
      },
    );
    expect(find.text('2005 – 2018'), findsOneWidget);
    expect(find.byType(FSlider), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'subs');
    await tester.pumpAndSettle();
    // No Enter needed: Apply sees what is typed.
    expect(_sel(c, 'up'), ['subs']);
  });

  group('pendingFilterKeys', () {
    final filters = {
      'status': _select({'a': 'Airing', 'f': 'Finished'}, def: 'a'),
      'genre': _multi({'x': 'X', 'y': 'Y'}),
    };

    test('before any apply, compares with the defaults', () {
      final state = SingleSearchPageState(
        filter: filters,
        filterOrder: filters.keys.toList(),
        selected: {
          'status': ['a'],
          'genre': ['x'],
        },
      );
      expect(pendingFilterKeys(state), ['genre']);
    });

    test('after an apply, compares with the applied selection', () {
      final applied = proto.FilterSelection()
        ..selections['status'] = (proto.FilterSelectionValue()..values.add('f'))
        ..selections['genre'] = (proto.FilterSelectionValue()
          ..values.addAll(['y', 'x']));
      final state = SingleSearchPageState(
        filter: filters,
        filterOrder: filters.keys.toList(),
        selected: {
          'status': ['a'],
          'genre': ['x', 'y'],
        },
        appliedFilter: applied,
      );
      // Order-insensitive for option sets.
      expect(pendingFilterKeys(state), ['status']);
    });
  });

  test('discardStagedFilters restores the draft to where staging began', () {
    final container = ProviderContainer(
      overrides: [
        searchPageSingleProviderProvider.overrideWith(
          () => _Fake(
            {
              'status': _select({'a': 'Airing', 'f': 'Finished'}, def: 'a'),
            },
            {
              'status': ['a'],
            },
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(searchPageSingleProviderProvider, (_, _) {});
    addTearDown(sub.close);
    final n = container.read(searchPageSingleProviderProvider.notifier);

    n.beginFilterStaging();
    n.setFilterValue('status', ['f']);
    expect(
      container.read(searchPageSingleProviderProvider).selected['status'],
      ['f'],
    );
    n.discardStagedFilters();
    expect(n.isStagingFilters, isFalse);
    expect(
      container.read(searchPageSingleProviderProvider).selected['status'],
      ['a'],
    );
    // Idempotent once staging is over.
    n.discardStagedFilters();
    expect(
      container.read(searchPageSingleProviderProvider).selected['status'],
      ['a'],
    );
  });
}
