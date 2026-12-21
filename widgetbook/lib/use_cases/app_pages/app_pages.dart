/// The catalog's APP-PAGE surface: the real `SearchView` and
/// `ExtensionDesktopView` mounted over seeded provider overrides — the same
/// offline trick the widget tests use (fakes extending the app's own
/// notifiers), so what gets reviewed and rated here is exactly what ships.
/// The fixture-built page prototypes this replaced are retired; their seeds
/// live on here as the fakes' data.
library;

import 'dart:async';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/extension.dart' as domain;
import 'package:miru_alpha/domain/models/extension_view.dart' as domain;
import 'package:miru_alpha/domain/models/search.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart'
    as extension_vm;
import 'package:miru_alpha/ui/features/search/view_models/search_view_model.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_desktop_view.dart';
import 'package:miru_alpha/ui/features/search/views/search_view.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:widgetbook/widgetbook.dart';

import 'desktop_detail.dart';
import 'desktop_search_single.dart';
import 'mobile_detail_error.dart';

// ---------------------------------------------------------------------------
// Seeds — the same fixture set the mock-driven NLM rounds rated
// ---------------------------------------------------------------------------

/// The extension store's fixtures: installed, update-available, available,
/// NSFW and one broken manifest, across two repositories.
final List<domain.DomainExtensionMeta> _extSeeds = [
  _domainMeta(
    'MangaDex',
    'mangadex_v2',
    '3.1.2',
    'miru-extensions',
    'MULTI',
    domain.ExtensionType.manga,
    installedVersion: '3.1.2',
    icon: 'https://picsum.photos/seed/mangadex/96/96',
    description: 'Official and scanlation manga chapters in high resolution',
  ),
  _domainMeta(
    'Comick',
    'comick_v2',
    '3.0.0',
    'miru-extensions',
    'EN',
    domain.ExtensionType.manga,
    installedVersion: '2.9.2',
    icon: 'https://picsum.photos/seed/comick/96/96',
    description: 'Large manga catalogue with quality ranks and group scans.',
  ),
  _domainMeta(
    'Bato.to',
    'batoto_v2',
    '1.8.0',
    'keiyoushi',
    'EN',
    domain.ExtensionType.manga,
    icon: 'https://picsum.photos/seed/bato/96/96',
    description: 'Multi-language manga mirror with uploads and comments.',
  ),
  _domainMeta(
    'AnimePahe',
    'animepahe_v2',
    '2.1.0',
    'miru-extensions',
    'EN',
    domain.ExtensionType.bangumi,
    installedVersion: '2.1.0',
    icon: 'https://picsum.photos/seed/pahe/96/96',
    description: 'Anime series with subbed episodes and season listings.',
  ),
  _domainMeta(
    'HiAnime',
    'hianime_v2',
    '4.2.0',
    'miru-extensions',
    'EN',
    domain.ExtensionType.bangumi,
    installedVersion: '4.2.0',
    icon: 'https://picsum.photos/seed/hianime/96/96',
    description: 'Subbed and dubbed anime with episode servers.',
  ),
  _domainMeta(
    'NovelBin',
    'novelbin_v2',
    '1.3.2',
    'keiyoushi',
    'EN',
    domain.ExtensionType.fikushon,
    installedVersion: '1.3.2',
    icon: 'https://picsum.photos/seed/novelbin/96/96',
    description: 'Light novels and web novels with chapter updates.',
  ),
  _domainMeta(
    'LightNovelWorld',
    'lnworld_v2',
    '1.1.0',
    'miru-extensions',
    'MULTI',
    domain.ExtensionType.fikushon,
    icon: 'https://picsum.photos/seed/lnworld/96/96',
    description: 'Translated light novels, updated daily.',
  ),
  _domainMeta(
    'Nhentai',
    'nhentai.net_v2',
    '2.0.4',
    'miru-extensions',
    'EN',
    domain.ExtensionType.manga,
    installedVersion: '2.0.4',
    nsfw: true,
    icon: 'https://picsum.photos/seed/nhentai/96/96',
    description: 'Doujinshi mirror with tag search.',
  ),
  _domainMeta(
    'Wawacity',
    'wawacity_v2',
    '1.6.0',
    'jpnsfw',
    'JA',
    domain.ExtensionType.bangumi,
    installedVersion: '1.6.0',
    nsfw: true,
    icon: 'https://picsum.photos/seed/wawacity/96/96',
    description: 'Film & anime index.',
  ),
  _domainMeta(
    'OldDomain',
    'olddomain_v2',
    '0.9.9',
    'miru-extensions',
    'EN',
    domain.ExtensionType.bangumi,
    installedVersion: '0.9.9',
    icon: null,
    description: 'Legacy source kept installed from an old repo.',
    error: 'Failed to resolve repo.js — site moved',
  ),
];

