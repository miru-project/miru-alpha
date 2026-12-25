/// Mirrors test/ui/features/favorite/favorite_view_widget_test.dart states
/// for the catalog, plus richer mobile previews.
///
/// The extension list is populated with a small metadata set so a tile's
/// subtitle renders the source name instead of the "package not found" raw
/// key. Covers point at picsum placeholders, served through the catalog's
/// loopback image proxy (see `catalog_image_proxy.dart`) — ImageWidget always
/// routes through the core proxy, so no cover renders without it.
///
/// Every state renders inside [PhoneFrame] (412 wide → below the `lg`
/// breakpoint → the mobile branch), and the fake notifier applies type/tag
/// filters in memory so the header chips are interactive in the catalog.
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
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/favorite_progress_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/features/favorite/views/favorite_view.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_group_sheet.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

WidgetbookComponent buildFavoriteViewComponent() {
  return WidgetbookComponent(
    name: 'FavoriteView',
    useCases: [
      WidgetbookUseCase(name: 'Empty — no favorites', builder: _emptyView),
      WidgetbookUseCase(
        name: 'Grid — one favorite tile (long-press for actions)',
        builder: _oneFavorite,
      ),
      WidgetbookUseCase(
        name: 'Grid — populated · covers + mixed types',
        builder: _populatedGrid,
      ),
      WidgetbookUseCase(name: 'Grid — progress', builder: _progressGrid),
      WidgetbookUseCase(
        name: 'Grid — tag selected · badge + filtered',
        builder: _tagSelected,
      ),
      WidgetbookUseCase(
        name: 'Grid — type filtered · manga only',
        builder: _typeFiltered,
      ),
      // Hold a chip: it lifts, the others slide aside, a red delete zone
      // appears above the sheet. Edit shows the tap-only ×.
      WidgetbookUseCase(
        name: 'Group sheet · drag to reorder or delete',
        builder: (context) => _groupSheet(_groupNames.take(6).toList()),
      ),
      WidgetbookUseCase(
        name: 'Group sheet · many groups (scrolls, auto-scroll on drag)',
        builder: (context) => _groupSheet(_groupNames),
      ),
    ],
  );
}

/// A [FavoritePageNotifier] that keeps its state in memory and applies the
/// same filters the real notifier does, minus the database. This is what
/// makes the type chips and long-press remove work live in the catalog.
class _FakeFavoritePageNotifier extends FavoritePageNotifier {
  _FakeFavoritePageNotifier(FavoritePageState initial) : _initial = initial;

  FavoritePageState _initial;

  @override
  FavoritePageState build() => _initial;

  void _commit(FavoritePageState next) {
    _initial = next;
    state = next;
  }

  @override
  void filterWithType(Set<ExtensionType> type) {
    final filtered = type.isEmpty
        ? _initial.favorites
        : _initial.favorites
              .where((f) => type.contains(stringToExtensionType(f.type)))
              .toList();
    _commit(
      _initial.copyWith(selectedTypes: type, filteredFavorites: filtered),
    );
  }

  @override
  void filterFavoriteGroups(List<FavoriteGroup> groups) {
    final filtered = groups.isEmpty
        ? _initial.favorites
        : groups.expand((g) => g.favorites).toList();
    _commit(
      _initial.copyWith(
        selectedFavoriteGroups: groups,
        filteredFavorites: filtered,
      ),
    );
  }

  @override
  void toggleGroupName(String name) {
    final selected = _initial.selectedFavoriteGroups;
    final next = selected.any((g) => g.name == name)
        ? selected.where((g) => g.name != name).toList()
        : [
            ...selected,
            ..._initial.favoriteGroups.where((g) => g.name == name),
          ];
    filterFavoriteGroups(next);
  }

  @override
  Future<bool> deleteFavorite(Favorite favorite) async {
    _commit(
      _initial.copyWith(
        favorites: _initial.favorites
            .where((f) => f.id != favorite.id)
            .toList(),
        filteredFavorites: _initial.filteredFavorites
            .where((f) => f.id != favorite.id)
            .toList(),
      ),
    );
    return true;
  }
}

/// The real notifier's in-memory paths (toggle, reorder, deferred delete,
/// undo, add) with the database calls stubbed out.
class _SheetFavorites extends FavoritePageNotifier {
  _SheetFavorites(this._initial);
  final FavoritePageState _initial;

  @override
  FavoritePageState build() => _initial;

  @override
  Future<void> refreshFavoritesAndGroup() async {}

  @override
  Future<bool> deleteFavoriteGroup(FavoriteGroup favoriateGroup) async => true;
}

const _groupNames = [
  'Watching',
  'Plan to watch',
  'Favourites',
  'Isekai',
  'Rewatch',
  'Seasonal',
  'Manga',
  'Completed',
  'Dropped',
  'Slice of life',
  'Mecha',
  'Light novels',
  'Weekend',
  'Kids',
  'Classics',
];

