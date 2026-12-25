// Favorite tile: progress in the top corners.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/favorite_progress_provider.dart';
import 'package:miru_alpha/provider/home/favorite_selection_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/favorite/views/favorite_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

final _fav = Favorite(
  package: 'p',
  url: 'd',
  type: 'bangumi',
  title: 'Alpha',
  date: DateTime(2026),
);
final _group = FavoriteGroup(
  name: 'Action',
  date: DateTime(2026),
  favorites: [_fav],
);

class _Favorites extends FavoritePageNotifier {
  @override
  FavoritePageState build() => FavoritePageState(
    favorites: [_fav],
    filteredFavorites: [_fav],
    favoriteGroups: [_group],
    selectedFavoriteGroups: const [],
  );
}

class _History extends HistoryPageNotifier {
  _History(this.rows);
  final List<History> rows;
  @override
  HistoryPageState build() =>
      HistoryPageState(history: rows, filteredHistory: rows);
}

/// [url] at [percent], [minute] orders them.
History _row(String url, int percent, int minute) => History(
  package: 'p',
  url: url,
  detailUrl: 'd',
  type: 'bangumi',
  episodeGroupId: 0,
  episodeId: 0,
  title: 'Alpha',
  episodeTitle: 'Episode ${url.substring(1)}',
  progress: percent,
  totalProgress: 100,
  date: DateTime(2026, 1, 1, 0, minute),
);

/// Two mirrors of four episodes; the first lists newest first.
final _detail = Detail(
  title: 'Alpha',
  package: 'p',
  detailUrl: 'd',
  episodes: [
    for (final (m, order) in [
      ('a', [4, 3, 2, 1]),
      ('b', [1, 2, 3, 4]),
    ])
      ExtensionEpisodeGroup(
        title: m,
        urls: [
          for (final i in order)
            ExtensionEpisode(name: 'Episode $i', url: '$m$i'),
        ],
      ),
  ],
);

ProviderContainer _container(List<History> rows, {bool stored = true}) {
  final c = ProviderContainer(
    overrides: [
      favoritePageProvider.overrideWith(_Favorites.new),
      historyPageProvider.overrideWith(() => _History(rows)),
      favoriteDetailProvider.overrideWith(
        (ref, key) async => stored ? _detail : null,
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  List<History> rows, {
  bool stored = true,
  double width = 400,
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = Size(width, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = _container(rows, stored: stored);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: child!,
          ),
        ),
        home: const FavoriteView(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

final _ring = find.byType(CircularProgressIndicator);
List<double?> _rings(WidgetTester t) => [
  for (final r in t.widgetList<CircularProgressIndicator>(_ring)) r.value,
];

void main() {
  setUp(() async {
    MiruSettings.seedDefaultsForTest();
    await I18nStatic.warmUp();
  });

  testWidgets('running: episode on the left, series on the right', (
    tester,
  ) async {
    // b1 = the other mirror, not counted twice
    await _pump(tester, [
      _row('a1', 100, 1),
      _row('b1', 100, 2),
      _row('a2', 50, 3),
    ]);
    expect(find.text('1/4'), findsOneWidget);
    expect(_rings(tester), [0.5]);
    final tile = tester.getRect(find.byType(ContextMenuTarget));
    expect(tester.getRect(find.text('Ep 2')).right, lessThan(tile.center.dx));
    expect(tester.getRect(find.text('1/4')).left, greaterThan(tile.center.dx));
    // same distance from both edges
    expect(tile.right - tester.getRect(find.text('1/4')).right, 14);
  });

  testWidgets('all finished: checks, no ring', (tester) async {
    await _pump(tester, [for (var i = 1; i <= 4; i++) _row('a$i', 100, i)]);
    expect(find.text('4/4'), findsOneWidget);
    expect(find.byIcon(FLucideIcons.check), findsNWidgets(2));
    expect(_ring, findsNothing);
  });

  testWidgets('no stored list: episode number, no invented total', (
    tester,
  ) async {
    await _pump(tester, [_row('a2', 50, 1)], stored: false);
    expect(find.text('Ep 2'), findsOneWidget);
    expect(_rings(tester), [0.5]);
  });

  testWidgets('never opened: type badge as before', (tester) async {
    await _pump(tester, const []);
    expect(find.text('VIDEO'), findsOneWidget);
    expect(_ring, findsNothing);
  });

  testWidgets('type glyph stays once started, goes under a type filter', (
    tester,
  ) async {
    final c = await _pump(tester, [_row('a2', 50, 1)]);
    final glyph = find.descendant(
      of: find.byType(ContextMenuTarget),
      matching: find.byIcon(extensionTypeIcon(ExtensionType.bangumi)),
    );
    // the cover fallback may draw its own, larger one
    int small() =>
        tester.widgetList<Icon>(glyph).where((i) => i.size == 12).length;
    expect(small(), 1);
    expect(
      tester.getCenter(_ring).dx,
      lessThan(
        tester
            .getCenter(
              find.byWidgetPredicate(
                (w) =>
                    w is Icon &&
                    w.size == 12 &&
                    w.icon == extensionTypeIcon(ExtensionType.bangumi),
              ),
            )
            .dx,
      ),
    );
    c.read(favoritePageProvider.notifier).setTypeFilter(ExtensionType.bangumi);
    await tester.pumpAndSettle();
    expect(find.text('Ep 2'), findsOneWidget);
    expect(small(), 0);
  });

  testWidgets('320 wide at 2× text: no overflow, also selecting', (
    tester,
  ) async {
    final c = await _pump(
      tester,
      [_row('a1', 100, 1), _row('a2', 50, 2)],
      width: 320,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    c.read(favoriteSelectionProvider.notifier).start(_fav);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
