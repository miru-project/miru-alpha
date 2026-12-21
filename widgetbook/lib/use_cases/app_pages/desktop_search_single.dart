/// The real single-source search page (`/search/single`) at desktop width,
/// over seeded providers: loaded (page 1 + page 2, then end) and loading.
library;

import 'dart:async';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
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
  @override
  SingleSearchPageState build() => SingleSearchPageState();

  @override
  Future<void> fetchInitialFilters() async {}
}

Widget _story(BuildContext context, {required bool loading}) {
  MiruSettings.seedDefaults();
  final meta = _meta();
  final platform = context.theme.colors.brightness == Brightness.dark
      ? MiruThemes.zinc.dark
      : MiruThemes.zinc.light;
  final container = ProviderContainer(
    overrides: [
      searchPageSingleProviderProvider.overrideWith(_FakeSingle.new),
      fetchExtensionSearchLatestProvider(_pkg, 1, query: '').overrideWith(
        (ref) => loading
            ? Completer<List<ExtensionListItem>>().future
            : Future.value(_page(1, 24)),
      ),
      fetchExtensionSearchLatestProvider(
        _pkg,
        2,
        query: '',
      ).overrideWith((ref) async => _page(2, 10)),
      fetchExtensionSearchLatestProvider(
        _pkg,
        3,
        query: '',
      ).overrideWith((ref) async => const <ExtensionListItem>[]),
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
