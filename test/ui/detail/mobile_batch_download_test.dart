// Mobile batch download: the Download button's sheet, what it queues, and what
// the bar says afterwards. DETAIL_SHOTS=<dir> writes screenshots.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/detail/widget/cast/cast_panel.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/detail_tag_chips.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_panel.dart';
import 'package:miru_alpha/ui/features/detail/widget/about/detail_synopsis.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_batch_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/batch_quality_select.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_row.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_cover.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/flat_episode_row.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/detail_download_button.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/mobile_detail_header.dart';
import 'package:miru_alpha/ui/features/detail/widget/hero/detail_play_cta.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

final _shots = Platform.environment['DETAIL_SHOTS'];
final _page = GlobalKey();
const DetailRef _ref = (package: 'pkg', detailUrl: 'u');

ExtensionMeta _meta(ExtensionType type) => ExtensionMeta(
  name: 'Source',
  version: '1',
  author: '',
  license: '',
  lang: 'en',
  packageName: 'pkg',
  webSite: '',
  tags: const [],
  api: 'v2',
  type: type,
);

/// [newestFirst]: as many sources list them.
Detail _detail({
  required bool newestFirst,
  String desc = 'Short.',
  String title = 'Show',
  bool seasons = false,
}) {
  final urls = [
    for (var i = 1; i <= 14; i++)
      ExtensionEpisode(name: 'Episode $i: Part $i', url: 'ep$i'),
  ];
  return Detail(
    title: title,
    detailUrl: 'u',
    package: 'pkg',
    desc: desc,
    episodes: [
      ExtensionEpisodeGroup(
        title: 'S1',
        urls: newestFirst ? urls.reversed.toList() : urls,
      ),
      if (seasons)
        ExtensionEpisodeGroup(
          title: 'Season 2: The Long Way Home From the Grand Line',
          urls: [
            for (var i = 1; i <= 10; i++)
              ExtensionEpisode(name: 'Episode $i: Two $i', url: 's2-$i'),
          ],
        ),
    ],
  );
}

String _key(int i) => episodeTaskKey('pkg', 'S1', 'Episode $i: Part $i');

class _Detial extends Detial {
  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier(0),
        status: DetialStatus.ready,
        // 1 and 2 finished
        historyList: [
          for (var i = 1; i <= 2; i++)
            History(
              package: 'pkg',
              url: 'ep$i',
              detailUrl: 'u',
              type: 'bangumi',
              episodeGroupId: 0,
              episodeId: i - 1,
              title: 'Show',
              episodeTitle: '$i',
              progress: 100,
              totalProgress: 100,
              date: DateTime(2026),
            ),
        ],
      );

  @override
  Future<void> fetchTMDBDetail(String title, String mediaType) async {}
}

class _Favorites extends FavoritePageNotifier {
  @override
  FavoritePageState build() => FavoritePageState(
    favorites: const [],
    filteredFavorites: const [],
    favoriteGroups: const [],
    selectedFavoriteGroups: const [],
  );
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

class _Batch extends EpisodeBatchNotifier {
  _Batch() : super(_ref);

  bool held = false;
  List<String> queued = [];
  String quality = '';

  @override
  Future<bool> add(List<DownloadTarget> targets, {String quality = ''}) async {
    if (held) return false;
    queued = [for (final t in targets) t.watchUrl];
    this.quality = quality;
    state = EpisodeBatch(running: true, total: targets.length);
    return true;
  }