domain.DomainExtensionMeta _domainMeta(
  String name,
  String packageName,
  String version,
  String author,
  String lang,
  domain.ExtensionType type, {
  String? installedVersion,
  bool nsfw = false,
  String? icon,
  String? description,
  String? error,
}) => domain.DomainExtensionMeta(
  name: name,
  packageName: packageName,
  version: version,
  author: author,
  license: 'MIT',
  lang: lang,
  type: type,
  icon: icon,
  description: description,
  error: error,
  nsfw: nsfw,
  webSite: 'https://example.com',
  tags: const [],
  api: 'v2',
);

domain.DomainExtensionViewState _extensionSeed({
  domain.ExtensionInstallStatus installFilter =
      domain.ExtensionInstallStatus.all,
}) {
  final repos = [
    domain.DomainExtensionRepo(
      name: 'Official Repo',
      url: 'https://repo.miru.dev/index.json',
      extensions: [
        for (final m in _extSeeds)
          if (m.packageName.endsWith('v2') &&
              const [
                'mangadex_v2',
                'animepahe_v2',
                'hianime_v2',
                'lnworld_v2',
                'olddomain_v2',
              ].contains(m.packageName))
            m,
      ],
    ),
    domain.DomainExtensionRepo(
      name: 'Community Repo',
      url: 'https://community.miru.dev/extensions.json',
      extensions: [
        for (final m in _extSeeds)
          if (!const [
            'mangadex_v2',
            'animepahe_v2',
            'hianime_v2',
            'lnworld_v2',
            'olddomain_v2',
          ].contains(m.packageName))
            m,
      ],
    ),
  ];
  return domain.DomainExtensionViewState(
    repos: repos,
    extensions: repos,
    installedPackages: [
      for (final m in _extSeeds)
        if (m.packageName != 'batoto_v2' && m.packageName != 'lnworld_v2')
          m.packageName,
    ],
    metadata: [
      for (final m in _extSeeds)
        if (m.packageName != 'batoto_v2' && m.packageName != 'lnworld_v2') m,
    ],
    installFilter: installFilter,
  );
}

/// The search directory's fixtures (mock "Miru Alpha Search — Entry &
/// Sources"): 12 sources, 4 pinned, 2 hidden.
final List<ExtensionMeta> _sourceSeeds = [
  _source(
    'Miruro',
    '2.4.1',
    'EN',
    ExtensionType.bangumi,
    'HD anime streaming with multi-server fallback',
  ),
  _source(
    'MangaDex',
    '3.1.2',
    'MULTI',
    ExtensionType.manga,
    'Official and scanlation manga chapters in high resolution',
  ),
  _source(
    'NovelUpdates',
    '1.8.2',
    'EN',
    ExtensionType.fikushon,
    'Light novel directory, chapter tracking, and reading lists',
  ),
  _source(
    'Animepahe',
    '0.9.4',
    'EN',
    ExtensionType.bangumi,
    'Fast encoded anime episodes with low bandwidth usage',
  ),
  _source(
    'AniGoGo',
    '1.2.0',
    'EN',
    ExtensionType.bangumi,
    'Subbed and dubbed anime catalog with fast episode indexing',
  ),
  _source(
    'Mikanani',
    '1.0.4',
    'ZH-CN',
    ExtensionType.bangumi,
    'Seasonal anime RSS feeds and fansub release tracker',
  ),
  _source(
    'Nyaa',
    '2.0.1',
    'EN',
    ExtensionType.bangumi,
    'East Asian media directory for anime and raw releases',
  ),
  _source(
    'Rawkuma',
    '1.1.0',
    'JA',
    ExtensionType.manga,
    'Japanese raw manga chapters updated daily',
  ),
  _source(
    'ACG.RIP',
    '0.8.3',
    'ZH-CN',
    ExtensionType.bangumi,
    'Chinese fansubbed anime and OVA archive',
  ),
  _source(
    'ComicK',
    '1.0.2',
    'EN',
    ExtensionType.manga,
    'Community manga reader with multi-language chapters',
  ),
  _source(
    'HiAnime',
    '1.4.0',
    'EN',
    ExtensionType.bangumi,
    'Multi-quality sub and dub anime streaming with skip markers',
    hidden: true,
  ),
  _source(
    'Syosetu',
    '1.5.0',
    'JA',
    ExtensionType.fikushon,
    'Original Japanese web novels and serialized light fiction',
    hidden: true,
  ),
];

