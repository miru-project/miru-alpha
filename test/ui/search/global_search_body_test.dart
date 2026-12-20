import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart' show ExtensionType;
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_search_overlay.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

ExtensionMeta _meta(String pkg, String name, [ExtensionType? type]) =>
    ExtensionMeta(
      name: name,
      version: '1.0.0',
      author: '',
      license: '',
      lang: 'en',
      packageName: pkg,
      webSite: '',
      tags: const [],
      api: '1',
      type: type ?? ExtensionType.manga,
    );

History _h(
  String title, {
  String pkg = 'raw',
  String ep = 'Ep 3',
  int day = 1,
}) => History(
  package: pkg,
  url: '$title/ep',
  detailUrl: '/$title',
  type: 'manga',
  episodeGroupId: 0,
  episodeId: 0,
  title: title,
  episodeTitle: ep,
  progress: 0,
  totalProgress: 0,
  date: DateTime(2026, 1, day),
);

Favorite _f(String title, {String pkg = 'raw'}) => Favorite(
  package: pkg,
  url: '/$title',
  type: 'manga',
  title: title,
  date: DateTime(2026),
);

class _Calls {
  final submitted = <String>[];
  final watched = <String>[];
  final favorites = <String>[];
  final removed = <String>[];
  final opened = <(String, String)>[];
  var cleared = 0;
  var browsed = 0;
  var allTypes = 0;
}

