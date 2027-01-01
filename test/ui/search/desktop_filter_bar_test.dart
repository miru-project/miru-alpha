import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_bar.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

Map<String, FilterOption> _opts(Iterable<String> labels) => {
  for (final l in labels) l.toLowerCase(): (FilterOption()..label = l),
};

ExtensionFilter _select({String def = ''}) =>
    ExtensionFilter()
      ..select = (SelectFilter()
        ..title = 'Status'
        ..default_2 = def
        ..options.addAll(_opts(['All', 'Airing', 'Finished'])));

ExtensionFilter _multi({
  int min = 0,
  int max = 8,
  List<String> def = const [],
  Iterable<String> options = const ['Action', 'Comedy', 'Drama'],
}) => ExtensionFilter()
  ..multiSelect = (MultiSelectFilter()
    ..title = 'Genre'
    ..min = min
    ..max = max
    ..default_4.addAll(def)
    ..options.addAll(_opts(options)));

ExtensionFilter _range() => ExtensionFilter()
  ..range = (RangeFilter()
    ..title = 'Year'
    ..min = 1990
    ..max = 2026
    ..defaultMin = 1990
    ..defaultMax = 2026);

ExtensionFilter _text() =>
    ExtensionFilter()..text = (TextFilter()..title = 'Author');

/// Counts publishes; no backend.
class _Fake extends SearchPageSingleProvider {
  _Fake(this.filters);
  final Map<String, ExtensionFilter> filters;
  int applied = 0;

  @override
  SingleSearchPageState build() => SingleSearchPageState(
    filter: filters,
    filterOrder: filters.keys.toList(),
    selected: {
      for (final e in filters.entries) e.key: defaultFilterSelection(e.value),
    },
  );

  @override
  Future<void> applyFilters() async {
    applied++;
    publishStagedFilters();
  }
}

class _FakeTab extends SearchPageNotifier {
  @override
  SearchPageState build() => SearchPageState(
    metaData: const [],
    pinnedExtensions: const {},
    query: '',
    existedPinnedExtensions: const {},
  );
}

