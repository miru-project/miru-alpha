// Mobile global results: repeats, the one-row rail, by source, failures.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/global_search_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/features/search/mobile_search_results.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/search_tile.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

ExtensionMeta _meta(String package, String name, ExtensionType type) =>
    ExtensionMeta(
      name: name,
      version: '1',
      author: '',
      license: '',
      lang: 'en',
      packageName: package,
      webSite: '',
      tags: const [],
      api: '1',
      type: type,
    );

ExtensionListItem _item(String title, [String update = '']) =>
    ExtensionListItem(title: title, url: title, cover: '', update: update);

class _Search extends SearchPageNotifier {
  @override
  SearchPageState build() => SearchPageState(
    metaData: [
      _meta('ani', 'AniGoGo', ExtensionType.bangumi),
      _meta('raw', 'Rawkuma', ExtensionType.manga),
    ],
    pinnedExtensions: const {},
    existedPinnedExtensions: const {},
    query: 'frieren',
    scopeMode: SearchScopeMode.all,
  );
}

class _Favorites extends FavoritePageNotifier {
  @override
  FavoritePageState build() => FavoritePageState(
    favorites: [_favorite('ani', 'Frieren S1')],
    filteredFavorites: const [],
    favoriteGroups: const [],
    selectedFavoriteGroups: const [],
  );
}

Favorite _favorite(String package, String url) => Favorite(
  package: package,
  url: url,
  type: 'bangumi',
  title: url,
  date: DateTime(2026),
);

/// AniGoGo ignores the page number; Rawkuma has one hit and ends.
Future<List<ExtensionListItem>> _fetch(String package, int page) async =>
    switch (package) {
      'ani' => [for (var i = 1; i <= 12; i++) _item('Frieren S$i')],
      _ => page == 1 ? [_item('Sousou no Frieren')] : const [],
    };

