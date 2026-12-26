/// Mirrors test/ui/features/history/history_view_widget_test.dart states
/// for the catalog.
///
/// skipped: the tap-resolves-missing-extension assertion — a runtime
/// behaviour (the watch session's toast) the catalog shows live when the
/// row in the "extension gone" use-case is tapped; there is no separate
/// visual state to mount. Long-press or ⋯ opens the actions sheet (resume /
/// detail / remove) interactively. i18n keys render raw here — expected.
library;

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/features/history/views/history_desktop_view.dart';
import 'package:miru_alpha/ui/features/history/views/history_view.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

WidgetbookComponent buildHistoryViewComponent() {
  return WidgetbookComponent(
    name: 'HistoryView',
    useCases: [
      WidgetbookUseCase(name: 'Empty — no history', builder: _emptyView),
      WidgetbookUseCase(
        name: 'One history row (50% progress)',
        builder: _oneHistoryRow,
      ),
      WidgetbookUseCase(
        name: 'Sections + filters',
        builder: _sectionsAndFilters,
      ),
      WidgetbookUseCase(name: '24 sources', builder: _manySources),
      WidgetbookUseCase(
        name: 'Extension gone — raw-key subtitle (tap/long-press safe)',
        builder: _extensionGone,
      ),
      for (final dark in const [true, false])
        for (final layout in const ['list', 'grid'])
          WidgetbookUseCase(
            name: 'Desktop $layout ${dark ? 'dark' : 'light'}',
            builder: (_) => _desktop(dark: dark, layout: layout),
          ),
    ],
  );
}

class _FakeHistoryPageNotifier extends HistoryPageNotifier {
  _FakeHistoryPageNotifier(this._state);
  final HistoryPageState _state;

  @override
  HistoryPageState build() => _state;
}

class _FakeApplicationController extends ApplicationController {
  _FakeApplicationController(this._state);
  final ApplicationState _state;

  @override
  ApplicationState build() => _state;
}

class _FakeExtensionPageNotifier extends ExtensionPageNotifier {
  _FakeExtensionPageNotifier(this._state);
  final ExtensionPageModel _state;

  @override
  ExtensionPageModel build() => _state;
}

ApplicationState _appState() => ApplicationState(
  themeText: 'light',
  baseColor: 'zinc',
  primaryColor: 'zinc',
  themeData: ThemeUtils.getThemeData(MiruThemes.zinc.light),
  themeMode: ThemeMode.system,
  language: 'en',
);

History _history(int id, String title) => History(
  package: 'missing.pkg',
  url: 'https://episode/$id',
  detailUrl: 'https://detail/$id',
  type: 'bangumi',
  episodeGroupId: 0,
  episodeId: 0,
  title: title,
  episodeTitle: 'EP $id',
  progress: 50,
  totalProgress: 100,
  date: DateTime(2026, 1, 1),
);

