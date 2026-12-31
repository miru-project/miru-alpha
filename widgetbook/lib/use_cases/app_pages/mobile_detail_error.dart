/// The real mobile detail page (`DetailLoadingPage`): loaded, loading and
/// failed-to-fetch, mounted over seeded provider overrides like the other app pages so
/// what gets reviewed is exactly what ships.
///
/// Two failure layers exist and both are shown, neither as a full-page error:
/// the route-phase `fetchDetailProvider` failure (the loading scaffold keeps
/// the tapped card's title/cover; the retry tile replaces the unfetchable
/// sections) and the `Detial` provider error (the loaded hero stays, the
/// retry tile replaces the section).
library;

import 'dart:async';
import 'dart:convert';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/ui/features/favorite/views/favorite_view.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';
import 'app_pages.dart' show FakeApplicationController;
import 'desktop_detail.dart' show sampleEpisodeDownload;

const _pkg = 'test.pkg';
const _url = 'https://example.com/one-piece';

WidgetbookComponent mobileDetailErrorComponent() {
  return WidgetbookComponent(
    name: 'Detail page · mobile (app)',
    useCases: [
      WidgetbookUseCase(
        name: 'Loaded',
        builder: (context) => _story(context, _Phase.loaded),
      ),
      // Tablet layout: the page it was opened from stays on the left.
      WidgetbookUseCase(
        name: 'Opened from Favorites',
        builder: (context) =>
            _story(context, _Phase.loaded, fromFavorites: true),
      ),
      WidgetbookUseCase(
        name: 'Loading no cover',
        builder: (context) => _story(context, _Phase.loading),
      ),
      WidgetbookUseCase(
        name: 'Failed to fetch — retry tile',
        builder: (context) => _story(context, _Phase.detailFailed),
      ),
      WidgetbookUseCase(
        name: 'Failed to fetch — card info + retry',
        builder: (context) => _story(context, _Phase.routeFailed),
      ),
    ],
  );
}

enum _Phase { loaded, loading, detailFailed, routeFailed }

ExtensionMeta _meta() => ExtensionMeta(
  name: 'ExampleA',
  version: '2.0.0',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: _pkg,
  webSite: 'https://example.com',
  description: 'test provider',
  tags: const [],
  api: 'v2',
  type: ExtensionType.bangumi,
  // Must never end up in the poster slot.
  icon: 'https://picsum.photos/seed/icon/64/64',
);

const _names = [
  'Romance Dawn',
  'Enter the Great Swordsman! Pirate Hunter Roronoa Zoro!',
  'Morgan versus Luffy',
  "Luffy's Past",
  'A Terrifying Mysterious Power!',
  'Desperate Situation!',
  'Sozetsu Ketto!',
  'Shousha wa Docchi?',
];

/// Episode 1 finished, 2 half way.
List<History> _history() => [
  for (final (i, progress) in const [1440, 700].indexed)
    History(
      title: 'One Piece',
      package: _pkg,
      type: ExtensionType.bangumi.name,
      episodeGroupId: 0,
      episodeId: i,
      progress: progress,
      totalProgress: 1440,
      episodeTitle: _names[i],
      url: '$_url/ep${i + 1}',
      detailUrl: _url,
      date: DateTime(2026),
    ),
];

class _LoadedDetial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier<int>(0),
        detailInfo: _protoDetail(),
        status: DetialStatus.ready,
        historyList: _history(),
      );
}

class _FakeDownloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

/// The title tagged "Watching" and, as its genre, "Action"; in memory.
class _FakeFavorites extends FavoritePageNotifier {
  _FakeFavorites({this.more = 0});

  /// Other titles after the open one.
  final int more;

  @override
  FavoritePageState build() {
    final row = Favorite(
      id: 1,
      package: _pkg,
      url: _url,
      type: ExtensionType.bangumi.name,
      title: 'One Piece',
      date: DateTime(2026),
    );
    FavoriteGroup group(String name, List<Favorite> favorites) =>
        FavoriteGroup(name: name, date: DateTime(2026), favorites: favorites);
    final rows = [
      row..cover = 'https://picsum.photos/seed/onepiece/224/320',
      for (var i = 0; i < more; i++)
        Favorite(
          id: i + 2,
          package: _pkg,
          url: '$_url-$i',
          type: ExtensionType.bangumi.name,
          title: 'Other title ${i + 1}',
          cover: 'https://picsum.photos/seed/other$i/224/320',
          date: DateTime(2026),
        ),
    ];
    return FavoritePageState(
      favorites: rows,
      filteredFavorites: rows,
      favoriteGroups: [
        group('Watching', [row]),
        group('Action', [row]),
        group('Later', []),
      ],
      selectedFavoriteGroups: const [],
    );
  }

  @override
  Future<Favorite> persistFavorite(Favorite draft) async => draft;

  @override
  Future<bool> deleteFavorite(Favorite favorite) async => true;

  @override
  Future<void> persistGroupMembers(List<FavoriteGroup> groups) async {}

  @override
  Future<FavoriteGroup> persistNewGroup(String name) async =>
      FavoriteGroup(name: name, date: DateTime(2026));
}

