/// The real single-source search page (`/search/single`) at desktop width,
/// over seeded providers: loaded (page 1 + page 2, then end) and loading.
library;

import 'dart:async';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    hide ExtensionListItem;
import 'package:miru_alpha/model/model.dart' hide ExtensionFilter;
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/search_page_single_view.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:widgetbook/widgetbook.dart';

import 'app_pages.dart' show FakeApplicationController;

const _pkg = 'ext.miru.mangadex';

WidgetbookComponent desktopSearchSingleComponent() {
  return WidgetbookComponent(
    name: 'Search single source · desktop (app)',
    useCases: [
      WidgetbookUseCase(
        name: 'Loaded (paging)',
        builder: (context) => _story(context, loading: false),
      ),
      WidgetbookUseCase(
        name: 'Loading (first page)',
        builder: (context) => _story(context, loading: true),
      ),
      WidgetbookUseCase(
        name: 'Filters at default',
        builder: (context) =>
            _story(context, loading: false, filters: _filters()),
      ),
      WidgetbookUseCase(
        name: 'Filters set',
        builder: (context) => _story(
          context,
          loading: false,
          filters: _filters(),
          selected: const {
            'genre': ['g1', 'g4'],
            'status': ['airing'],
            'year': ['2005', '2018'],
          },
        ),
      ),
    ],
  );
}

ExtensionMeta _meta() => ExtensionMeta(
  name: 'MangaDex',
  version: '1.0.0',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: _pkg,
  webSite: 'https://example.com',
  description: 'test provider',
  tags: const [],
  api: 'v2',
  type: ExtensionType.manga,
);

List<ExtensionListItem> _page(int page, int n) => [
  for (var i = 1; i <= n; i++)
    ExtensionListItem()
      ..title = i % 3 == 0
          ? 'Sousou no Frieren Official Anthology Vol. ${(page - 1) * n + i}'
          : 'Title ${(page - 1) * n + i}'
      ..url = 'https://example.com/$page/$i'
      ..update = 'Ch. ${120 - i}'
      ..cover = 'https://picsum.photos/seed/s$page$i/300/450',
];

/// Inert backend: no filter fetch, query kept local.
class _FakeSingle extends SearchPageSingleProvider {
  _FakeSingle(this.filters, this.selected);

  final Map<String, ExtensionFilter> filters;
  final Map<String, List<String>> selected;

  @override
  SingleSearchPageState build() => SingleSearchPageState(
    pkg: _pkg,
    filter: filters,
    filterOrder: filters.keys.toList(),
    selected: {
      for (final e in filters.entries) e.key: defaultFilterSelection(e.value),
      ...selected,
    },
  );

  @override
  Future<void> fetchInitialFilters() async {}
}

Map<String, FilterOption> _options(Map<String, String> labels) => {
  for (final e in labels.entries) e.key: (FilterOption()..label = e.value),
};

/// One of every kind: short and long multi, select with and without a
/// default, range, text.
Map<String, ExtensionFilter> _filters() => {
  'genre': ExtensionFilter()
    ..multiSelect = (MultiSelectFilter()
      ..title = 'Genre'
      ..max = 3
      ..options.addAll(
        _options(const {
          'g1': 'Action',
          'g2': 'Comedy',
          'g3': 'Drama',
          'g4': 'Fantasy',
          'g5': 'Mystery',
        }),
      )),
  'tags': ExtensionFilter()
    ..multiSelect = (MultiSelectFilter()
      ..title = 'Tags'
      ..max = 20
      ..options.addAll(
        _options({for (var i = 1; i <= 60; i++) 't$i': 'Tag number $i'}),
      )),
  'status': ExtensionFilter()
    ..select = (SelectFilter()
      ..title = 'Status'
      ..default_2 = 'all'
      ..options.addAll(
        _options(const {
          'all': 'All',
          'airing': 'Airing',
          'finished': 'Finished',
        }),
      )),
  'studio': ExtensionFilter()
    ..select = (SelectFilter()
      ..title = 'Studio'
      ..options.addAll(
        _options(const {'a': 'Studio A', 'b': 'Studio B', 'c': 'Studio C'}),
      )),
  'year': ExtensionFilter()
    ..range = (RangeFilter()
      ..title = 'Year'
      ..min = 1990
      ..max = 2026
      ..defaultMin = 1990
      ..defaultMax = 2026),
  'author': ExtensionFilter()
    ..text = (TextFilter()
      ..title = 'Author'
      ..hint = 'Author name'),
};

Widget _story(
  BuildContext context, {
  required bool loading,
  Map<String, ExtensionFilter> filters = const {},
  Map<String, List<String>> selected = const {},
}) {
  MiruSettings.seedDefaults();
  final meta = _meta();
  final platform = context.theme.colors.brightness == Brightness.dark
      ? MiruThemes.zinc.dark
      : MiruThemes.zinc.light;
  final container = ProviderContainer(
    overrides: [
      searchPageSingleProviderProvider.overrideWith(
        () => _FakeSingle(filters, selected),
      ),
      // any query / filter: page 1, page 2, end
      fetchExtensionSearchLatestProvider.overrideWith(
        (ref, args) => loading
            ? Completer<List<ExtensionListItem>>().future
            : Future.value(switch (args.$2) {
                1 => _page(1, 24),
                2 => _page(2, 10),
                _ => const <ExtensionListItem>[],
              }),
      ),
      applicationControllerProvider.overrideWith(
        () => FakeApplicationController(
          ApplicationState(
            themeText: 'light',
            baseColor: 'zinc',
            primaryColor: 'zinc',
            themeData: platform.desktop,
            themeMode: ThemeMode.light,
            language: 'en',
          ),
        ),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: FTheme(
      data: platform.desktop,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(
          initialLocation: '/search/single',
          routes: [
            GoRoute(
              path: '/search',
              builder: (_, _) =>
                  const Scaffold(body: Center(child: Text('/search'))),
              routes: [
                GoRoute(
                  path: 'single',
                  builder: (_, _) => Scaffold(
                    backgroundColor: platform.desktop.colors.background,
                    body: SearchPageSingleView(meta: meta),
                  ),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      builder: (_, _) =>
                          const Scaffold(body: Center(child: Text('detail'))),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