/// The test's `pumpHistory` wiring: empty extension list (a history row
/// that outlived its extension), the app controller, and the `/watch` +
/// `/search/single/detail` escape routes the tap/long-press paths use.
Widget _historyView(
  BuildContext context,
  List<History> items, {
  List<ExtensionMeta> sources = const [],
}) {
  MiruSettings.seedDefaults();
  final container = ProviderContainer(
    overrides: [
      historyPageProvider.overrideWith(
        () => _FakeHistoryPageNotifier(
          HistoryPageState(history: items, filteredHistory: items),
        ),
      ),
      extensionPageProvider.overrideWith(
        () => _FakeExtensionPageNotifier(
          ExtensionPageModel(
            fetchedRepo: const [],
            extensionList: const [],
            installedPackages: const [],
            metaData: sources,
            sourceIndex: 0,
          ),
        ),
      ),
      applicationControllerProvider.overrideWith(
        () => _FakeApplicationController(_appState()),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: PhoneFrame(
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const HistoryView(),
            ),
            GoRoute(
              path: '/watch',
              builder: (context, state) => const SizedBox(),
            ),
            GoRoute(
              path: '/search/single/detail',
              builder: (context, state) => const SizedBox(),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _emptyView(BuildContext context) => _historyView(context, const []);

Widget _oneHistoryRow(BuildContext context) {
  final histories = [
    History(
      package: 'test.package',
      url: 'https://example.com/1',
      detailUrl: 'https://example.com/1',
      type: 'manga',
      episodeGroupId: 0,
      episodeId: 0,
      title: 'Test History',
      episodeTitle: 'Ep 1',
      progress: 5,
      totalProgress: 10,
      date: DateTime.now(),
    ),
  ];
  return _historyView(context, histories);
}

Widget _extensionGone(BuildContext context) =>
    _historyView(context, [_history(1, 'Episode One')]);

ExtensionMeta _source(String package, String name, ExtensionType type) =>
    ExtensionMeta(
      name: name,
      version: '1.0.0',
      author: '',
      license: '',
      lang: 'en',
      packageName: package,
      webSite: '',
      tags: const [],
      api: '1',
      type: type,
    );

/// The desktop page over the same rows; covers where the network allows.
Widget _desktop({required bool dark, required String layout}) {
  // read synchronously by the page; cache only, never written
  MiruSettings.seedDefaultsForTest({SettingKey.historyLayout: layout});
  final theme = dark ? MiruThemes.zinc.dark : MiruThemes.zinc.light;
  final items = [
    for (final h in _sampleRows()) h.package == 'gone' ? h : _withCover(h),
  ];
  return ProviderScope(
    key: ValueKey((dark, layout)),
    overrides: [
      historyPageProvider.overrideWith(
        () => _FakeHistoryPageNotifier(
          HistoryPageState(history: items, filteredHistory: items),
        ),
      ),
      extensionPageProvider.overrideWith(
        () => _FakeExtensionPageNotifier(
          ExtensionPageModel(
            fetchedRepo: const [],
            extensionList: const [],
            installedPackages: const [],
            metaData: _sampleSources,
            sourceIndex: 0,
          ),
        ),
      ),
      applicationControllerProvider.overrideWith(
        () => _FakeApplicationController(
          _appState().copyWith(themeData: theme.desktop),
        ),
      ),
    ],
    child: FTheme(
      data: theme.desktop,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (_, child) => FTheme(data: theme.desktop, child: child!),
        home: ColoredBox(
          color: theme.desktop.colors.background,
          child: const HistoryDesktopView(),
        ),
      ),
    ),
  );
}

History _withCover(History h) => History(
  id: h.id,
  package: h.package,
  url: h.url,
  detailUrl: h.detailUrl,
  cover: 'https://picsum.photos/seed/miru${h.id}/300/450',
  type: h.type,
  episodeGroupId: h.episodeGroupId,
  episodeId: h.episodeId,
  title: h.title,
  episodeTitle: h.episodeTitle,
  progress: h.progress,
  totalProgress: h.totalProgress,
  date: h.date,
);

/// Every date section, all three media types, long title, finished row and a
/// source that is no longer installed.
List<History> _sampleRows() {
  final now = DateTime.now();
  History row(
    int i,
    String package,
    String type,
    String title,
    String episode,
    int progress,
    int total,
    int daysAgo,
  ) => History(
    id: i,
    package: package,
    url: 'https://episode/$i',
    detailUrl: 'https://detail/$i',
    type: type,
    episodeGroupId: 0,
    episodeId: i,
    title: title,
    episodeTitle: episode,
    progress: progress,
    totalProgress: total,
    date: now.subtract(Duration(days: daysAgo, minutes: i)),
  );
  return [
    row(
      1,
      'raw',
      'manga',
      'Shangri-La Frontier: Kusoge Hunter, Kamige ni Idoman to su',
      'Chapter 3',
      10,
      33,
      0,
    ),
    row(2, 'ani', 'bangumi', 'Reborn as a Space Mercenary', '1', 480, 1440, 0),
    row(
      3,
      'ani',
      'bangumi',
      'Frieren: Beyond Journey’s End',
      '28',
      1440,
      1440,
      1,
    ),
    row(4, 'raw', 'manga', 'Dungeon Meshi', 'Chapter 97', 21, 22, 4),
    row(5, 'nov', 'fikushon', 'Mushoku Tensei', 'Volume 2', 120, 400, 5),
    row(6, 'gone', 'manga', 'Yotsuba&!', 'Chapter 110', 4, 30, 20),
    row(7, 'raw', 'manga', 'Berserk', 'Chapter 364', 9, 24, 90),
    row(8, 'ani', 'bangumi', 'Planetes', '26', 300, 1500, 500),
  ];
}

final _sampleSources = [
  _source('raw', 'Rawkuma', ExtensionType.manga),
  _source('ani', 'AniGoGo', ExtensionType.bangumi),
  _source('nov', 'NovelFull', ExtensionType.fikushon),
];

Widget _sectionsAndFilters(BuildContext context) =>
    _historyView(context, _sampleRows(), sources: _sampleSources);

/// Past five sources the rail keeps the most used; All 24 opens the sheet.
Widget _manySources(BuildContext context) {
  final now = DateTime.now();
  return _historyView(
    context,
    [
      for (var i = 0; i < 24; i++)
        History(
          id: i,
          package: 'src$i',
          url: 'https://episode/$i',
          detailUrl: 'https://detail/$i',
          type: 'manga',
          episodeGroupId: 0,
          episodeId: i,
          title: 'Series $i',
          episodeTitle: 'Chapter ${i + 1}',
          progress: i.isEven ? 10 : 30,
          totalProgress: 30,
          date: now.subtract(Duration(days: i)),
        ),
    ],
    sources: [
      for (var i = 0; i < 24; i++)
        _source('src$i', 'Source $i', ExtensionType.manga),
    ],
  );
}
