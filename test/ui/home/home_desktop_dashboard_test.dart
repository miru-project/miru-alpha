import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/home_banner_model.dart';
import 'package:miru_alpha/model/home_trending_model.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/provider/home/home_stage_provider.dart';
import 'package:miru_alpha/provider/home/home_trending_provider.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_view.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_dashboard.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_shelf.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

/// Desktop home: resume first, then favorites, then trending; every press
/// lands on its destination.

/// SHOT_DIR writes PNGs; SHOT_COVERS (a .cbz of images) fills the covers.
final _shots = Platform.environment['SHOT_DIR'];
final _covers = Platform.environment['SHOT_COVERS'];
String? _cover(int i) => _covers == null ? null : 'local:$_covers:${i % 6}';

final _now = DateTime(2026, 12, 20);

History _h(int i, String title, {int at = 40, String type = 'bangumi'}) =>
    History(
      package: 'pkg',
      url: 'ep-$title',
      detailUrl: 'detail-$title',
      cover: _cover(i),
      type: type,
      episodeGroupId: 0,
      episodeId: 2,
      title: title,
      episodeTitle: 'Episode 3',
      progress: at * 14,
      totalProgress: 1400,
      date: _now.subtract(Duration(hours: i)),
    );

Favorite _f(int i, String title, {String type = 'bangumi'}) => Favorite(
  package: 'pkg',
  url: 'fav-$title',
  type: type,
  title: title,
  cover: _cover(i + 2),
  date: _now,
);

final _history = [
  _h(0, 'Just Finished', at: 100),
  _h(1, 'Frieren: Beyond Journey’s End'),
  _h(2, 'Dungeon Meshi', at: 70),
  _h(3, 'Berserk', at: 25, type: 'manga'),
  _h(4, 'A very long title that cannot possibly fit on a single tile line'),
];

final _favorites = [
  for (var i = 0; i < 20; i++)
    _f(i, 'Favorite $i', type: i.isEven ? 'bangumi' : 'manga'),
];

Detail _detail(String url) => Detail(
  title: url,
  detailUrl: url,
  package: 'pkg',
  tags: const ['Adventure', 'Fantasy'],
  desc:
      'Synopsis of $url. ${'After the long journey the party returns. ' * 12}',
  episodes: [
    ExtensionEpisodeGroup(
      title: 'S1',
      urls: [
        for (var i = 1; i <= 12; i++)
          ExtensionEpisode(
            name: 'Episode $i',
            url: i == 3 ? url.replaceFirst('detail', 'ep') : '$url-$i',
          ),
      ],
    ),
  ],
);

class _History extends HistoryPageNotifier {
  _History(this.rows, this.isLoading);
  final List<History> rows;
  final bool isLoading;
  @override
  HistoryPageState build() =>
      HistoryPageState(history: rows, filteredHistory: [], loading: isLoading);

  // no backend: state only
  @override
  void deleteHistorySeries(History history) => state = state.copyWith(
    history: [
      for (final h in state.history)
        if (historySeriesKey(h) != historySeriesKey(history)) h,
    ],
  );

  @override
  Future<void> addHistory(History history) async =>
      state = state.copyWith(history: [history, ...state.history]);
}

class _Favorites extends FavoritePageNotifier {
  _Favorites(this.items, this.isLoading);
  final List<Favorite> items;
  final bool isLoading;
  @override
  FavoritePageState build() => FavoritePageState(
    favorites: items,
    filteredFavorites: items,
    favoriteGroups: [
      if (items.isNotEmpty)
        FavoriteGroup(
          name: 'Weekly',
          date: _now,
          favorites: items.sublist(0, 3),
        ),
    ],
    selectedFavoriteGroups: const [],
    loading: isLoading,
  );
}

class _Extensions extends ExtensionPageNotifier {
  @override
  ExtensionPageModel build() => ExtensionPageModel(
    fetchedRepo: const [],
    extensionList: const [],
    installedPackages: const ['pkg'],
    metaData: [
      ExtensionMeta(
        name: 'Miruro',
        version: '1',
        author: '',
        license: '',
        lang: 'en',
        packageName: 'pkg',
        webSite: '',
        tags: const [],
        api: '2',
        type: ExtensionType.bangumi,
      ),
    ],
    sourceIndex: 0,
  );
}

class _Trending extends HomeTrending {
  @override
  Future<List<HomeTrendingItem>> build() async => [
    for (var i = 0; i < 14; i++)
      HomeTrendingItem(
        id: '$i',
        title: 'Trending $i',
        cover: _cover(i + 1),
        score: 8.1,
        format: i.isEven ? HomeBannerFormat.anime : HomeBannerFormat.manga,
      ),
  ];

  @override
  Future<List<HomeTrendingItem>> ofType(ExtensionType type) async => [
    for (var i = 0; i < 14; i++)
      HomeTrendingItem(
        id: 'top$i',
        title: 'Top ${type.name} $i',
        format: HomeBannerFormat.manga,
      ),
  ];
}