  void finish([Set<String> failed = const {}]) =>
      state = state.copyWith(running: false, failed: failed);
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<(ProviderContainer, _Batch)> pump(
    WidgetTester tester, {
    ExtensionType type = ExtensionType.bangumi,
    bool newestFirst = false,
    bool light = true,
    Size size = const Size(392, 1400),
    double textScale = 1,
    String desc = 'Short.',
    String title = 'Show',
    double statusBar = 0,
    bool seasons = false,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = FakeViewPadding(top: statusBar, bottom: 24)
      ..viewPadding = FakeViewPadding(top: statusBar, bottom: 24);
    addTearDown(tester.view.reset);
    final theme = FThemeData(
      touch: true,
      colors: ThemeUtils.composeColors('zinc', 'blue', light),
    );
    final meta = _meta(type);
    final batch = _Batch();
    final c = ProviderContainer(
      overrides: [
        fetchDetailProvider('pkg', 'u').overrideWith(
          (_) => _detail(
            newestFirst: newestFirst,
            desc: desc,
            title: title,
            seasons: seasons,
          ),
        ),
        detialProvider('u', meta: meta).overrideWith(_Detial.new),
        favoritePageProvider.overrideWith(_Favorites.new),
        downloadProvider.overrideWith(_Downloads.new),
        // 4 is saved
        detailDownloadsProvider(_ref)
            .overrideWith((_) async => [proto.Download(id: 4, key: _key(4))]),
        episodeBatchProvider(_ref).overrideWith(() => batch),
        applicationControllerProvider.overrideWith(() => _App(theme)),
      ],
    );
    addTearDown(c.dispose);
    final router = GoRouter(
      initialLocation: '/detail',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Text('HOME'),
          routes: [
            GoRoute(
              path: 'detail',
              builder: (_, _) => ColoredBox(
                color: theme.colors.background,
                child: DetailLoadingPage(meta: meta, detailUrl: 'u'),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: RepaintBoundary(
          key: _page,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: FTheme(data: theme, child: child!),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    return (c, batch);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (_shots == null) return;
    final boundary =
        _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Finder row(int i) => find.descendant(
    of: find.byType(EpisodeBatchRow),
    matching: find.text('Part $i'),
  );
  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byType(DetailDownloadButton));
    await settle(tester);
  }

  Finder inSheet(String text) => find.descendant(
    of: find.byType(EpisodeBatchSheet),
    matching: find.text(text),
  );

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.tap(f);
    await settle(tester);
  }

  testWidgets('two taps: the next five, oldest first', (tester) async {
    final (_, batch) = await pump(tester, newestFirst: true);
    await shot(tester, 'batch-0-page');
    await open(tester);
    await shot(tester, 'batch-1-sheet');
    // 1, 2 finished; 4 saved
    expect(find.text('Part 3 – Part 8, skipping 1'), findsOneWidget);
    await tap(tester, find.text('Download 5'));
    expect(batch.queued, ['ep3', 'ep5', 'ep6', 'ep7', 'ep8']);
    expect(find.byType(EpisodeBatchSheet), findsNothing);
    expect(find.text('Adding 1 of 5…'), findsOneWidget);
    await shot(tester, 'batch-2-running');

    batch.finish({_key(5)});
    await settle(tester);
    await shot(tester, 'batch-3-failed');
    await tap(tester, find.text('Retry'));
    expect(batch.queued, ['ep5']);
    batch.finish({_key(5)});
    await settle(tester);
    await tap(tester, find.byIcon(FLucideIcons.x));
    expect(find.text("1 couldn't be added"), findsNothing);
  });

  testWidgets('other amounts: the button says how many', (tester) async {
    final (_, batch) = await pump(tester);
    await open(tester);
    await tap(tester, inSheet('Unwatched'));
    expect(find.text('Download 11'), findsOneWidget);
    await tap(tester, find.text('All'));
    await tap(tester, find.text('Download 13'));
    expect(batch.queued.length, 13);
    expect(batch.queued, isNot(contains('ep4')));
  });

  testWidgets('by hand: tick, hold for a range, saved ones stay out', (
    tester,
  ) async {
    final (_, batch) = await pump(tester);
    await open(tester);
    await tap(tester, find.text('Choose manually'));
    expect(row(2), findsOneWidget, reason: 'opens where the user is');
    await tap(tester, row(3));
    await tester.longPress(row(7));
    await settle(tester);
    expect(find.text('4 selected'), findsOneWidget);
    await tap(tester, row(4));
    await tap(tester, row(6));
    await shot(tester, 'batch-4-picker');
    await tap(tester, find.text('Download 3'));
    expect(batch.queued, ['ep3', 'ep5', 'ep7']);
  });

  testWidgets('back: picker, amounts, page', (tester) async {
    await pump(tester);
    await open(tester);
    await tap(tester, find.text('Choose manually'));
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Choose manually'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(EpisodeBatchSheet), findsNothing);
    expect(find.byType(DetailLoadingPage), findsOneWidget);
  });

  testWidgets('row menu: Select opens the picker with it ticked', (
    tester,
  ) async {
    await pump(tester);
    await tester.longPress(find.text('Part 6'));
    await settle(tester);
    await tap(tester, find.text('Select'));
    expect(find.text('1 selected'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(EpisodeBatchSheet), findsNothing);
  });

  testWidgets('held by the network policy: the sheet stays', (tester) async {
    final (_, batch) = await pump(tester);
    batch.held = true;
    await open(tester);
    await tap(tester, find.text('Download 5'));
    expect(find.byType(EpisodeBatchSheet), findsOneWidget);
  });

  testWidgets('chapters: own words, no quality', (tester) async {
    await pump(tester, type: ExtensionType.manga);
    await open(tester);
    expect(find.text('Download chapters'), findsOneWidget);
    expect(find.byType(BatchQualitySelect), findsNothing);
    expect(inSheet('Unread'), findsOneWidget);
  });

  testWidgets('320 wide, 2× text, dark: no overflow', (tester) async {
    await pump(tester, size: const Size(320, 1400), textScale: 2, light: false);
    expect(tester.takeException(), isNull);
    await open(tester);
    expect(tester.takeException(), isNull);
    await shot(tester, 'batch-5-large');
    await tester.ensureVisible(find.text('Choose manually'));
    await tap(tester, find.text('Choose manually'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('layout: shared edges, even gaps, episodes high up', (
    tester,
  ) async {
    await pump(tester, type: ExtensionType.manga, size: const Size(407, 904));
    Rect r(Finder f) => tester.getRect(f.first);
    final cover = r(find.byType(DetailCover));
    final play = r(find.byType(DetailPlayCta));
    final heading = r(find.text('Chapters'));
    final row = r(find.byType(MobileDetailTile));
    for (final (name, box) in [
      ('cover', cover),
      ('play', play),
      ('synopsis', r(find.text('Short.', findRichText: true))),
      ('heading', heading),
      ('number', r(find.text('01'))),
    ]) {
      expect(box.left, kPageGutter, reason: name);
    }
    for (final (name, box) in [('play', play)]) {
      expect(box.right, 407 - kPageGutter, reason: name);
    }
    expect(row.left + kFlatRowInset, kPageGutter);
    expect(r(find.text('Show').last).top, closeTo(cover.top, 1));
    expect(play.top - cover.bottom, 16);
    debugPrint('first row at ${row.top} of 904');
    expect(row.top / 904, lessThan(0.58));
  });

  testWidgets('tracking and cast open in place, one at a time', (tester) async {
    await pump(tester, size: const Size(407, 904));
    final tracking = find.byType(TrackerPanel);
    final cast = find.byType(CastPanel);
    expect(tracking, findsNothing);
    await tap(tester, find.text('Tracking'));
    expect(tracking, findsOneWidget);
    await shot(tester, 'batch-9-tracking');
    await tap(tester, find.text('Cast'));
    expect((tracking.evaluate().length, cast.evaluate().length), (0, 1));
    await shot(tester, 'batch-9-cast');
    await tap(tester, find.text('Cast'));
    expect(cast, findsNothing);
  });

  testWidgets('a manga has no cast card', (tester) async {
    await pump(tester, type: ExtensionType.manga, size: const Size(407, 904));
    // and AniList alone: TMDB has no manga
    expect(find.text('AniList'), findsOneWidget);
    expect(find.text('Cast'), findsNothing);
  });

  testWidgets('about: one tap, back closes', (tester) async {
    await pump(tester, size: const Size(407, 904));
    await tap(tester, find.byType(DetailSynopsis));
    expect(find.byType(DetailTagChips), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(DetailTagChips), findsNothing);
    expect(find.byType(DetailLoadingPage), findsOneWidget);
  });

  testWidgets(
    'a real title on the real phone: chapters not far below the middle',
    (tester) async {
      await pump(
        tester,
        type: ExtensionType.manga,
        light: false,
        size: const Size(407, 904),
        statusBar: 36,
        title: 'Shangri-La Frontier: Kusoge Hunter, Kami-gee ni Idoman to su',
        desc: 'A synopsis that is a good deal longer than one line of a phone.',
      );
      final cover = tester.getRect(find.byType(DetailCover));
      final play = tester.getRect(find.byType(DetailPlayCta));
      expect(play.top - cover.bottom, 16, reason: 'text no taller than cover');
      final first = tester.getRect(find.byType(MobileDetailTile).first).top;
      debugPrint('real title: first row at ${(first / 904 * 100).round()} %');
      expect(first / 904, lessThan(0.62));
      await shot(tester, 'real-0');
      await tester.drag(find.text('Part 5'), const Offset(0, -420));
      await settle(tester);
      await shot(tester, 'real-1');
    },
  );

  testWidgets('several groups: heading picks, page and Play follow', (
    tester,
  ) async {
    final (c, _) = await pump(
      tester,
      seasons: true,
      size: const Size(407, 904),
    );
    // Episodes 1 and 2 of the first group are watched.
    expect(find.text('S1'), findsOneWidget);
    expect(find.text('2 of 14 watched'), findsOneWidget);
    await shot(tester, 'groups-0');
    await tap(tester, find.text('S1'));
    expect(find.text('2 groups'), findsOneWidget);
    await shot(tester, 'groups-1');
    await tap(tester, find.textContaining('Season 2:'));
    expect(c.read(detailPageProviderProvider(_ref)).epGroupIdx, 1);
    expect(find.text('Two 1'), findsWidgets);
    expect(find.text('Part 3'), findsNothing);
    expect(find.textContaining('of 14 watched'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(DetailPlayCta),
        matching: find.textContaining('Season 2:'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await shot(tester, 'groups-2');
  });

  testWidgets('sliding the chips sideways leaves the page header alone', (
    tester,
  ) async {
    await pump(tester, size: const Size(320, 700));
    double titleOpacity() => tester
        .widget<AnimatedOpacity>(
          find
              .descendant(
                of: find.byType(MobileDetailHeader),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    expect(titleOpacity(), 0, reason: 'the hero says it');
    await tester.drag(find.text('Part 1'), const Offset(0, -500));
    await settle(tester);
    expect(titleOpacity(), 1);
    final chip = find.text('Unwatched');
    final before = tester.getRect(chip).left;
    await tester.drag(chip, const Offset(-60, 0));
    await settle(tester);
    expect(tester.getRect(chip).left, lessThan(before), reason: 'chips moved');
    expect(titleOpacity(), 1);
  });

  testWidgets('phone size, dark', (tester) async {
    await pump(
      tester,
      type: ExtensionType.manga,
      light: false,
      size: const Size(407, 904),
    );
    await shot(tester, 'batch-6-page');
    await tester.longPress(find.text('Part 5'));
    await settle(tester);
    await shot(tester, 'batch-6b-menu');
    await tester.tapAt(const Offset(390, 890));
    await settle(tester);
    await open(tester);
    await shot(tester, 'batch-7-sheet');
    await tap(tester, find.text('Choose manually'));
    await tap(tester, row(5));
    await shot(tester, 'batch-8-picker');
    expect(tester.takeException(), isNull);
  });
}
