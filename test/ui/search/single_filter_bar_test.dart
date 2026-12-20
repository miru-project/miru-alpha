// Mobile /search/single filters (design D): strip + menu, against the real
// provider commit path (fake catalogue, no package -> no network).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/search/widget/search_forui.dart';
import 'package:miru_alpha/ui/features/search/widget/single_filter_bar.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class _FakeSingle extends SearchPageSingleProvider {
  _FakeSingle(this.filters, this.selected);

  final Map<String, ExtensionFilter> filters;
  final Map<String, List<String>> selected;

  @override
  SingleSearchPageState build() => SingleSearchPageState(
    filter: filters,
    filterOrder: filters.keys.toList(),
    selected: selected,
  );
}

ExtensionFilter _genre({int min = 0}) =>
    ExtensionFilter()
      ..multiSelect = (MultiSelectFilter()
        ..title = 'Genre'
        ..min = min
        ..max = 4
        ..options.addAll({
          'action': FilterOption()..label = 'Action',
          'comedy': FilterOption()..label = 'Comedy',
          'drama': FilterOption()..label = 'Drama',
          'fantasy': FilterOption()..label = 'Fantasy',
        }));

ExtensionFilter _year() => ExtensionFilter()
  ..range = (RangeFilter()
    ..title = 'Year'
    ..min = 1990
    ..max = 2025
    ..defaultMin = 2000
    ..defaultMax = 2025);

ExtensionFilter _status() => ExtensionFilter()
  ..select = (SelectFilter()
    ..title = 'Status'
    ..default_2 = 'all'
    ..options.addAll({
      'all': FilterOption()..label = 'All',
      'airing': FilterOption()..label = 'Airing',
    }));

Map<String, ExtensionFilter> _catalogue({int genreMin = 0}) => {
  'genre': _genre(min: genreMin),
  'status': _status(),
  'year': _year(),
};