Future<(TextEditingController, _Calls)> _pump(
  WidgetTester tester, {
  List<String> history = const [],
  List<ExtensionMeta> sources = const [],
  Map<String, ExtensionMeta> installed = const {},
  List<History> watched = const [],
  List<Favorite> favorites = const [],
  bool hasSources = true,
  bool typeFiltered = false,
  String? typeLabel,
}) async {
  final controller = TextEditingController();
  addTearDown(controller.dispose);
  final calls = _Calls();
  await tester.pumpWidget(
    FTheme(
      data: ThemeUtils.resolveDarkTheme('zinc', 'none').desktop,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 728,
              child: GlobalSearchBody(
                controller: controller,
                history: history,
                sources: sources,
                resolvePackage: (p) => installed[p],
                onSubmit: calls.submitted.add,
                onOpenSource: (m, q) => calls.opened.add((m.packageName, q)),
                onRemoveRecent: calls.removed.add,
                onClearRecent: () => calls.cleared++,
                watched: watched,
                favorites: favorites,
                onOpenWatched: (h) => calls.watched.add(h.title),
                onOpenFavorite: (f) => calls.favorites.add(f.title),
                hasSources: hasSources,
                typeFiltered: typeFiltered,
                typeLabel: typeLabel,
                onBrowseExtensions: () => calls.browsed++,
                onShowAllTypes: () => calls.allTypes++,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (controller, calls);
}

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
  });

  testWidgets('no extensions: says so and links to the Extension page', (
    tester,
  ) async {
    final (_, calls) = await _pump(
      tester,
      hasSources: false,
      history: ['one piece'],
    );
    expect(find.text('search.no_sources_title'.i18n), findsOneWidget);
    // Nothing else competes with the fix.
    expect(find.text('one piece'), findsNothing);
    expect(find.text('search.show_all_types'.i18n), findsNothing);
    await tester.tap(find.text('search.no_sources_action'.i18n));
    await tester.pumpAndSettle();
    expect(calls.browsed, 1);
  });

  testWidgets('none of the selected type: names it, offers all types', (
    tester,
  ) async {
    final (_, calls) = await _pump(
      tester,
      hasSources: false,
      typeFiltered: true,
      typeLabel: 'Novel',
    );
    expect(
      find.text(
        'search.no_type_sources_title'.i18n.replaceAll('{type}', 'Novel'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('search.show_all_types'.i18n));
    await tester.pumpAndSettle();
    expect(calls.allTypes, 1);
  });

  testWidgets('sources but nothing recent: no empty state', (tester) async {
    await _pump(tester, sources: [_meta('raw', 'Rawkuma')]);
    expect(find.text('search.no_sources_title'.i18n), findsNothing);
    expect(find.text('Rawkuma'), findsOneWidget);
  });

  testWidgets('recent searches: capped, tap submits, Clear clears', (
    tester,
  ) async {
    final (_, calls) = await _pump(
      tester,
      history: [for (var i = 0; i < 9; i++) 'query $i'],
    );
    expect(find.text('query 0'), findsOneWidget);
    expect(
      find.text('query ${GlobalSearchBody.maxRecent - 1}'),
      findsOneWidget,
    );
    expect(find.text('query ${GlobalSearchBody.maxRecent}'), findsNothing);

    await tester.tap(find.text('query 2'));

    await tester.pumpAndSettle();
    expect(calls.submitted, ['query 2']);

    await tester.tap(find.text('extension.clear'.i18n));

    await tester.pumpAndSettle();
    expect(calls.cleared, 1);
  });

  testWidgets('remove appears on hover in a reserved slot', (tester) async {
    final (_, calls) = await _pump(tester, history: ['solo leveling']);
    final remove = find.byIcon(FLucideIcons.x);
    expect(remove, findsNothing);
    final before = tester.getTopLeft(find.text('solo leveling'));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('solo leveling')));
    await tester.pumpAndSettle();
    expect(remove, findsOneWidget);
    expect(tester.getTopLeft(find.text('solo leveling')), before);

    await tester.tap(remove);

    await tester.pumpAndSettle();
    expect(calls.removed, ['solo leveling']);
    expect(calls.submitted, isEmpty);
  });

  testWidgets('typing narrows recents and retitles both sections', (
    tester,
  ) async {
    final (controller, _) = await _pump(
      tester,
      history: ['solo leveling', 'one piece', 'Solo'],
      sources: [_meta('raw', 'Rawkuma')],
    );
    expect(find.text('search.sources_jump'.i18n), findsOneWidget);

    controller.text = 'solo';
    await tester.pumpAndSettle();
    // Contains-match, case-insensitive; the exact repeat is Enter's job.
    expect(find.text('one piece'), findsNothing);
    expect(find.text('Solo'), findsNothing);
    expect(find.text('solo leveling', findRichText: true), findsOneWidget);
    expect(find.text('search.recent_matching'.i18n), findsOneWidget);
    expect(
      find.text('search.sources_search_in'.i18n.replaceAll('{query}', 'solo')),
      findsOneWidget,
    );
    // No Clear while narrowed: it would wipe more than is shown.
    expect(find.text('extension.clear'.i18n), findsNothing);
  });

  testWidgets('a source opens with the typed text', (tester) async {
    final (controller, calls) = await _pump(
      tester,
      sources: [
        _meta('raw', 'Rawkuma'),
        _meta('ani', 'AniGoGo', ExtensionType.bangumi),
      ],
    );
    expect(find.text('media.bangumi'.i18n), findsOneWidget);

    await tester.tap(find.text('Rawkuma'));

    await tester.pumpAndSettle();
    controller.text = '  frieren ';
    await tester.pumpAndSettle();
    await tester.tap(find.text('AniGoGo'));
    await tester.pumpAndSettle();
    expect(calls.opened, [('raw', ''), ('ani', 'frieren')]);
  });

  testWidgets('legacy pkg: entries show the source, never the raw key', (
    tester,
  ) async {
    await _pump(
      tester,
      history: ['pkg:raw ', 'pkg:gone '],
      installed: {'raw': _meta('raw', 'Rawkuma')},
    );
    expect(find.text('Rawkuma'), findsOneWidget);
    expect(find.textContaining('pkg:raw'), findsNothing);
  });

  group('matchLibrary', () {
    List<String> m(List<String> titles, String q) =>
        matchLibrary(titles, q, title: (t) => t);

    test('prefix, then word start, then anywhere; order kept per tier', () {
      expect(
        m([
          'Reincarnated Solo',
          'Isolove',
          'Solo Leveling',
          'Solo Camp',
        ], 'solo'),
        ['Solo Leveling', 'Solo Camp', 'Reincarnated Solo', 'Isolove'],
      );
    });

    test('no needle, no matches', () {
      expect(m(['a'], ''), isEmpty);
      expect(m(['abc'], 'x'), isEmpty);
    });
  });

  testWidgets('library sections appear only while typing', (tester) async {
    final (controller, _) = await _pump(
      tester,
      sources: [_meta('raw', 'Rawkuma')],
      installed: {'raw': _meta('raw', 'Rawkuma')},
      watched: [_h('Solo Leveling')],
      favorites: [_f('Solo Camping')],
    );
    expect(find.text('search.library_history'.i18n), findsNothing);
    expect(find.text('search.library_favorites'.i18n), findsNothing);

    controller.text = 'solo';
    await tester.pumpAndSettle();
    // Below the sources, history before favorites.
    final y = [
      for (final k in [
        'search.sources_search_in',
        'search.library_history',
        'search.library_favorites',
      ])
        tester
            .getTopLeft(find.textContaining(k.i18n.split('{').first.trim()))
            .dy,
    ];
    expect(y, orderedEquals([...y]..sort()));
    expect(
      find.text(
        'Rawkuma · ${'search.resume_at'.i18n.replaceAll('{episode}', 'Ep 3')}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a few matches, not all: capped with "N of M"', (tester) async {
    final (controller, _) = await _pump(
      tester,
      watched: [for (var i = 0; i < 7; i++) _h('Hero $i', day: 7 - i)],
    );
    controller.text = 'hero';
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().startsWith('Hero '),
      ),
      findsNWidgets(GlobalSearchBody.maxLibrary),
    );
    expect(
      find.text(
        'search.matches_of'.i18n
            .replaceAll('{shown}', '${GlobalSearchBody.maxLibrary}')
            .replaceAll('{total}', '7'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a library title opens it', (tester) async {
    final (controller, calls) = await _pump(
      tester,
      watched: [_h('Frieren')],
      favorites: [_f('Frieren Extras')],
    );
    controller.text = 'frie';
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frieren', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frieren Extras', findRichText: true));
    await tester.pumpAndSettle();
    expect(calls.watched, ['Frieren']);
    expect(calls.favorites, ['Frieren Extras']);
  });

  group('sourceInScope', () {
    final manga = _meta('raw', 'Rawkuma');
    final anime = _meta('ani', 'AniGoGo', ExtensionType.bangumi);
    SearchPageState st({
      Set<ExtensionType>? types,
      Set<String> hidden = const {},
    }) => SearchPageState(
      metaData: [manga, anime],
      pinnedExtensions: const {},
      query: '',
      existedPinnedExtensions: const {},
      contentTypes: types,
      hiddenExtensions: hidden,
    );

    test('All keeps every type', () {
      final s = st();
      expect([manga, anime].where((m) => sourceInScope(s, m)), [manga, anime]);
    });

    test('a selected type keeps only its sources', () {
      final s = st(types: {ExtensionType.bangumi});
      expect([manga, anime].where((m) => sourceInScope(s, m)), [anime]);
    });

    test('hidden sources never show', () {
      final s = st(hidden: {'ani'});
      expect([manga, anime].where((m) => sourceInScope(s, m)), [manga]);
    });
  });
}