final _boundary = GlobalKey();

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<History>? history,
  List<Favorite>? favorites,
  bool loading = false,
  Size size = const Size(1036, 756),
  bool dark = false,
  double textScale = 1,
  bool toasts = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Widget probe(String name, Object? extra) => Text('$name:$extra');
  final router = GoRouter(
    // toasts need the app's root key, which needs the real i18n delegate
    navigatorKey: toasts ? RouterUtil.rootNavigatorKey : null,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeDesktopDashboard()),
      GoRoute(
        path: '/search',
        builder: (_, s) => probe('search', s.extra),
        routes: [
          GoRoute(
            path: 'single/detail',
            builder: (_, s) => probe('detail', (s.extra! as DetailParam).url),
          ),
        ],
      ),
      GoRoute(
        path: '/home/:page',
        builder: (_, s) => probe('page', s.pathParameters['page']),
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      historyPageProvider.overrideWith(
        () => _History(history ?? _history, loading),
      ),
      favoritePageProvider.overrideWith(
        () => _Favorites(favorites ?? _favorites, loading),
      ),
      extensionPageProvider.overrideWith(_Extensions.new),
      homeTrendingProvider.overrideWith(_Trending.new),
      homeStageDetailProvider.overrideWith(
        (_, key) async => _detail(key.detailUrl),
      ),
    ],
  );
  addTearDown(container.dispose);
  final theme = dark
      ? FThemeData(touch: false, colors: FColors.neutralDark)
      : ThemeUtils.resolveTheme('zinc', 'none').desktop;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: _boundary,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          localizationsDelegates: [
            if (toasts) I18nUtils.flutterI18nDelegate,
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: theme,
              child: FToaster(
                child: Material(color: theme.colors.background, child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (toasts) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
  }
  await _settle(tester);
  return container;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    if (_covers != null) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
    }
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  if (_shots == null) return;
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shots/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

const _linux = TargetPlatformVariant({TargetPlatform.linux});

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
    if (_shots == null) return;
    final manifest = await rootBundle.loadString('FontManifest.json');
    for (final m in RegExp(
      r'"family":"([^"]+)","fonts":\[(.*?)\]\}',
    ).allMatches(manifest)) {
      final loader = FontLoader(m[1]!);
      for (final a in RegExp(r'"asset":"([^"]+)"').allMatches(m[2]!)) {
        loader.addFont(rootBundle.load(Uri.decodeFull(a[1]!)));
      }
      await loader.load();
    }
  });
  setUp(MiruSettings.seedDefaultsForTest);

  /// The stage's large title (the queue repeats it small).
  Finder staged(String title) => find.byWidgetPredicate(
    (w) =>
        w is Text &&
        (w.data ?? '').startsWith(title) &&
        (w.style?.fontSize ?? 0) > 20,
  );

  testWidgets('unfinished title is staged; two sections fit the window', (
    tester,
  ) async {
    await _pump(tester);
    await _shot(tester, 'home');
    expect(staged('Frieren'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget, reason: 'one primary');
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Next: Episode 4'), findsOneWidget);
    // text column hangs between the cover's edges
    final cover = tester.getRect(find.bySemanticsLabel('Details').first);
    expect(
      tester.getTopLeft(staged('Frieren')).dy,
      moreOrLessEquals(cover.top, epsilon: 1),
    );
    final resume = find.ancestor(
      of: find.text('Resume'),
      matching: find.byType(FButton),
    );
    expect(
      tester.getBottomLeft(resume).dy,
      moreOrLessEquals(cover.bottom, epsilon: 1),
    );
    expect(find.text('Episode 3  ·  25% read'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.byType(FavoriteDesktopTile).first).dy,
      lessThanOrEqualTo(756),
    );
    expect(tester.takeException(), isNull);
  }, variant: _linux);

  testWidgets('pointing at a queue row stages it, leaving keeps it', (
    tester,
  ) async {
    await _pump(tester);
    final resume = tester.getTopLeft(find.text('Resume'));
    final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    // crossing a row quickly changes nothing
    await mouse.moveTo(tester.getCenter(find.text('Dungeon Meshi')));
    await tester.pump(const Duration(milliseconds: 30));
    await mouse.moveTo(Offset.zero);
    await _settle(tester);
    expect(staged('Dungeon Meshi'), findsNothing);

    await mouse.moveTo(tester.getCenter(find.text('Dungeon Meshi')));
    await _settle(tester);
    expect(staged('Dungeon Meshi'), findsOneWidget);
    await _shot(tester, 'hover');
    await mouse.moveTo(resume);
    await _settle(tester);
    expect(staged('Dungeon Meshi'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Resume')), resume, reason: 'no jump');
  }, variant: _linux);

  testWidgets('keyboard focus stages a row', (tester) async {
    await _pump(tester);
    for (var i = 0; i < 12 && staged('Berserk').evaluate().isEmpty; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await _settle(tester);
    }
    expect(staged('Berserk'), findsOneWidget);
  }, variant: _linux);

  testWidgets('every press reaches its destination', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Details'));
    await _settle(tester);
    expect(
      find.text('detail:detail-Frieren: Beyond Journey’s End'),
      findsOneWidget,
    );

    await _pump(tester, history: const []);
    expect(find.text('Continue'), findsNothing);
    await tester.tap(find.byType(FavoriteDesktopTile).first);
    await _settle(tester);
    expect(find.text('detail:fav-Favorite 0'), findsOneWidget);

    await _pump(tester, history: const [], favorites: const []);
    await _shot(tester, 'empty');
    await tester.tap(find.byType(DesktopResultCard).first);
    await _settle(tester);
    expect(find.text('search:Trending 0'), findsOneWidget);
  }, variant: _linux);

  testWidgets('a finished title offers the next episode', (tester) async {
    await _pump(tester, history: [_history.first]);
    await _shot(tester, 'single');
    expect(find.text('Next: Episode 4'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
  }, variant: _linux);

  testWidgets('shelf arrows page the row and stop at its ends', (tester) async {
    await _pump(tester);
    Finder arrow(IconData icon) => find.ancestor(
      of: find.byIcon(icon).first,
      matching: find.byType(FButton),
    );
    bool enabled(IconData i) =>
        tester.widget<FButton>(arrow(i).first).onPress != null;
    // the History / View all links carry a chevron too: scope by label
    final next = find.bySemanticsLabel('Next').first;
    final prev = find.bySemanticsLabel('Previous').first;
    expect(find.text('Favorite 0'), findsWidgets);
    expect(enabled(FLucideIcons.chevronLeft), isFalse);
    for (var i = 0; i < 6; i++) {
      await tester.tap(next, warnIfMissed: false);
      await _settle(tester);
    }
    await _shot(tester, 'paged');
    expect(find.text('Favorite 19'), findsWidgets);
    await tester.tap(prev);
    await _settle(tester);
    expect(enabled(FLucideIcons.chevronLeft), isTrue);
  }, variant: _linux);

  testWidgets('remove takes the title out; undo puts it back', (tester) async {
    await _pump(tester, toasts: true);
    final frieren = find.text('Frieren: Beyond Journey’s End');
    await tester.tap(find.byIcon(FLucideIcons.ellipsis).first);
    await _settle(tester);
    await tester.tap(find.text('Remove from Continue'));
    await _settle(tester);
    expect(frieren, findsNothing);
    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(frieren, findsNWidgets(2), reason: 'stage + queue');
    await tester.pump(const Duration(seconds: 6));
  }, variant: _linux);

  testWidgets('media type filters the whole page', (tester) async {
    final c = await _pump(tester);
    void pick(ExtensionType t) =>
        c.read(homeDashboardProvider.notifier).setType(t);

    pick(ExtensionType.manga);
    await tester.pump(); // one frame: no waiting on the network
    expect(staged('Berserk'), findsOneWidget);
    expect(find.text('Dungeon Meshi'), findsNothing);
    expect(find.text('Favorite 0'), findsNothing);
    expect(find.text('Favorite 1'), findsWidgets);
    await _settle(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await _settle(tester);
    expect(find.text('Top manga 0'), findsWidgets, reason: 'own ranking');

    pick(ExtensionType.fikushon);
    await _settle(tester);
    await _shot(tester, 'novel');
    expect(find.text('Nothing in Novel yet'), findsOneWidget);
    expect(find.byType(HomeDesktopShelf), findsNothing);
    await tester.tap(find.text('Show all types'));
    await _settle(tester);
    expect(find.text('Dungeon Meshi'), findsWidgets);
  }, variant: _linux);

  testWidgets('loading shows skeletons, not empty states', (tester) async {
    await _pump(tester, history: const [], favorites: const [], loading: true);
    await _shot(tester, 'loading');
    expect(find.text('Browse Extensions'), findsNothing);
    expect(find.byType(SearchSkeletonPulse), findsNWidgets(2));
  }, variant: _linux);

  for (final (name, size, scale) in [
    ('narrow', const Size(740, 700), 1.0),
    ('wide', const Size(1900, 1000), 1.0),
    ('large_text', const Size(900, 900), 1.5),
  ]) {
    testWidgets('no overflow: $name', (tester) async {
      await _pump(tester, size: size, textScale: scale, dark: true);
      await _shot(tester, name);
      // the primary label is never cut
      final label = tester.renderObject<RenderParagraph>(find.text('Resume'));
      expect(label.didExceedMaxLines, isFalse);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -900));
      await _settle(tester);
      await _shot(tester, '${name}_end');
      expect(tester.takeException(), isNull);
    }, variant: _linux);
  }
}