late _Fake _fake;

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Map<String, ExtensionFilter> filters,
) async {
  final c = ProviderContainer(
    overrides: [
      searchPageSingleProviderProvider.overrideWith(
        () => _fake = _Fake(filters),
      ),
      searchPageProvider.overrideWith(_FakeTab.new),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: FTheme(
        data: ThemeUtils.resolveDarkTheme('zinc', 'none').desktop,
        child: const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: DesktopFilterBar(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return c;
}

List<String>? _applied(ProviderContainer c, String key) => c
    .read(searchPageSingleProviderProvider)
    .appliedFilter
    ?.selections[key]
    ?.values;

Finder _button(String label) => find.bySemanticsLabel(label);

void main() {
  setUpAll(() async => I18nStatic.warmUp());

  testWidgets('no filters: no bar', (tester) async {
    await _pump(tester, const {});
    expect(find.byType(FButton), findsNothing);
  });

  testWidgets('select: shows its default, a pick applies and closes', (
    tester,
  ) async {
    final c = await _pump(tester, {'status': _select(def: 'all')});
    expect(_button('Status: All'), findsOneWidget);
    expect(find.text('search.filters_reset_all'.i18n), findsNothing);

    await tester.tap(_button('Status: All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Airing'));
    await tester.pumpAndSettle();
    expect(_applied(c, 'status'), ['airing']);
    expect(_fake.applied, 1);
    expect(find.text('Finished'), findsNothing);
    expect(_button('Status: Airing'), findsOneWidget);

    await tester.tap(find.text('search.filters_reset_all'.i18n));
    await tester.pumpAndSettle();
    expect(_applied(c, 'status'), ['all']);
    expect(find.text('search.filters_reset_all'.i18n), findsNothing);
  });

  testWidgets('multi: several ticks are one fetch, menu stays open', (
    tester,
  ) async {
    final c = await _pump(tester, {'genre': _multi()});
    await tester.tap(_button('Genre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drama'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Action'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_fake.applied, 0);
    await tester.pump(kFilterApplyDelay);
    expect(_fake.applied, 1);
    expect(_applied(c, 'genre'), ['drama', 'action']);
    expect(find.text('Comedy'), findsOneWidget);
  });

  testWidgets('closing applies a pending edit at once', (tester) async {
    final c = await _pump(tester, {'genre': _multi()});
    await tester.tap(_button('Genre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drama'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Comedy'), findsNothing);
    expect(_applied(c, 'genre'), ['drama']);
    await tester.pump(kFilterApplyDelay);
    expect(_fake.applied, 1);
  });

  testWidgets('below the minimum is never applied', (tester) async {
    final c = await _pump(tester, {
      'genre': _multi(min: 1, def: ['action']),
    });
    await tester.tap(_button('Genre: Action'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Action'));
    await tester.pump(kFilterApplyDelay * 2);
    expect(
      find.text('search.pick_at_least'.i18n.fill({'count': '1'})),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_fake.applied, 0);
    expect(c.read(searchPageSingleProviderProvider).selected['genre'], [
      'action',
    ]);
    expect(_button('Genre: Action'), findsOneWidget);
  });

  testWidgets('at the maximum the rest is disabled', (tester) async {
    final c = await _pump(tester, {'genre': _multi(max: 2)});
    await tester.tap(_button('Genre'));
    await tester.pumpAndSettle();
    for (final l in ['Action', 'Comedy', 'Drama']) {
      await tester.tap(find.text(l), warnIfMissed: false);
      await tester.pump();
    }
    await tester.pump(kFilterApplyDelay);
    expect(_applied(c, 'genre'), ['action', 'comedy']);
  });

  testWidgets('long list: search narrows it', (tester) async {
    await _pump(tester, {
      'genre': _multi(options: [for (var i = 10; i < 40; i++) 'Tag $i']),
    });
    await tester.tap(_button('Genre'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'tag 33');
    await tester.pump();
    expect(find.text('Tag 33'), findsOneWidget);
    expect(find.text('Tag 10'), findsNothing);
  });

  testWidgets('range: valid years apply, inverted ones do not', (tester) async {
    final c = await _pump(tester, {'year': _range()});
    await tester.tap(_button('Year'));
    await tester.pumpAndSettle();
    final from = find.byType(EditableText).first;
    await tester.enterText(from, '2005');
    await tester.pump(kFilterApplyDelay);
    expect(_applied(c, 'year'), ['2005', '2026']);
    expect(_button('Year: 2005 – 2026'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).last, '2001');
    await tester.pump(kFilterApplyDelay);
    expect(_applied(c, 'year'), ['2005', '2026']);
    expect(find.text('search.range_order'.i18n), findsOneWidget);

    await tester.tap(find.text('search.reset'.i18n));
    await tester.pumpAndSettle();
    expect(_applied(c, 'year'), ['1990', '2026']);
    expect(find.text('search.range_order'.i18n), findsNothing);
    expect(find.text('2001'), findsNothing);
  });

  testWidgets('text: applies after typing stops', (tester) async {
    final c = await _pump(tester, {'author': _text()});
    await tester.tap(_button('Author'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Yam');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(EditableText), 'Yamada');
    await tester.pump(kFilterApplyDelay);
    expect(_fake.applied, 1);
    expect(_applied(c, 'author'), ['Yamada']);
  });

  testWidgets('opening the search panel closes the menu, keeps the edit', (
    tester,
  ) async {
    final c = await _pump(tester, {'genre': _multi()});
    await tester.tap(_button('Genre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drama'));
    await tester.pump();
    c.read(searchPageProvider.notifier).setOpen(true);
    await tester.pumpAndSettle();
    expect(find.text('Comedy'), findsNothing);
    expect(_applied(c, 'genre'), ['drama']);
    expect(_fake.applied, 1);
  });
}