ExtensionMeta _source(
  String name,
  String version,
  String lang,
  ExtensionType type,
  String description, {
  bool hidden = false,
}) => ExtensionMeta(
  name: name,
  version: version,
  author: '',
  license: 'MIT',
  lang: lang,
  packageName: 'ext.miru.${name.toLowerCase()}',
  webSite: 'https://example.com',
  tags: const [],
  api: 'v2',
  type: type,
  description: description,
);

const _pinnedSources = {
  'ext.miru.miruro',
  'ext.miru.mangadex',
  'ext.miru.novelupdates',
  'ext.miru.animepahe',
};
const _hiddenSources = {'ext.miru.hianime', 'ext.miru.syosetu'};

// ---------------------------------------------------------------------------
// Fakes — the app's own notifiers, build() seeded, backend methods inert
// ---------------------------------------------------------------------------

class FakeExtensionViewModel extends extension_vm.ExtensionViewModel {
  FakeExtensionViewModel(this._seed);

  final domain.DomainExtensionViewState _seed;

  @override
  domain.DomainExtensionViewState build() => _seed;

  @override
  Future<void> loadRepos({bool force = false}) async {
    // No backend in the catalog; the seeded repo is already the whole world.
  }

  @override
  Future<void> installPackage(String package, String repoUrl) async {
    state = state.copyWith(
      installedPackages: [...state.installedPackages, package],
    );
  }

  @override
  Future<String?> uninstallPackage(String package) async {
    state = state.copyWith(
      installedPackages: state.installedPackages
          .where((p) => p != package)
          .toList(),
    );
    return null;
  }
}

class FakeExtensionPageNotifier extends ExtensionPageNotifier {
  FakeExtensionPageNotifier(this._seed);

  final List<ExtensionMeta> _seed;

  @override
  ExtensionPageModel build() => ExtensionPageModel(
    fetchedRepo: const [],
    extensionList: const [],
    installedPackages: const [],
    metaData: _seed,
    sourceIndex: 0,
  );
}

class FakeSearchPageNotifier extends SearchPageNotifier {
  FakeSearchPageNotifier(this._seed);

  final SearchPageState _seed;

  @override
  SearchPageState build() => _seed;
}

class FakeSearchViewModel extends SearchViewModel {
  @override
  Future<DomainSearchState> build() => Future.value(
    const DomainSearchState(extensions: [], query: '', isLoading: false),
  );
}

class FakeApplicationController extends ApplicationController {
  FakeApplicationController(this._state);

  final ApplicationState _state;

  @override
  ApplicationState build() => _state;
}

// ---------------------------------------------------------------------------
// Frame — desktop forui twin + inert router + the overridden providers
// ---------------------------------------------------------------------------

/// Mounts a real app page on the DESKTOP forui twin (the stories inherit the
/// addon's light/dark toggle but never its touch twin), with a router whose
/// routes the pages push into are registered as inert placeholders, and the
/// seeded provider container.
class DesktopAppFrame extends StatelessWidget {
  const DesktopAppFrame({
    super.key,
    required this.container,
    required this.child,
  });

