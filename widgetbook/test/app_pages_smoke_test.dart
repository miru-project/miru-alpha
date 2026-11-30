import 'dart:convert';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/domain/models/extension.dart' as domain;
import 'package:miru_alpha/domain/models/extension_view.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/ui/features/detail/mobile_loaded_page.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_desktop_view.dart';
import 'package:miru_alpha/ui/features/search/views/search_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

// Mirrors widgetbook/lib/use_cases/app_pages/app_pages.dart: the same fakes
// and seeds the catalog's app-page stories mount, asserted here so the
// harness wiring is pinned by a test.

domain.DomainExtensionMeta _domainMeta(
  String name,
  String packageName,
  String version, {
  String? installedVersion,
  bool nsfw = false,
  String? error,
}) => domain.DomainExtensionMeta(
  name: name,
  packageName: packageName,
  version: version,
  author: 'miru-extensions',
  license: 'MIT',
  lang: 'EN',
  type: domain.ExtensionType.manga,
  icon: null,
  description: 'Test description for $name.',
  error: error,
  nsfw: nsfw,
  webSite: 'https://example.com',
  tags: const [],
  api: 'v2',
);

ExtensionMeta _modelMeta(domain.DomainExtensionMeta m) => ExtensionMeta(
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
  description: m.description,
);

DomainExtensionViewState _seed({domain.ExtensionInstallStatus? installFilter}) {
  final repos = <domain.DomainExtensionRepo>[
    domain.DomainExtensionRepo(
      name: 'Official Repo',
      url: 'https://repo.miru.dev/index.json',
      extensions: [
        _domainMeta(
          'MangaDex',
          'mangadex_v2',
          '3.1.2',
          installedVersion: '3.1.2',
        ),
        _domainMeta('Comick', 'comick_v2', '3.0.0', installedVersion: '2.9.2'),
        _domainMeta(
          'OldDomain',
          'olddomain_v2',
          '0.9.9',
          installedVersion: '0.9.9',
          error: 'Failed to resolve repo.js',
        ),
      ],
    ),
  ];
  return DomainExtensionViewState(
    repos: repos,
    extensions: repos,
    installedPackages: const <String>[
      'mangadex_v2',
      'comick_v2',
      'olddomain_v2',
    ],
    metadata: <domain.DomainExtensionMeta>[
      _domainMeta('MangaDex', 'mangadex_v2', '3.1.2'),
      _domainMeta('Comick', 'comick_v2', '2.9.2'),
      _domainMeta('OldDomain', 'olddomain_v2', '0.9.9'),
    ],
    installFilter: installFilter ?? domain.ExtensionInstallStatus.all,
  );
}

class FakeExtensionViewModel extends ExtensionViewModel {
  FakeExtensionViewModel(this._seed);

  final DomainExtensionViewState _seed;

  @override
  DomainExtensionViewState build() => _seed;

  @override
  Future<void> loadRepos({bool force = false}) async {}

