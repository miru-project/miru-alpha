// Detail page favorites: heart, the user's tags and genre chips, all on the
// one favorites store.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/home/detail_favorite_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/favorite_title.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/detail_heart_button.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/detail_my_tags.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/detail_tag_chips.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_group_sheet.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tag_chip.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tags_sheet.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

const _key = (package: 'pkg', detailUrl: 'u');

Favorite _fav(String url, {int id = 0, String package = 'pkg'}) => Favorite(
  id: id,
  package: package,
  url: url,
  type: 'manga',
  title: url,
  date: DateTime(2026),
);

FavoriteGroup _group(String name, List<Favorite> f) =>
    FavoriteGroup(name: name, date: DateTime(2026), favorites: f);

class _Store extends FavoritePageNotifier {
  _Store({this.seeded = false});

  final bool seeded;
  bool fail = false;
  Completer<void>? gate;
  final deleted = <Favorite>[];

  /// tag → ids written
  final written = <String, List<int>>{};

  @override
  FavoritePageState build() {
    final mine = _fav('u', id: 1);
    // Same URL, other source: never this title.
    final other = _fav('u', id: 2, package: 'other');
    final rows = [if (seeded) mine, other];
    return FavoritePageState(
      favorites: rows,
      filteredFavorites: rows,
      favoriteGroups: [
        _group('Watching', [if (seeded) mine]),
        _group('Elsewhere', [other]),
      ],
      selectedFavoriteGroups: const [],
    );
  }

  @override
  Future<Favorite> persistFavorite(Favorite draft) async {
    await gate?.future;
    if (fail) throw StateError('offline');
    return _fav(draft.url, id: 7);
  }

  @override
  Future<bool> deleteFavorite(Favorite favorite) async {
    deleted.add(favorite);
    return true;
  }

  @override
  Future<void> persistGroupMembers(List<FavoriteGroup> groups) async {
    if (fail) throw StateError('offline');
    for (final g in groups) {
      written[g.name] = [for (final f in g.favorites) f.id];
    }
  }

  @override
  Future<FavoriteGroup> persistNewGroup(String name) async => _group(name, []);
}

class _Detial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(selectedGroup: ValueNotifier(0));
}

final _meta = ExtensionMeta(
  name: 'Source',
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: 'pkg',
  webSite: '',
  tags: const [],
  api: 'v2',
  type: ExtensionType.manga,
);

