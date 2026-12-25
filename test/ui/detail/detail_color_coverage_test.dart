// How much of the mobile detail page is painted in the primary colour.
//
// Primary is swapped for a magenta that reads on both pages (so primaryInk
// leaves it alone); all else is grey: a pixel's magenta is its share of primary. Set
// DETAIL_SHOTS=<dir> to also write the page in real themes beside its mask.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/detail_my_tags.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

import '../tracking/tracking_fakes.dart';

final _shots = Platform.environment['DETAIL_SHOTS'];
const _size = Size(392, 854);
const _url = 'u';
final _page = GlobalKey();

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
  type: ExtensionType.bangumi,
);

const _names = [
  'Romance Dawn',
  'Enter the Great Swordsman! Pirate Hunter Roronoa Zoro!',
  'Morgan versus Luffy',
  "Luffy's Past",
  'A Terrifying Mysterious Power!',
  'Desperate Situation!',
  'Sozetsu Ketto!',
  'Who is the Winner?',
  'The Honorable Liar?',
  'The Weirdest Guy Ever!',
  'Expose the Plot!',
  'Clash with the Black Cat Pirates!',
];

final _detail = Detail(
  title: 'One Piece',
  detailUrl: _url,
  package: 'pkg',
  desc:
      'Gold Roger was known as the Pirate King, the strongest and most '
      'infamous being to have sailed the Grand Line. His last words before '
      'his death revealed the greatest treasure in the world, One Piece.',
  tags: const [
    'Action',
    'Adventure',
    'Fantasy',
    'Shounen',
    'Pirates',
    'Super Power',
  ],
  episodes: [
    ExtensionEpisodeGroup(
      title: 'S1',
      urls: [
        for (final (i, n) in _names.indexed)
          ExtensionEpisode(name: 'Episode ${i + 1} - $n', url: 'ep$i'),
      ],
    ),
  ],
);

class _Detial extends Detial {
  _Detial(this.watched);
  final int watched;

  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier(0),
        status: DetialStatus.ready,
        detailInfo: null,
        historyList: [
          for (var i = 0; i <= watched; i++)
            History(
              package: 'pkg',
              url: 'ep$i',
              detailUrl: _url,
              type: 'bangumi',
              episodeGroupId: 0,
              episodeId: i,
              title: 'One Piece',
              episodeTitle: _names[i],
              progress: i < watched ? 1440 : 700,
              totalProgress: 1440,
              date: DateTime(2026),
            ),
        ],
      );

  @override
  Future<void> fetchTMDBDetail(String title, String mediaType) async {}
}

class _Favorites extends FavoritePageNotifier {
  @override
  FavoritePageState build() {
    final f = Favorite(
      id: 1,
      package: 'pkg',
      url: _url,
      type: 'bangumi',
      title: 'One Piece',
      date: DateTime(2026),
    );
    FavoriteGroup tag(String name, [List<Favorite> of = const []]) =>
        FavoriteGroup(name: name, date: DateTime(2026), favorites: of);
    return FavoritePageState(
      favorites: [f],
      filteredFavorites: [f],
      favoriteGroups: [
        tag('Watching', [f]),
        tag('Action', [f]),
        tag('Later'),
      ],
      selectedFavoriteGroups: const [],
    );
  }
}

class _Downloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

class _App extends ApplicationController {
  _App(this.theme);
  final FThemeData theme;

  @override
  ApplicationState build() => ApplicationState(
    themeText: 'light',
    baseColor: 'zinc',
    primaryColor: 'none',
    themeData: theme,
    themeMode: ThemeMode.light,
    language: 'en',
  );
}

int _mark(bool light) => light ? 0xB0 : 0xFF;

FThemeData _theme({required bool light, String accent = 'none', bool? mark}) {
  final colors = ThemeUtils.composeColors('zinc', accent, light);
  return FThemeData(
    touch: true,
    colors: mark ?? false
        ? colors.copyWith(
            primary: Color.fromARGB(255, _mark(light), 0, _mark(light)),
          )
        : colors,
  );
}

