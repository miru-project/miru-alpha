import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/domain/models/extension.dart' as domain;
import 'package:miru_alpha/domain/models/extension_view.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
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
}