Map<String, List<String>> _defaults(Map<String, ExtensionFilter> f) => {
  for (final e in f.entries) e.key: defaultFilterSelection(e.value),
};

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Map<String, ExtensionFilter> filters, [
  Map<String, List<String>> selected = const {},
]) async {
  tester.view.physicalSize = const Size(412 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      searchPageSingleProviderProvider.overrideWith(
        () => _FakeSingle(filters, {..._defaults(filters), ...selected}),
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
          child: const Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SearchHeader(
                  onBack: _noop,
                  title: Text('ExampleA'),
                  suffixes: [SingleFilterHeaderAction()],
                ),
                SingleFilterBar(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void _noop() {}

/// The top-right header action.
Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(FLucideIcons.slidersHorizontal));
  await tester.pumpAndSettle();
}

/// Selected state of the strip pill showing [label].
bool _pillSelected(WidgetTester tester, String label) =>
    tester.widget<SearchPill>(find.widgetWithText(SearchPill, label)).selected;

/// FMultiSelect.search returns forui's private subclass: match by kind.
final _multiSelectField = find.byWidgetPredicate((w) => w is FMultiSelect);

SingleSearchPageState _state(ProviderContainer c) =>
    c.read(searchPageSingleProviderProvider);

/// The menu's Apply button (its label changes with the count).
FButton _applyButton(WidgetTester tester) => tester
    .widgetList<FButton>(find.byType(FButton))
    .lastWhere((b) => b.variant != FButtonVariant.outline);

void main() {
  setUp(MiruSettings.seedDefaultsForTest);

  testWidgets('no filters: no strip, no header action', (tester) async {
    await _pump(tester, const {});
    expect(find.byType(SearchPill), findsNothing);
    expect(find.byIcon(FLucideIcons.slidersHorizontal), findsNothing);
  });

  testWidgets('defaults: every filter as an unselected pill', (tester) async {
    await _pump(tester, _catalogue());
    expect(find.byType(SearchPill), findsNWidgets(3));
    for (final title in ['Genre', 'Status', 'Year']) {
      expect(_pillSelected(tester, title), isFalse);
    }
  });

  testWidgets('set filters: primary pills with value labels', (tester) async {
    await _pump(tester, _catalogue(), {
      'genre': ['fantasy', 'drama'],
      'year': ['2005', '2010'],
    });
    expect(_pillSelected(tester, 'Drama +1'), isTrue);
    expect(_pillSelected(tester, 'Year: 2005–2010'), isTrue);
    // status at its default: title, not selected, still shown
    expect(_pillSelected(tester, 'Status'), isFalse);
  });

  testWidgets('a pill opens only that filter (not the whole menu)', (
    tester,
  ) async {
    final c = await _pump(tester, _catalogue(), {
      'genre': ['drama'],
    });
    await tester.tap(find.text('Drama'));
    await tester.pumpAndSettle();
    // sheet titled with the filter; other filters only in the strip
    expect(find.text('Genre'), findsOneWidget);
    expect(find.text('Year'), findsOneWidget);
    expect(find.text('search.reset_all'.i18n), findsNothing);
    expect(find.text('search.clear'.i18n), findsOneWidget);

    // single view = tile group rows, no pill wrap inside the sheet
    expect(find.byType(FSelectTileGroup<String>), findsOneWidget);
    expect(find.byType(SearchPill), findsNWidgets(3)); // strip only
    await tester.tap(find.text('Comedy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('search.apply'.i18n));
    await tester.pumpAndSettle();
    expect(_state(c).selected['genre'], ['drama', 'comedy']);
    // the other filters were not touched
    expect(_state(c).selected['year'], ['2000', '2025']);
  });

  testWidgets('menu: toggle + Apply commits the draft', (tester) async {
    final c = await _pump(tester, _catalogue());
    await _openMenu(tester);
    await tester.tap(find.text('Comedy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('search.apply_filters_one'.i18n));
    await tester.pumpAndSettle();
    expect(_state(c).selected['genre'], ['comedy']);
    expect(_state(c).appliedFilter!.selections['genre']!.values, ['comedy']);
    expect(find.text('Comedy'), findsOneWidget); // the new chip
  });

  testWidgets('menu: Cancel discards the draft', (tester) async {
    final c = await _pump(tester, _catalogue());
    await _openMenu(tester);
    await tester.tap(find.text('Comedy'));
    final semantics = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel('common.cancel'.i18n));
    semantics.dispose();
    await tester.pumpAndSettle();
    expect(_state(c).selected['genre'], isEmpty);
  });

  testWidgets('menu: section Clear resets only that filter', (tester) async {
    final c = await _pump(tester, _catalogue(), {
      'genre': ['drama'],
      'status': ['airing'],
    });
    await _openMenu(tester);
    // genre default is empty -> "Clear"; status default 'all' -> "Reset"
    await tester.tap(find.text('search.clear'.i18n));
    await tester.pumpAndSettle();
    expect(find.text('search.clear'.i18n), findsNothing);
    await tester.tap(find.text('search.apply_filters_one'.i18n));
    await tester.pumpAndSettle();
    expect(_state(c).selected['genre'], isEmpty);
    expect(_state(c).selected['status'], ['airing']);
  });

  testWidgets('menu: unmet minimum disables Apply', (tester) async {
    await _pump(tester, _catalogue(genreMin: 1));
    await _openMenu(tester);
    expect(
      find.text('search.pick_at_least'.i18n.fill({'count': '1'})),
      findsOneWidget,
    );
    expect(_applyButton(tester).onPress, isNull);
    await tester.tap(find.text('Action'));
    await tester.pumpAndSettle();
    expect(_applyButton(tester).onPress, isNotNull);
  });

  testWidgets('menu: inverted range blocks Apply; Reset recovers', (
    tester,
  ) async {
    final c = await _pump(tester, _catalogue(), {
      'year': ['2005', '2010'],
    });
    await _openMenu(tester);
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is EditableText && w.controller.text == '2005',
      ),
      '2020',
    );
    await tester.pumpAndSettle();
    expect(find.text('search.range_order'.i18n), findsOneWidget);
    expect(_applyButton(tester).onPress, isNull);

    await tester.tap(find.text('search.reset'.i18n));
    await tester.pumpAndSettle();
    expect(find.text('search.range_order'.i18n), findsNothing);
    expect(_applyButton(tester).onPress, isNotNull);
    await tester.tap(find.text('search.show_all_results'.i18n));
    await tester.pumpAndSettle();
    // back to the extension default, never an inverted pair
    expect(_state(c).selected['year'], ['2000', '2025']);
  });

  testWidgets('menu: pin moves a section to the front and is saved', (
    tester,
  ) async {
    await _pump(tester, _catalogue());
    final semantics = tester.ensureSemantics();
    await _openMenu(tester);
    // the strip shows the same titles: measure the menu's (built last)
    double y(String title) => tester.getTopLeft(find.text(title).last).dy;
    expect(y('Genre'), lessThan(y('Year')));

    // test labels are raw keys (no {name}): Year is the 3rd section
    await tester.tap(
      find
          .bySemanticsLabel('search.pin_filter'.i18n.fill({'name': 'Year'}))
          .at(2),
    );
    await tester.pumpAndSettle();
    expect(y('Year'), lessThan(y('Genre')));
    expect(MiruSettings.getPinnedFilters(''), ['year']);

    // unpin: back to the extension's own order
    await tester.tap(
      find.bySemanticsLabel('search.unpin_filter'.i18n.fill({'name': 'Year'})),
    );
    await tester.pumpAndSettle();
    expect(y('Genre'), lessThan(y('Year')));
    expect(MiruSettings.getPinnedFilters(''), isEmpty);
    semantics.dispose();
  });

  testWidgets('single-select: tile rows; > 30 options adds a search bar', (
    tester,
  ) async {
    final studio = ExtensionFilter()
      ..select = (SelectFilter()
        ..title = 'Studio'
        ..options.addAll({
          for (var i = 1; i <= 40; i++)
            's$i': FilterOption()
              ..label = 'Studio ${i.toString().padLeft(2, '0')}',
        }));
    final c = await _pump(tester, {'studio': studio, 'status': _status()});
    await _openMenu(tester);
    // small single (Status): rows, no search bar of its own
    expect(find.byType(FSelectTileGroup<String>), findsNWidgets(2));
    expect(find.text('search.search_options'.i18n), findsOneWidget);

    await tester.enterText(
      find
          .byWidgetPredicate(
            (w) => w is EditableText && w.controller.text.isEmpty,
          )
          .first,
      '07',
    );
    await tester.pumpAndSettle();
    expect(find.text('Studio 07'), findsOneWidget);
    expect(find.text('Studio 01'), findsNothing);
    await tester.tap(find.text('Studio 07'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('search.apply_filters_one'.i18n));
    await tester.pumpAndSettle();
    expect(_state(c).selected['studio'], ['s7']);

    await _openMenu(tester);
    await tester.enterText(
      find
          .byWidgetPredicate(
            (w) => w is EditableText && w.controller.text.isEmpty,
          )
          .first,
      'zzz',
    );
    await tester.pumpAndSettle();
    expect(find.text('search.no_option_match'.i18n), findsOneWidget);
  });

  testWidgets('menu footer: Reset all (lower left) resets the draft only', (
    tester,
  ) async {
    final c = await _pump(tester, _catalogue(), {
      'genre': ['drama'],
      'year': ['2005', '2010'],
    });
    await _openMenu(tester);
    await tester.tap(find.text('search.reset_all'.i18n));
    await tester.pumpAndSettle();
    // nothing committed yet; Reset all is now disabled (all at default)
    expect(_state(c).selected['genre'], ['drama']);
    final reset = tester.widget<FButton>(
      find.ancestor(
        of: find.text('search.reset_all'.i18n),
        matching: find.byType(FButton),
      ),
    );
    expect(reset.onPress, isNull);
    await tester.tap(find.text('search.show_all_results'.i18n));
    await tester.pumpAndSettle();
    expect(_state(c).selected['genre'], isEmpty);
    expect(_state(c).selected['year'], ['2000', '2025']);
  });

  testWidgets('one-filter sheet: upper-right pin reorders the strip', (
    tester,
  ) async {
    await _pump(tester, _catalogue());
    double x(String label) => tester.getTopLeft(find.text(label).first).dx;
    expect(x('Genre'), lessThan(x('Year')));
    final semantics = tester.ensureSemantics();
    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    // the sheet's only pin (no × in the one-filter sheet)
    expect(find.bySemanticsLabel('common.cancel'.i18n), findsNothing);
    await tester.tap(find.bySemanticsLabel('search.pin_filter'.i18n));
    await tester.pumpAndSettle();
    expect(MiruSettings.getPinnedFilters(''), ['year']);
    // close (scrim) and check the strip order
    await tester.tapAt(const Offset(200, 120));
    await tester.pumpAndSettle();
    expect(x('Year'), lessThan(x('Genre')));
    semantics.dispose();
  });

  testWidgets('menu keeps the pill wrap for multi-select', (tester) async {
    await _pump(tester, _catalogue());
    await _openMenu(tester);
    // strip pills (3) + Genre's 4 option pills in the menu
    expect(find.byType(SearchPill), findsNWidgets(7));
  });

  ExtensionFilter manyTags() =>
      ExtensionFilter()
        ..multiSelect = (MultiSelectFilter()
          ..title = 'Tags'
          ..min = 0
          ..max = 2
          ..options.addAll({
            for (var i = 1; i <= 240; i++)
              't$i': FilterOption()
                ..label = 'Tag ${i.toString().padLeft(3, '0')}',
          }));

  testWidgets('menu: many-option multi = forui search field (mockup D)', (
    tester,
  ) async {
    final c = await _pump(tester, {'tags': manyTags()});
    await _openMenu(tester);
    expect(_multiSelectField, findsOneWidget);

    // open the popover, search inside it
    await tester.tap(find.text('search.any'.i18n));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).last, '01');
    await tester.pumpAndSettle();
    expect(find.text('Tag 001'), findsOneWidget);
    expect(find.text('Tag 002'), findsNothing);
    await tester.tap(find.text('Tag 001'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tag 010'));
    await tester.pumpAndSettle();
    // cap 2: a third pick is ignored
    await tester.tap(find.text('Tag 011'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // close the popover with a tap inside the sheet (its title), then Apply
    await tester.tap(find.text('search.filters'.i18n));
    await tester.pumpAndSettle();
    await tester.tap(find.text('search.apply_filters_one'.i18n));
    await tester.pumpAndSettle();
    expect(_state(c).selected['tags'], ['t1', 't10']);
  });

  testWidgets('one-filter sheet: many-option multi stays tile rows', (
    tester,
  ) async {
    await _pump(tester, {'tags': manyTags()});
    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    expect(_multiSelectField, findsNothing);
    expect(find.byType(FSelectTileGroup<String>), findsOneWidget);
    expect(find.text('search.search_options'.i18n), findsOneWidget);
  });

  testWidgets('menu field: duplicate option labels do not crash (device)', (
    tester,
  ) async {
    // real sources reuse labels across keys (e.g. two "Action" genres)
    final genre = ExtensionFilter()
      ..multiSelect = (MultiSelectFilter()
        ..title = 'Genre'
        ..min = 0
        ..max = 5
        ..options.addAll({
          for (var i = 0; i < 40; i++)
            'g$i': FilterOption()..label = i.isEven ? 'Action' : 'Genre $i',
        }));
    final c = await _pump(tester, {'genre': genre});
    await _openMenu(tester);
    await tester.tap(find.text('search.any'.i18n));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Action'), findsWidgets);
    await tester.enterText(find.byType(EditableText).last, 'act');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Action').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('search.filters'.i18n));
    await tester.pumpAndSettle();
    await tester.tap(find.text('search.apply_filters_one'.i18n));
    await tester.pumpAndSettle();
    expect(_state(c).selected['genre'], hasLength(1));
  });

  testWidgets('menu pills match the forui field tag height', (tester) async {
    await _pump(
      tester,
      {'tags': manyTags(), ..._catalogue()},
      {
        'tags': ['t2'],
      },
    );
    await _openMenu(tester);
    final tag = tester.getSize(
      find
          .ancestor(
            of: find.text('Tag 002'),
            matching: find.byType(FMultiSelectTag),
          )
          .first,
    );
    final pill = tester.getSize(
      find
          .ancestor(of: find.text('Action'), matching: find.byType(SearchPill))
          .first,
    );
    expect(pill.height, tag.height);
  });
}
