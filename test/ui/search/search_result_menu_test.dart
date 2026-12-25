// Mobile single-source results: long-press menu.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tags_sheet.dart';
import 'package:miru_alpha/ui/features/search/widget/search_grid_view.dart';
import 'package:miru_alpha/ui/features/search/widget/search_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class _Store extends FavoritePageNotifier {
  _Store(this.saved, {this.fail = false});

  final bool fail;

  final List<Favorite> saved;

  @override
  FavoritePageState build() => FavoritePageState(
    favorites: saved,
    filteredFavorites: saved,
    favoriteGroups: const [],
    selectedFavoriteGroups: const [],
  );

  @override
  Future<Favorite> persistFavorite(Favorite draft) async =>
      fail ? throw StateError('offline') : draft;

  @override
  Future<bool> deleteFavorite(Favorite favorite) async => true;
}

final _meta = ExtensionMeta(
  name: 'Src',
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: 'pkg',
  webSite: '',
  tags: const [],
  api: '1',
  type: ExtensionType.manga,
);

void main() {
  String? searched;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await I18nStatic.warmUp();
  });
  setUp(MiruSettings.seedDefaultsForTest);

  Future<void> run(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<ProviderContainer> openMenu(
    WidgetTester tester, {
    bool saved = false,
    bool fail = false,
  }) async {
    searched = null;
    tester.view
      ..physicalSize = const Size(412, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        favoritePageProvider.overrideWith(
          () => _Store([
            if (saved)
              Favorite(
                id: 1,
                package: 'pkg',
                url: 'u0',
                type: 'manga',
                title: 'T0',
                date: DateTime(2026),
              ),
          ], fail: fail),
        ),
        fetchExtensionSearchLatestProvider(
          'pkg',
          2,
          query: '',
        ).overrideWith((ref) async => []),
      ],
    );
    addTearDown(c.dispose);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final items = [
      for (var i = 0; i < 4; i++)
        ExtensionListItem(title: 'T$i', url: 'u$i', cover: ''),
    ];
    final router = GoRouter(
      navigatorKey: RouterUtil.rootNavigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => LayoutBuilder(
            builder: (context, cons) => SearchGridView(
              scrollController: scroll,
              cons: cons,
              meta: _meta,
              res: items,
            ),
          ),
        ),
        GoRoute(
          path: '/search/input',
          builder: (_, state) {
            searched = state.extra as String?;
            return const SizedBox.shrink();
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: [
            I18nUtils.flutterI18nDelegate,
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          builder: (context, child) => FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: FToaster(child: child!),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await run(tester);
    await tester.longPress(find.byType(SearchTile).first);
    await run(tester);
    return c;
  }

  testWidgets('add to favorites marks the tile', (tester) async {
    final c = await openMenu(tester);
    expect(find.text('common.remove_favorite'.i18n), findsNothing);
    await tester.tap(find.text('media.add_to_favorites'.i18n));
    await run(tester);
    final f = c.read(favoritePageProvider).favorites.single;
    expect((f.package, f.url, f.title, f.type), ('pkg', 'u0', 'T0', 'manga'));
    expect(find.byType(FavoriteMark), findsOneWidget);
    expect(find.text('favorite.added'.i18n), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('failed add: says so, no mark', (tester) async {
    await openMenu(tester, fail: true);
    await tester.tap(find.text('media.add_to_favorites'.i18n));
    await run(tester);
    expect(find.text('favorite.add_failed'.i18n), findsOneWidget);
    expect(find.text('favorite.added'.i18n), findsNothing);
    expect(find.byType(FavoriteMark), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('saved title: remove, then undo', (tester) async {
    final c = await openMenu(tester, saved: true);
    expect(find.text('media.add_to_favorites'.i18n), findsNothing);
    await tester.tap(find.text('common.remove_favorite'.i18n));
    await run(tester);
    expect(c.read(favoritePageProvider).favorites, isEmpty);
    await tester.tap(find.text('common.undo'.i18n));
    await run(tester);
    expect(c.read(favoritePageProvider).favorites, hasLength(1));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('tags opens the tag sheet', (tester) async {
    await openMenu(tester);
    await tester.tap(find.text('favorite.tags'.i18n));
    await run(tester);
    expect(find.byType(FavoriteTagsSheet), findsOneWidget);
  });

  testWidgets('search all sources carries the title', (tester) async {
    await openMenu(tester);
    await tester.tap(find.text('search.search_all_hint'.i18n));
    await run(tester);
    expect(searched, 'T0');
  });
}