Future<void> _pump(
  WidgetTester tester,
  FThemeData theme, {
  required bool allSaved,
}) async {
  tester.view
    ..physicalSize = _size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      backendConnectionProvider.overrideWith(FakeConnection.new),
      fetchDetailProvider('pkg', _url).overrideWith((_) => _detail),
      detialProvider(
        _url,
        meta: _meta,
      ).overrideWith(() => _Detial(allSaved ? 3 : 1)),
      favoritePageProvider.overrideWith(_Favorites.new),
      downloadProvider.overrideWith(_Downloads.new),
      detailDownloadsProvider((package: 'pkg', detailUrl: _url))
          .overrideWith((_) async => const []),
      applicationControllerProvider.overrideWith(() => _App(theme)),
      for (final (i, n) in _names.indexed)
        episodeDownloadProvider((
          package: 'pkg',
          detailUrl: _url,
          key: episodeTaskKey('pkg', 'S1', 'Episode ${i + 1} - $n'),
        )).overrideWithValue(
          allSaved || i == 2
              ? EpisodeDownload(
                  EpisodeDownloadPhase.downloaded,
                  saved: proto.Download()..id = i,
                )
              : i == 3
              ? const EpisodeDownload(
                  EpisodeDownloadPhase.downloading,
                  fraction: 0.4,
                )
              : EpisodeDownload.none,
        ),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => ColoredBox(
          color: theme.colors.background,
          child: DetailLoadingPage(meta: _meta, detailUrl: _url),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: _page,
        child: MaterialApp.router(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          builder: (_, child) => FTheme(data: theme, child: child!),
        ),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Share of the page's pixels that are primary, 0..1.
Future<double> _measure(
  WidgetTester tester,
  String name, {
  required bool light,
}) async {
  final boundary =
      _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final px = (await image.toByteData())!.buffer.asUint8List();
    if (_shots != null) {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
    var sum = 0.0;
    for (var i = 0; i < px.length; i += 4) {
      final both = px[i] < px[i + 2] ? px[i] : px[i + 2];
      if (both > px[i + 1]) sum += (both - px[i + 1]) / _mark(light);
    }
    return sum / (px.length / 4);
  }))!;
}

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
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

  for (final light in [true, false]) {
    final mode = light ? 'light' : 'dark';
    testWidgets('primary coverage, $mode', (tester) async {
      final found = <String, double>{};
      Future<void> states(FThemeData theme, String prefix) async {
        await _pump(tester, theme, allSaved: false);
        found['${prefix}top'] = await _measure(
          tester,
          '$mode-${prefix}top',
          light: light,
        );
        await tester.tap(find.text('Tracking').first);
        await _settle(tester);
        found['${prefix}tracking'] = await _measure(
          tester,
          '$mode-${prefix}tracking',
          light: light,
        );
        await tester.tap(find.text('Tracking').first);
        await _settle(tester);
        await tester.tap(find.byType(DetailMyTags));
        await _settle(tester);
        found['${prefix}tags'] = await _measure(
          tester,
          '$mode-${prefix}tags',
          light: light,
        );
        await tester.tap(find.text('Manage tags'));
        await _settle(tester);
        found['${prefix}manage'] = await _measure(
          tester,
          '$mode-${prefix}manage',
          light: light,
        );
        // The heaviest list: every episode saved.
        await _pump(tester, theme, allSaved: true);
        found['${prefix}saved'] = await _measure(
          tester,
          '$mode-${prefix}saved',
          light: light,
        );
        await tester.drag(
          find.text('A Terrifying Mysterious Power!'),
          const Offset(0, -420),
        );
        await _settle(tester);
        found['${prefix}list'] = await _measure(
          tester,
          '$mode-${prefix}list',
          light: light,
        );
      }

      await states(_theme(light: light, mark: true), 'mark-');
      debugPrint(
        '$mode ${found.entries.map((e) => '${e.key.substring(5)} ${(e.value * 100).toStringAsFixed(1)}%').join('  ')}',
      );
      for (final e in found.entries) {
        // Play alone is ~6 %.
        expect(e.value, lessThan(0.10), reason: e.key);
      }
      if (_shots != null) {
        await states(_theme(light: light), 'zinc-');
        await states(_theme(light: light, accent: 'blue'), 'blue-');
      }
    });
  }
}