/// The sheet docked at the bottom of a phone over a stand-in feed, the way
/// [showFavoriteGroupSheet] shows it.
Widget _groupSheet(List<String> names) {
  MiruSettings.seedDefaults();
  MiruSettings.setFavoriteGroupOrder(const []);
  final groups = [
    for (final n in names) FavoriteGroup(name: n, date: DateTime(2026)),
  ];
  return ProviderScope(
    overrides: [
      favoritePageProvider.overrideWith(
        () => _SheetFavorites(
          FavoritePageState(
            favorites: const [],
            favoriteGroups: groups,
            filteredFavorites: const [],
            selectedFavoriteGroups: [groups[0], groups[2]],
          ),
        ),
      ),
    ],
    child: PhoneFrame(
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            backgroundColor: context.theme.colors.muted,
            body: const Align(
              alignment: Alignment.bottomCenter,
              child: FavoriteGroupSheet(),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FakeHistory extends HistoryPageNotifier {
  _FakeHistory(this._rows);
  final List<History> _rows;

  @override
  HistoryPageState build() =>
      HistoryPageState(history: _rows, filteredHistory: _rows);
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

/// The test's pump: width 412 keeps the mobile branch below the lg
/// breakpoint — [PhoneFrame] pins it.
Widget _favoriteView(
  BuildContext context, {
  required FavoritePageState state,
  List<ExtensionMeta> metaData = const [],
  List<History> history = const [],
}) {
  MiruSettings.seedDefaults();
  final container = ProviderContainer(
    overrides: [
      favoritePageProvider.overrideWith(() => _FakeFavoritePageNotifier(state)),
      historyPageProvider.overrideWith(() => _FakeHistory(history)),
      // 24 episodes each; favorite 4 has no stored list.
      favoriteDetailProvider.overrideWith(
        (ref, key) async => key.detailUrl.endsWith('/4')
            ? null
            : Detail(
                title: '',
                package: key.package,
                detailUrl: key.detailUrl,
                episodes: [
                  ExtensionEpisodeGroup(
                    title: '',
                    urls: [
                      for (var i = 1; i <= 24; i++)
                        ExtensionEpisode(
                          name: 'Episode $i',
                          url: '${key.detailUrl}/$i',
                        ),
                    ],
                  ),
                ],
              ),
      ),
      applicationControllerProvider.overrideWith(
        () => _FakeApplicationController(_appState()),
      ),
      extensionPageProvider.overrideWith(
        () => _FakeExtensionPageNotifier(
          ExtensionPageModel(
            fetchedRepo: const [],
            extensionList: const [],
            installedPackages: const [],
            metaData: metaData,
            sourceIndex: 0,
          ),
        ),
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
              builder: (context, state) => const FavoriteView(),
            ),
            // Tap-through target for a tile: a stub so opening a favorite in
            // the catalog does not hit an unregistered route.
            GoRoute(
              path: '/search/single/detail',
              builder: (context, state) =>
                  const Scaffold(body: Center(child: Text('probe-detail'))),
            ),
          ],
        ),
      ),
    ),
  );
}

FavoritePageState _stateFor(List<Favorite> favorites) => FavoritePageState(
  favorites: favorites,
  favoriteGroups: const [],
  filteredFavorites: favorites,
  selectedFavoriteGroups: const [],
);

/// Picsum placeholder cover — `?random=<id>` keeps every tile's image unique.
String _cover(int id) => 'https://picsum.photos/200/300?random=$id';

Favorite _favorite(int id, String title, String type, String package) =>
    Favorite(
      id: id,
      package: package,
      url: 'https://example.com/favorite/$id',
      type: type,
      title: title,
      cover: _cover(id),
      date: DateTime(2026, 1, 1),
    );

final _videoMeta = ExtensionMeta(
  name: 'ExampleA',
  version: '1.0.0',
  author: 'catalog',
  license: 'MIT',
  lang: 'en',
  packageName: 'pkg.video',
  webSite: 'https://example.com',
  tags: [],
  api: 'v2',
  type: ExtensionType.bangumi,
);

final _mangaMeta = ExtensionMeta(
  name: 'ExampleB',
  version: '1.0.0',
  author: 'catalog',
  license: 'MIT',
  lang: 'en',
  packageName: 'pkg.manga',
  webSite: 'https://example.com',
  tags: [],
  api: 'v2',
  type: ExtensionType.manga,
);

final _novelMeta = ExtensionMeta(
  name: 'ExampleC',
  version: '1.0.0',
  author: 'catalog',
  license: 'MIT',
  lang: 'en',
  packageName: 'pkg.novel',
  webSite: 'https://example.com',
  tags: [],
  api: 'v2',
  type: ExtensionType.fikushon,
);

final _metaData = [_videoMeta, _mangaMeta, _novelMeta];

Widget _emptyView(BuildContext context) =>
    _favoriteView(context, state: _stateFor(const []));

Widget _oneFavorite(BuildContext context) => _favoriteView(
  context,
  state: _stateFor([_favorite(1, 'Test Favorite', 'manga', 'pkg.manga')]),
  metaData: _metaData,
);

Widget _populatedGrid(BuildContext context) => _favoriteView(
  context,
  state: _stateFor([
    _favorite(1, 'Daemons of the Shadow Realm', 'bangumi', 'pkg.video'),
    _favorite(2, 'Manga Title One', 'manga', 'pkg.manga'),
    _favorite(
      3,
      'A Very Long Light Novel Name That Wraps',
      'fikushon',
      'pkg.novel',
    ),
    _favorite(4, 'Second Manga', 'manga', 'pkg.manga'),
    _favorite(5, 'Anime Two', 'bangumi', 'pkg.video'),
    _favorite(6, 'Third Manga', 'manga', 'pkg.manga'),
  ]),
  metaData: _metaData,
);

Widget _tagSelected(BuildContext context) {
  final anime = [
    _favorite(1, 'Daemons of the Shadow Realm', 'bangumi', 'pkg.video'),
    _favorite(5, 'Anime Two', 'bangumi', 'pkg.video'),
  ];
  final manga = [
    _favorite(2, 'Manga Title One', 'manga', 'pkg.manga'),
    _favorite(4, 'Second Manga', 'manga', 'pkg.manga'),
  ];
  final novel = [_favorite(6, 'Novel One', 'fikushon', 'pkg.novel')];
  final groups = [
    FavoriteGroup(name: 'Anime', date: DateTime(2026, 1, 1), favorites: anime),
    FavoriteGroup(name: 'Manga', date: DateTime(2026, 1, 1), favorites: manga),
    FavoriteGroup(name: 'Novel', date: DateTime(2026, 1, 1), favorites: novel),
  ];
  return _favoriteView(
    context,
    state: FavoritePageState(
      favorites: [...anime, ...manga, ...novel],
      favoriteGroups: groups,
      filteredFavorites: [...anime, ...manga, ...novel],
      // Select all 3 groups → the rail shows 2 chips + a '+1' overflow chip.
      selectedFavoriteGroups: groups,
    ),
    metaData: _metaData,
  );
}

Widget _typeFiltered(BuildContext context) {
  final favorites = [
    _favorite(1, 'Daemons of the Shadow Realm', 'bangumi', 'pkg.video'),
    _favorite(2, 'Manga Title One', 'manga', 'pkg.manga'),
    _favorite(
      3,
      'A Very Long Light Novel Name That Wraps',
      'fikushon',
      'pkg.novel',
    ),
    _favorite(4, 'Second Manga', 'manga', 'pkg.manga'),
  ];
  return _favoriteView(
    context,
    state: FavoritePageState(
      favorites: favorites,
      favoriteGroups: const [],
      filteredFavorites: favorites.where((f) => f.type == 'manga').toList(),
      selectedFavoriteGroups: const [],
      selectedTypes: {ExtensionType.manga},
    ),
    metaData: _metaData,
  );
}

/// Episodes 1..[done] finished, the next one at [percent].
List<History> _watched(Favorite f, int done, [int percent = 0]) => [
  for (var i = 1; i <= done + (percent > 0 ? 1 : 0); i++)
    History(
      package: f.package,
      url: '${f.url}/$i',
      detailUrl: f.url,
      type: f.type,
      episodeGroupId: 0,
      episodeId: i - 1,
      title: f.title,
      episodeTitle: 'Episode $i',
      progress: i <= done ? 100 : percent,
      totalProgress: 100,
      date: DateTime(2026, 1, 1, 0, i),
    ),
];

/// Running, finished, untouched, list unknown, AniList beside, just begun.
Widget _progressGrid(BuildContext context) {
  final f = [
    _favorite(1, 'Daemons of the Shadow Realm', 'bangumi', 'pkg.video'),
    _favorite(2, 'Manga Title One', 'manga', 'pkg.manga'),
    _favorite(3, 'A Very Long Light Novel Name', 'fikushon', 'pkg.novel'),
    _favorite(4, 'Second Manga', 'manga', 'pkg.manga'),
    _favorite(5, 'Anime Two', 'bangumi', 'pkg.video'),
    _favorite(6, 'Third Manga', 'manga', 'pkg.manga'),
  ];
  return _favoriteView(
    context,
    state: FavoritePageState(
      favorites: f,
      favoriteGroups: [
        FavoriteGroup(
          name: 'Seasonal',
          date: DateTime(2026),
          favorites: [f[0], f[2], f[4]],
        ),
      ],
      filteredFavorites: f,
      selectedFavoriteGroups: const [],
      anilistByTitle: const {
        'anime two': FavoriteAnilist(
          status: 'WATCHING',
          progress: 12,
          total: 24,
          score: 85,
          unit: 'Ep',
        ),
      },
    ),
    history: [
      ..._watched(f[0], 7, 60),
      ..._watched(f[1], 24),
      ..._watched(f[3], 2, 40),
      ..._watched(f[4], 12, 25),
      ..._watched(f[5], 0, 10),
    ],
    metaData: _metaData,
  );
}