  @override
  Future<void> installPackage(String package, String repoUrl) async {
    state = state.copyWith(
      installedPackages: [
        ...state.installedPackages.where((p) => p != package),
        package,
      ],
    );
    state = state.copyWith(
      metadata: [
        for (final m in state.metadata)
          if (m.packageName == package)
            _domainMeta(m.name, m.packageName, m.version)
          else
            m,
      ],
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

class FakeApplicationController extends ApplicationController {
  FakeApplicationController(this._state);

  final ApplicationState _state;

  @override
  ApplicationState build() => _state;
}

ApplicationState _appState() => ApplicationState(
  themeText: 'light',
  baseColor: 'zinc',
  primaryColor: 'zinc',
  themeData: ThemeUtils.getThemeData(MiruThemes.zinc.light),
  themeMode: ThemeMode.light,
  language: 'en',
);

ProviderContainer _extContainer({
  domain.ExtensionInstallStatus? installFilter,
}) => ProviderContainer(
  overrides: [
    extensionViewModelProvider.overrideWith(
      () => FakeExtensionViewModel(_seed(installFilter: installFilter)),
    ),
    extensionPageProvider.overrideWith(
      () => FakeExtensionPageNotifier([
        _modelMeta(_domainMeta('MangaDex', 'mangadex_v2', '3.1.2')),
        _modelMeta(_domainMeta('Comick', 'comick_v2', '3.0.0')),
        _modelMeta(_domainMeta('OldDomain', 'olddomain_v2', '0.9.9')),
      ]),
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
      () => FakeApplicationController(_appState()),
    ),
  ],
);

void main() {
  setUp(() async {
    MiruSettings.seedDefaultsForTest();
    await I18nStatic.warmUp();
  });

  testWidgets('app harness: extension grid renders the store cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = _extContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FTheme(
          data: MiruThemes.zinc.light.desktop,
          child: const ExtensionDesktopView(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('MangaDex'), findsOneWidget);
    expect(find.text('Comick'), findsOneWidget);
    expect(find.text('OldDomain'), findsOneWidget);
    expect(find.textContaining('in 1 repos'), findsOneWidget);
    expect(find.textContaining('across 1 repositories'), findsOneWidget);
  });

  testWidgets('app harness: extension table mode renders rows', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = _extContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FTheme(
          data: MiruThemes.zinc.light.desktop,
          child: const ExtensionDesktopView(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Toggle to the table layout via the segmented control.
    await tester.tap(find.textContaining('List'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('MangaDex'), findsOneWidget);
    expect(find.text('Comick'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
  });

  testWidgets('app harness: updates tab shows the pending update', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = _extContainer(
      installFilter: domain.ExtensionInstallStatus.updates,
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FTheme(
          data: MiruThemes.zinc.light.desktop,
          child: const ExtensionDesktopView(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Comick'), findsOneWidget);
    expect(find.textContaining('updates available'), findsOneWidget);
  });

  testWidgets('app harness: search landing renders the directory', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        searchPageProvider.overrideWith(
          () => FakeSearchPageNotifier(
            SearchPageState(
              metaData: [
                _modelMeta(_domainMeta('MangaDex', 'mangadex_v2', '3.1.2')),
                _modelMeta(_domainMeta('ComicK', 'comick_v2', '1.0.2')),
              ],
              pinnedExtensions: const {'mangadex_v2'},
              query: '',
              existedPinnedExtensions: const {'mangadex_v2'},
            ),
          ),
        ),
        applicationControllerProvider.overrideWith(
          () => FakeApplicationController(_appState()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FTheme(
          data: MiruThemes.zinc.light.desktop,
          child: const SearchView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MangaDex'), findsWidgets);
    expect(find.text('ComicK'), findsOneWidget);

    // The media select drives the provider's real content-type filter:
    // narrowing to a type the seeds don't cover empties the directory.
    container
        .read(searchPageProvider.notifier)
        .setContentType(ExtensionType.bangumi);
    await tester.pump();

    expect(find.text('MangaDex'), findsNothing);
    expect(find.text('ComicK'), findsNothing);

    // Back to all types restores the directory.
    container.read(searchPageProvider.notifier).setContentType(null);
    await tester.pump();

    expect(find.text('MangaDex'), findsOneWidget);
  });

  testWidgets('app harness: mobile detail content page shows the tag chips', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fixture = _protoDetail();
    final detail = MiruCoreEndpoint.detailFromProto(fixture);
    final meta = _detailMeta();
    const detailUrl = 'https://example.com/one-piece';
    final detailPr = detialProvider(detailUrl, meta: meta);
    final container = ProviderContainer(
      overrides: [
        detailPr.overrideWith(() => _ReadyDetial(fixture)),
        downloadProvider.overrideWith(_FakeDownloadsForDetail.new),
        applicationControllerProvider.overrideWith(
          () => FakeApplicationController(_touchAppState()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      _detailPage(
        container,
        MobileLoadedPage(
          detail: detail,
          meta: meta,
          detailUrl: detailUrl,
          detailPr: detailPr,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('One Piece'), findsOneWidget);
    expect(find.text('Action'), findsOneWidget);
    expect(find.text('Adventure'), findsOneWidget);
    expect(find.text('Fantasy'), findsOneWidget);
    expect(find.text('Shounen'), findsOneWidget);
  });

  testWidgets('app harness: mobile detail failed page shows alert + trace', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final meta = _detailMeta();
    const detailUrl = 'https://example.com/one-piece';
    final detailPr = detialProvider(detailUrl, meta: meta);
    final container = ProviderContainer(
      overrides: [
        fetchDetailProvider('test.pkg', detailUrl).overrideWith(
          (ref) async =>
              throw StateError('gRPC unavailable: connection refused'),
        ),
        detailPr.overrideWith(_FailedDetial.new),
        downloadProvider.overrideWith(_FakeDownloadsForDetail.new),
        applicationControllerProvider.overrideWith(
          () => FakeApplicationController(_touchAppState()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      _detailPage(
        container,
        MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => DetailLoadingPage(
                  meta: meta,
                  detailUrl: detailUrl,
                  items: [
                    ExtensionListItem()
                      ..title = 'One Piece'
                      ..cover = '',
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('One Piece'), findsWidgets);
    expect(find.text('Failed to get details on ExampleA'), findsOneWidget);
    expect(find.text('STACK TRACE'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.textContaining('Bad state: gRPC unavailable'), findsOneWidget);
    expect(find.textContaining('#0'), findsOneWidget);
  });
}

// Mirrors widgetbook/lib/use_cases/app_pages/mobile_detail_error.dart: the
// mobile detail page's content and failed-to-fetch states, pinned here so
// the dylib-race catalog launches can't take the verification down with
// them.

ExtensionMeta _detailMeta() => ExtensionMeta(
  name: 'ExampleA',
  version: '2.0.0',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: 'test.pkg',
  webSite: 'https://example.com',
  description: 'test provider',
  tags: const [],
  api: 'v2',
  type: ExtensionType.bangumi,
);

proto.Detail _protoDetail() {
  final fixture = proto.Detail()
    ..title = 'One Piece'
    ..cover = ''
    ..desc = 'A long description that wraps to a few lines on a phone.'
    ..detailUrl = 'https://example.com/one-piece'
    ..package = 'test.pkg'
    ..episodes = jsonEncode([
      {
        'title': 'Season 1',
        'urls': [
          for (var i = 1; i <= 6; i++)
            {'name': 'Episode $i', 'url': 'https://example.com/one-piece/ep$i'},
        ],
      },
    ]);
  fixture.tags.addAll(['Action', 'Adventure', 'Fantasy', 'Shounen']);
  return fixture;
}

class _ReadyDetial extends Detial {
  _ReadyDetial(this.fixture);

  final proto.Detail fixture;

  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier<int>(0),
        detailInfo: fixture,
        status: DetialStatus.ready,
      );
}

class _FailedDetial extends Detial {
  _FailedDetial();

  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier<int>(0),
        status: DetialStatus.error,
        lastError: 'gRPC error 14, UNAVAILABLE: connection refused',
        lastErrorStack: StackTrace.current,
      );

  @override
  Future<void> retry() async {}

  @override
  Future<bool> refreshFromExtension() async => false;
}

class _FakeDownloadsForDetail extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

ApplicationState _touchAppState() => ApplicationState(
  themeText: 'light',
  baseColor: 'zinc',
  primaryColor: 'zinc',
  themeData: MiruThemes.zinc.light.touch,
  themeMode: ThemeMode.light,
  language: 'en',
);

Widget _detailPage(ProviderContainer container, Widget body) => FTheme(
  // Material localizations come from MaterialApp — the hero's SelectionArea
  // requires them, exactly like the catalog's own MaterialApp harness.
  data: MiruThemes.zinc.light.touch,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    home: UncontrolledProviderScope(container: container, child: body),
  ),
);