  final ProviderContainer container;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The real pages read settings synchronously at build (NSFW filter,
    // pinned sets) — seed the shipped defaults; the backend never runs here.
    MiruSettings.seedDefaults();
    final platform = context.theme.colors.brightness == Brightness.dark
        ? MiruThemes.zinc.dark
        : MiruThemes.zinc.light;
    return UncontrolledProviderScope(
      container: container,
      child: FTheme(
        data: platform.desktop,
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              // A bare GoRoute child has NO Material ancestor: every Text under it
              // renders with Flutter's yellow double "missing Material" underline.
              // Scaffold supplies the Material the real page sits on inside the app.
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  backgroundColor: context.theme.colors.background,
                  body: child,
                ),
              ),
              for (final path in const [
                '/search/single',
                '/search/single/detail',
                '/extensionSettings',
                '/mobileWebView',
                '/settings/extension',
              ])
                GoRoute(
                  path: path,
                  builder: (_, _) => Scaffold(body: Center(child: Text(path))),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Per-source first pages for the results stories: one loaded, one still
/// searching, one failed, one empty — every section state on one screen.
List<ExtensionListItem> _fakeResults(String seed, int n) => [
  for (var i = 1; i <= n; i++)
    ExtensionListItem()
      ..title = i.isEven ? '$seed Season $i' : '$seed: Beyond Journey’s End $i'
      ..url = 'https://example.com/$seed/$i'
      ..cover = 'https://picsum.photos/seed/$seed$i/300/450',
];

List<Override> _mixedResultOverrides(String query) => [
  fetchExtensionSearchLatestProvider(
    'ext.miru.miruro',
    1,
    query: query,
  ).overrideWith((ref) async => _fakeResults('frieren', 14)),
  fetchExtensionSearchLatestProvider(
    'ext.miru.mangadex',
    1,
    query: query,
  ).overrideWith((ref) => Completer<List<ExtensionListItem>>().future),
  fetchExtensionSearchLatestProvider(
    'ext.miru.novelupdates',
    1,
    query: query,
  ).overrideWith(
    // Error, not Exception: riverpod does not auto-retry Errors
    (ref) async => throw StateError(
      'gRPC error 14, UNAVAILABLE: upstream timed out after 15s',
    ),
  ),
  fetchExtensionSearchLatestProvider(
    'ext.miru.animepahe',
    1,
    query: query,
  ).overrideWith((ref) async => const <ExtensionListItem>[]),
];

ProviderContainer _searchContainer({
  String query = '',
  bool mixedResults = false,
  ResultsViewMode viewMode = ResultsViewMode.relevance,
}) => ProviderContainer(
  overrides: [
    if (mixedResults) ..._mixedResultOverrides(query),
    searchViewModelProvider.overrideWith(() => FakeSearchViewModel()),
    searchPageProvider.overrideWith(
      () => FakeSearchPageNotifier(
        SearchPageState(
          metaData: _sourceSeeds,
          pinnedExtensions: _pinnedSources,
          query: query,
          resultsViewMode: viewMode,
          existedPinnedExtensions: _pinnedSources,
          hiddenExtensions: _hiddenSources,
          history: const [
            'Frieren',
            'Solo Leveling',
            'Dungeon Meshi',
            'Re:Zero',
          ],
        ),
      ),
    ),
    applicationControllerProvider.overrideWith(
      () => FakeApplicationController(
        ApplicationState(
          themeText: 'light',
          baseColor: 'zinc',
          primaryColor: 'zinc',
          themeData: ThemeUtils.getThemeData(MiruThemes.zinc.light),
          themeMode: ThemeMode.light,
          language: 'en',
        ),
      ),
    ),
  ],
);

ProviderContainer _extensionContainer({
  domain.ExtensionInstallStatus installFilter =
      domain.ExtensionInstallStatus.all,
}) => ProviderContainer(
  overrides: [
    extension_vm.extensionViewModelProvider.overrideWith(
      () =>
          FakeExtensionViewModel(_extensionSeed(installFilter: installFilter)),
    ),
    extensionPageProvider.overrideWith(
      () => FakeExtensionPageNotifier([
        for (final m in _extSeeds)
          ExtensionMeta(
            name: m.name,
            version: m.version,
            author: m.author,
            license: m.license,
            lang: m.lang,
            packageName: m.packageName,
            webSite: m.webSite,
            tags: const [],
            api: m.api,
            type: switch (m.type) {
              domain.ExtensionType.bangumi => ExtensionType.bangumi,
              domain.ExtensionType.manga => ExtensionType.manga,
              domain.ExtensionType.fikushon => ExtensionType.fikushon,
              domain.ExtensionType.all => ExtensionType.all,
            },
            icon: m.icon,
            description: m.description,
          ),
      ]),
    ),
    searchPageProvider.overrideWith(
      () => FakeSearchPageNotifier(
        SearchPageState(
          metaData: _sourceSeeds,
          pinnedExtensions: _pinnedSources,
          query: '',
          existedPinnedExtensions: _pinnedSources,
          hiddenExtensions: _hiddenSources,
        ),
      ),
    ),
    applicationControllerProvider.overrideWith(
      () => FakeApplicationController(
        ApplicationState(
          themeText: 'light',
          baseColor: 'zinc',
          primaryColor: 'zinc',
          themeData: ThemeUtils.getThemeData(MiruThemes.zinc.light),
          themeMode: ThemeMode.light,
          language: 'en',
        ),
      ),
    ),
  ],
);

// ---------------------------------------------------------------------------
// Components
// ---------------------------------------------------------------------------

WidgetbookComponent searchPageAppComponent() {
  return WidgetbookComponent(
    name: 'Search page · desktop (app)',
    useCases: [
      WidgetbookUseCase(
        name: 'Landing (sources)',
        builder: (context) => DesktopAppFrame(
          container: _searchContainer(),
          child: const SearchView(),
        ),
      ),
      WidgetbookUseCase(
        name: 'Results (frieren)',
        builder: (context) => DesktopAppFrame(
          container: _searchContainer(query: 'frieren'),
          child: const SearchView(),
        ),
      ),
      WidgetbookUseCase(
        name: 'Results by source (mixed states)',
        builder: (context) => DesktopAppFrame(
          container: _searchContainer(
            query: 'frieren',
            mixedResults: true,
            viewMode: ResultsViewMode.byExtension,
          ),
          child: const SearchView(),
        ),
      ),
    ],
  );
}

WidgetbookComponent extensionPageAppComponent() {
  return WidgetbookComponent(
    name: 'Extension page · desktop (app)',
    useCases: [
      WidgetbookUseCase(
        name: 'Populated',
        builder: (context) => DesktopAppFrame(
          container: _extensionContainer(),
          child: const ExtensionDesktopView(),
        ),
      ),
      WidgetbookUseCase(
        name: 'Updates queue',
        builder: (context) => DesktopAppFrame(
          container: _extensionContainer(
            installFilter: domain.ExtensionInstallStatus.updates,
          ),
          child: const ExtensionDesktopView(),
        ),
      ),
      WidgetbookUseCase(
        name: 'Empty (no repos)',
        builder: (context) => DesktopAppFrame(
          container: ProviderContainer(
            overrides: [
              extension_vm.extensionViewModelProvider.overrideWith(
                () => FakeExtensionViewModel(
                  const domain.DomainExtensionViewState(),
                ),
              ),
              extensionPageProvider.overrideWith(
                () => FakeExtensionPageNotifier(const []),
              ),
              searchPageProvider.overrideWith(
                () => FakeSearchPageNotifier(
                  SearchPageState(
                    metaData: const [],
                    pinnedExtensions: const {},
                    query: '',
                    existedPinnedExtensions: const {},
                  ),
                ),
              ),
              applicationControllerProvider.overrideWith(
                () => FakeApplicationController(
                  ApplicationState(
                    themeText: 'light',
                    baseColor: 'zinc',
                    primaryColor: 'zinc',
                    themeData: ThemeUtils.getThemeData(MiruThemes.zinc.light),
                    themeMode: ThemeMode.light,
                    language: 'en',
                  ),
                ),
              ),
            ],
          ),
          child: const ExtensionDesktopView(),
        ),
      ),
    ],
  );
}

WidgetbookFolder buildAppPagesFolder() {
  return WidgetbookFolder(
    name: 'App pages',
    children: [
      extensionPageAppComponent(),
      searchPageAppComponent(),
      mobileDetailErrorComponent(),
      desktopDetailComponent(),
      desktopSearchSingleComponent(),
    ],
  );
}