void main() {
  late List<String> haptics;
  SearchPageParam? searched;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await I18nStatic.warmUp();
  });
  setUp(MiruSettings.seedDefaultsForTest);

  Future<(ProviderContainer, _Store)> pump(
    WidgetTester tester, {
    bool seeded = false,
    List<String> genres = const ['Action', 'Drama'],
    double width = 400,
    double textScale = 1,
  }) async {
    haptics = [];
    searched = null;
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add('${call.arguments}'.split('.').last);
        }
        return null;
      },
    );
    final store = _Store(seeded: seeded);
    final detailPr = detialProvider('u', meta: _meta);
    final c = ProviderContainer(
      overrides: [
        favoritePageProvider.overrideWith(() => store),
        detailPr.overrideWith(_Detial.new),
      ],
    );
    addTearDown(c.dispose);
    final detail = Detail(
      title: 'Show',
      detailUrl: 'u',
      package: 'pkg',
      tags: genres,
    );
    final title = FavoriteTitle(detail: detail, meta: _meta, detailUrl: 'u');
    final router = GoRouter(
      navigatorKey: RouterUtil.rootNavigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox.square(
                  dimension: 44,
                  child: DetailHeartButton(title: title),
                ),
                DetailMyTags(title: title),
                DetailTagChips(detail: detail, meta: _meta, detailPr: detailPr),
              ],
            ),
          ),
        ),
        GoRoute(
          path: '/search/single',
          builder: (_, state) {
            searched = state.extra! as SearchPageParam;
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: FThemeData(touch: true, colors: FColors.neutralLight),
              child: FToaster(child: child!),
            ),
          ),
        ),
      ),
    );
    // en.json is over 50 KB: decoded in an isolate, which needs real time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    return (c, store);
  }

  // Not settled: toasts count down.
  Future<void> run(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  DetailFavorite read(ProviderContainer c) =>
      c.read(detailFavoriteProvider(_key));
  Finder heart() => find.byType(DetailHeartButton);
  Finder pill(String label) => find.widgetWithText(SearchPill, label);
  // The user's tags: one line of names.
  Finder mine(String names) => find.descendant(
    of: find.byType(DetailMyTags),
    matching: find.text(names),
  );

  testWidgets('heart: one tap saves, no dialog, stored id kept', (
    tester,
  ) async {
    final (c, store) = await pump(tester);
    store.gate = Completer();
    await tester.tap(heart());
    await tester.pump();
    expect(read(c).favorite, isNotNull, reason: 'shown before the write');
    expect(haptics, ['selectionClick']);
    expect(find.byType(FDialog), findsNothing);
    store.gate!.complete();
    await run(tester);
    expect(read(c).favorite!.id, 7);
  });

  testWidgets('heart: a failed save is taken back', (tester) async {
    final (c, store) = await pump(tester);
    store.fail = true;
    await tester.tap(heart());
    await run(tester);
    expect(read(c).favorite, isNull);
  });

  testWidgets('heart: remove hides the tags, undo restores both', (
    tester,
  ) async {
    final (c, store) = await pump(tester, seeded: true);
    expect(mine('Watching'), findsOneWidget);
    expect(mine('Elsewhere'), findsNothing, reason: 'other source, same URL');
    await tester.tap(heart());
    await run(tester);
    expect(read(c), isA<DetailFavorite>().having((f) => f.favorite, '', null));
    expect(mine('Watching'), findsNothing);
    await tester.tap(find.text('Undo'));
    await run(tester);
    expect(read(c).favorite!.id, 1);
    expect(mine('Watching'), findsOneWidget);
    await tester.pump(kFavoriteUndoWindow);
    expect(store.deleted, isEmpty);
  });

  testWidgets('heart again inside the undo window: same row, tags kept', (
    tester,
  ) async {
    final (c, store) = await pump(tester, seeded: true);
    await tester.tap(heart());
    await run(tester);
    await tester.tap(heart());
    await run(tester);
    expect(read(c).favorite!.id, 1);
    expect(read(c).tags.single.name, 'Watching');
    await tester.pump(kFavoriteUndoWindow);
    expect(store.deleted, isEmpty);
  });

  testWidgets('removed while still saving: undo brings the stored row', (
    tester,
  ) async {
    final (c, store) = await pump(tester);
    store.gate = Completer();
    await tester.tap(heart());
    await tester.pump();
    await tester.tap(heart());
    await tester.pump();
    store.gate!.complete();
    await run(tester);
    expect(read(c).favorite, isNull);
    await tester.tap(find.text('Undo'));
    await run(tester);
    expect(read(c).favorite!.id, 7);
  });

  Finder chip(String name) => find.widgetWithText(FavoriteTagChip, name);
  TagHeld held(WidgetTester tester, String name) =>
      tester.widget<FavoriteTagChip>(chip(name)).held;

  testWidgets('tag editor: a tap saves, and favorites an unsaved title', (
    tester,
  ) async {
    final (c, store) = await pump(tester);
    await tester.tap(mine('Add tag'));
    await tester.pumpAndSettle();
    expect(read(c).favorite, isNull, reason: 'opening saves nothing');
    expect(find.text('Save'), findsNothing);
    haptics.clear();
    // Quicker than the first write: neither may be lost.
    await tester.tap(chip('Watching'));
    await tester.tap(chip('Elsewhere'));
    await tester.pump();
    expect(held(tester, 'Watching'), TagHeld.all, reason: 'before the write');
    expect(haptics, ['selectionClick', 'selectionClick']);
    await run(tester);
    expect(store.written, {
      'Watching': [7],
      'Elsewhere': [2, 7],
    });
    expect([for (final t in read(c).tags) t.name], ['Watching', 'Elsewhere']);

    await tester.tap(chip('Elsewhere'));
    await run(tester);
    expect(store.written['Elsewhere'], [2]);
    expect(held(tester, 'Elsewhere'), TagHeld.none);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(mine('Watching'), findsOneWidget);
  });

  testWidgets('tag editor: a failed write puts the chip back', (tester) async {
    final (_, store) = await pump(tester, seeded: true);
    await tester.tap(find.byType(DetailMyTags));
    await tester.pumpAndSettle();
    store.fail = true;
    await tester.tap(chip('Watching'));
    await run(tester);
    expect(held(tester, 'Watching'), TagHeld.all);
    // and the next edit isn't stuck behind it
    store.fail = false;
    await tester.tap(chip('Watching'));
    await run(tester);
    expect(held(tester, 'Watching'), TagHeld.none);
  });

  testWidgets('manage tags: no filter controls, a tap picks nothing', (
    tester,
  ) async {
    final (c, _) = await pump(tester, seeded: true);
    await tester.tap(find.byType(DetailMyTags));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage tags'));
    await tester.pumpAndSettle();
    final manager = find.byType(FavoriteGroupSheet);
    expect(manager, findsOneWidget);
    expect(find.text('Match'), findsNothing);
    await tester.tap(
      find.descendant(of: manager, matching: find.text('Watching')),
    );
    await tester.pumpAndSettle();
    expect(c.read(favoritePageProvider).selectedFavoriteGroups, isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(manager, findsNothing, reason: 'one back closes it');
    expect(find.byType(FavoriteTagsSheet), findsOneWidget);
  });

  testWidgets('genre: becomes my tag and back, marked meanwhile', (
    tester,
  ) async {
    final (c, store) = await pump(tester);
    await tester.tap(pill('Action'));
    await tester.pumpAndSettle();
    expect(haptics, ['mediumImpact']);
    await tester.tap(find.text('Add to my tags'));
    await run(tester);
    expect(store.written['Action'], [7]);
    expect(read(c).tags.single.name, 'Action');
    expect(mine('Action'), findsOneWidget);
    expect(find.byIcon(FLucideIcons.tag), findsNWidgets(2));

    await tester.tap(pill('Action'));
    await run(tester);
    await tester.tap(find.text('Remove from my tags'));
    await run(tester);
    expect(store.written['Action'], isEmpty);
    expect(read(c).favorite, isNotNull, reason: 'only the tag goes');
    expect(mine('Add tag'), findsOneWidget);
  });

  testWidgets('genre: search opens the source with it', (tester) async {
    await pump(tester);
    await tester.longPress(pill('Drama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search Source'));
    await tester.pumpAndSettle();
    expect((searched!.query, searched!.meta.packageName), ('Drama', 'pkg'));
  });

  testWidgets('many genres fold; 320 wide at 2× text fits', (tester) async {
    await pump(
      tester,
      seeded: true,
      width: 320,
      textScale: 2,
      genres: [for (var i = 1; i <= 12; i++) 'G$i'],
    );
    expect(pill('G8'), findsOneWidget);
    expect(pill('G9'), findsNothing);
    await tester.tap(pill('+4'));
    await tester.pumpAndSettle();
    expect(pill('G12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