void main() {
  setUp(() async {
    MiruSettings.seedDefaultsForTest();
    await I18nStatic.warmUp();
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    Future<List<ExtensionListItem>> Function(String, int) fetch = _fetch,
    double width = 400,
    double textScale = 1,
    bool settle = true,
  }) async {
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        searchPageProvider.overrideWith(_Search.new),
        favoritePageProvider.overrideWith(_Favorites.new),
        for (final package in ['ani', 'raw'])
          for (var page = 1; page <= 4; page++)
            fetchExtensionSearchLatestProvider(
              package,
              page,
              query: 'frieren',
            ).overrideWith((ref) => fetch(package, page)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: FThemeData(touch: true, colors: FColors.neutralLight),
              child: child!,
            ),
          ),
          home: const FScaffold(
            childPad: false,
            child: MobileSearchResultsBody(query: 'frieren'),
          ),
        ),
      ),
    );
    settle ? await tester.pumpAndSettle() : await tester.pump();
    return container;
  }

  testWidgets('a source that ignores the page number shows once and stops', (
    tester,
  ) async {
    final c = await pump(tester);
    c.read(globalSearchPagesProvider.notifier)
      ..loadMore('ani')
      ..loadMore('raw');
    await tester.pumpAndSettle();
    final aggregate = c.read(globalSearchAggregateProvider);
    expect(aggregate.entries, hasLength(13));
    expect(aggregate.sourceHasMore('ani'), isFalse);
    expect(aggregate.hasMore, isFalse);
  });

  testWidgets('one 50 high rail, then results', (tester) async {
    await pump(tester);
    expect(
      tester.getTopLeft(find.byIcon(FLucideIcons.image).first).dy,
      lessThan(150),
    );
    expect(find.text('Relevance'), findsOneWidget);
    expect(find.byType(FTabs), findsNothing);
  });

  testWidgets('a row is only as tall as its own longest title', (tester) async {
    const long = 'a title that needs three whole lines to be read';
    await pump(
      tester,
      fetch: (package, page) async => package == 'ani' && page == 1
          ? [for (var i = 0; i < 7; i++) _item(i == 4 ? long : '#$i')]
          : const [],
    );
    double top(int i) =>
        tester.getTopLeft(find.byIcon(FLucideIcons.image).at(i)).dy;
    expect(top(6) - top(3), greaterThan(top(3) - top(0) + 20));
    // short titles: the next cover follows after the 16 row gap
    final icon = tester.getRect(find.byIcon(FLucideIcons.image).at(3));
    final cover = tester.getRect(
      find
          .ancestor(
            of: find.byIcon(FLucideIcons.image).at(3),
            matching: find.byType(AspectRatio),
          )
          .first,
    );
    expect(cover.contains(icon.center), isTrue);
    expect(cover.top - tester.getRect(find.text('#0')).bottom, closeTo(16, 1));
  });

  testWidgets('source pills filter; tapping again clears', (tester) async {
    // Wide: the lazy rail keeps every pill mounted.
    await pump(tester, width: 800);
    expect(find.text('13'), findsOneWidget);
    await tester.tap(find.text('Rawkuma').first);
    await tester.pumpAndSettle();
    expect(find.text('Sousou no Frieren'), findsOneWidget);
    expect(find.text('Frieren S2'), findsNothing);
    await tester.tap(find.text('Rawkuma').first);
    await tester.pumpAndSettle();
    expect(find.text('Frieren S2'), findsOneWidget);
  });

  testWidgets('source pills: most hits first', (tester) async {
    // By name AniGoGo would lead.
    await pump(
      tester,
      width: 800,
      fetch: (package, page) async => package == 'raw'
          ? [for (var i = 0; i < 3; i++) _item('frieren raw $i')]
          : [_item('zz frieren')],
    );
    final pills = [
      for (final p in tester.widgetList<SearchPill>(find.byType(SearchPill)))
        p.label,
    ];
    expect(pills, ['Relevance', 'All', 'Rawkuma', 'AniGoGo']);
  });

  testWidgets('one source with hits: its pill alone, picked', (tester) async {
    await pump(
      tester,
      width: 800,
      fetch: (package, page) async =>
          package == 'raw' && page == 1 ? [_item('frieren')] : const [],
    );
    List<(String, int?, bool)> pills() => [
      for (final p in tester.widgetList<SearchPill>(find.byType(SearchPill)))
        (p.label, p.count, p.selected),
    ];
    const want = [('Relevance', null, false), ('Rawkuma', 1, true)];
    expect(pills(), want);
    await tester.tap(find.text('Rawkuma'));
    await tester.pumpAndSettle();
    expect(pills(), want);
    expect(find.text('frieren'), findsOneWidget);
  });

  testWidgets('still searching: "All" stays until the others answer', (
    tester,
  ) async {
    final slow = Completer<List<ExtensionListItem>>();
    await pump(
      tester,
      width: 800,
      settle: false,
      fetch: (package, page) =>
          package == 'ani' ? slow.future : _fetch(package, page),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('All'), findsOneWidget);
    slow.complete(const []);
    await tester.pumpAndSettle();
    expect(find.text('All'), findsNothing);
    expect(find.text('Rawkuma'), findsOneWidget);
  });

  testWidgets('sort sheet: icons, reorders, Latest needs dates', (
    tester,
  ) async {
    var update = '';
    Future<List<ExtensionListItem>> fetch(String package, int page) async =>
        page > 1
        ? const []
        : package == 'ani'
        ? [_item('Frieren'), _item('Sousou no Frieren', update)]
        : const [];
    final c = await pump(tester, fetch: fetch);
    Future<void> openSheet() async {
      await tester.tap(
        find.text(searchSortLabel(c.read(searchPageProvider).sort)),
      );
      await tester.pumpAndSettle();
    }

    await openSheet();
    for (final mode in SearchSortMode.values) {
      expect(find.byIcon(searchSortIcon(mode)), findsWidgets);
    }
    expect(find.text('These sources sent no dates'), findsOneWidget);
    await tester.tap(find.text('Latest Release'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(c.read(searchPageProvider).sort, SearchSortMode.relevance);
    await tester.tap(find.text('Source Priority'));
    await tester.pumpAndSettle();
    expect(c.read(searchPageProvider).sort, SearchSortMode.sourcePriority);

    update = '2 days ago';
    c.invalidate(
      fetchExtensionSearchLatestProvider('ani', 1, query: 'frieren'),
    );
    await tester.pumpAndSettle();
    await openSheet();
    await tester.tap(find.text('Latest Release'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Sousou no Frieren')).dx,
      lessThan(tester.getTopLeft(find.text('Frieren')).dx),
    );
  });

  testWidgets('saved titles carry a mark, by source and url; it follows', (
    tester,
  ) async {
    final c = await pump(
      tester,
      fetch: (package, page) async => page == 1
          // The same url elsewhere is another title.
          ? [_item('Frieren S1'), _item('Frieren $package')]
          : const [],
    );
    expect(find.byType(FavoriteMark), findsOneWidget);
    c
        .read(favoritePageProvider.notifier)
        .addFavorite(_favorite('raw', 'Frieren raw'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoriteMark), findsNWidgets(2));
  });

  testWidgets('toggle opens the shelves, and back', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('By source'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12 results'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('All results'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12 results'), findsNothing);
  });

  testWidgets('update text shows beside the source, and needs no room', (
    tester,
  ) async {
    await pump(
      tester,
      fetch: (package, page) async => page > 1
          ? const []
          : package == 'raw'
          ? [_item('frieren raw', '2024-01-15')]
          : [_item('frieren a', 'Episode 12'), _item('frieren b')],
    );
    expect(find.text('Episode 12'), findsOneWidget);
    expect(find.text('2024-01-15'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('frieren a')).dy,
      tester.getTopLeft(find.text('frieren b')).dy,
    );
  });

  testWidgets('a failed source is one line with a retry', (tester) async {
    await pump(
      tester,
      fetch: (package, page) => package == 'raw'
          ? Future.error(StateError('down'))
          : _fetch(package, page),
    );
    expect(find.textContaining('1 source failed · '), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('320 wide at 2× text: no overflow', (tester) async {
    await pump(tester, width: 320, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