proto.Detail _protoDetail() {
  final fixture = proto.Detail()
    ..title = 'One Piece'
    ..cover = 'https://picsum.photos/seed/onepiece/224/320'
    ..desc = 'A long description that wraps to a few lines on a phone.'
    ..detailUrl = _url
    ..package = _pkg
    ..episodes = jsonEncode([
      {
        'title': 'Season 1',
        'urls': [
          for (final (i, name) in _names.indexed)
            {'name': 'Episode ${i + 1} - $name', 'url': '$_url/ep${i + 1}'},
        ],
      },
    ]);
  fixture.tags.addAll([
    'Action',
    'Adventure',
    'Fantasy',
    'Shounen',
    'Pirates',
    'Super Power',
    'Found Family',
    'Ensemble Cast',
    'Travel',
    'Swordplay',
    'Tragedy',
  ]);
  return fixture;
}

/// The tapped grid card whose data the loading scaffold carries into the
/// failed state.
ExtensionListItem _cardItem() => ExtensionListItem()
  ..title = 'One Piece'
  ..cover = 'https://picsum.photos/seed/onepiece/224/320';

/// [Detial] frozen in the failed-to-fetch state the app reaches when the DB
/// has no row and the extension fetch failed. Retry and pull-to-refresh are
/// inert: the catalog has no backend to recover from.
class _FailedDetial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) {
    return DetialState(
      selectedGroup: ValueNotifier<int>(0),
      status: DetialStatus.error,
      lastError: 'gRPC error 14, UNAVAILABLE: connection refused',
      lastErrorStack: StackTrace.current,
    );
  }

  @override
  Future<void> retry() async {}

  @override
  Future<bool> refreshFromExtension() async => false;
}

Widget _story(
  BuildContext context,
  _Phase phase, {
  bool fromFavorites = false,
}) {
  final routeFetchFailed = phase == _Phase.routeFailed;
  MiruSettings.seedDefaults();
  final meta = _meta();
  final platform = context.theme.colors.brightness == Brightness.dark
      ? MiruThemes.zinc.dark
      : MiruThemes.zinc.light;
  final container = ProviderContainer(
    overrides: [
      if (routeFetchFailed)
        fetchDetailProvider(_pkg, _url).overrideWith((ref) async {
          // An Error, not an Exception: riverpod's default retry only
          // skips retrying for Error subtypes, and a retried failure
          // flips the page back to its loading skeleton.
          //
          // Hold the loading scaffold for a beat first so the
          // loading->error transition is watchable in the catalog.
          await Future<void>.delayed(const Duration(milliseconds: 1200));
          throw StateError('gRPC unavailable: connection refused');
        })
      else if (phase == _Phase.loading)
        fetchDetailProvider(
          _pkg,
          _url,
        ).overrideWith((ref) => Completer<Detail>().future)
      else
        fetchDetailProvider(_pkg, _url).overrideWith(
          (ref) => MiruCoreEndpoint.detailFromProto(_protoDetail()),
        ),
      detialProvider(_url, meta: meta).overrideWith(
        phase == _Phase.detailFailed || routeFetchFailed
            ? _FailedDetial.new
            : _LoadedDetial.new,
      ),
      downloadProvider.overrideWith(_FakeDownloads.new),
      if (phase == _Phase.loaded)
        favoritePageProvider.overrideWith(
          () => _FakeFavorites(more: fromFavorites ? 11 : 0),
        ),
      for (var i = 3; i <= _names.length; i++)
        episodeDownloadProvider((
          package: _pkg,
          detailUrl: _url,
          key: episodeTaskKey(
            _pkg,
            'Season 1',
            'Episode $i - ${_names[i - 1]}',
          ),
        )).overrideWithValue(sampleEpisodeDownload(i - 1)),
      applicationControllerProvider.overrideWith(
        () => FakeApplicationController(
          ApplicationState(
            themeText: 'light',
            baseColor: 'zinc',
            primaryColor: 'zinc',
            themeData: platform.touch,
            themeMode: ThemeMode.light,
            language: 'en',
          ),
        ),
      ),
    ],
  );
  // The page's route-error branch builds the desktop header's breadcrumb,
  // which calls GoRouter.of — the frame needs a real router, not just
  // PhoneFrame's Navigator.
  return PhoneFrame(
    child: UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: fromFavorites
            ? _besideFavorites(meta)
            : GoRouter(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (_, _) => Scaffold(
                      backgroundColor: platform.touch.colors.background,
                      body: DetailLoadingPage(
                        meta: meta,
                        detailUrl: _url,
                        items: routeFetchFailed ? [_cardItem()] : null,
                        index: 0,
                      ),
                    ),
                  ),
                  for (final path in const [
                    '/mobileWebView',
                    '/search/single',
                    '/search/single/detail',
                    '/watch',
                  ])
                    GoRoute(
                      path: path,
                      builder: (_, _) =>
                          Scaffold(body: Center(child: Text(path))),
                    ),
                ],
              ),
      ),
    ),
  );
}

/// The shell's own pieces: Favorites with the title opened from it.
GoRouter _besideFavorites(ExtensionMeta meta) {
  final router = GoRouter(
    initialLocation: '/home/favorite',
    overridePlatformDefaultLocation: true,
    routes: [
      ShellRoute(
        builder: (_, _, child) => Material(child: child),
        routes: [
          GoRoute(
            path: '/home/favorite',
            pageBuilder: (_, state) => RouterUtil.noTransitionPage(
              state: state,
              child: const FavoriteView(),
            ),
          ),
          GoRoute(
            path: '/search/single/detail',
            pageBuilder: (_, state) => DetailPage(
              key: state.pageKey,
              child: DetailLoadingPage.fromParam(state.extra! as DetailParam),
            ),
          ),
        ],
      ),
    ],
  );
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => router.push(
      '/search/single/detail',
      extra: DetailParam(meta: meta, url: _url),
    ),
  );
  return router;
}
