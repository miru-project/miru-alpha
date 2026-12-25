// Tracking and Cast cards with something in them: a linked AniList record and
// a real-sized cast. DETAIL_SHOTS=<dir> writes what they look like.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_info_card.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_info_cards.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';

const _url = 'https://example.com/show';
final _shots = Platform.environment['DETAIL_SHOTS'];
final _page = GlobalKey();

final _meta = ExtensionMeta(
  name: 'Example',
  version: '1',
  author: 't',
  license: 'MIT',
  lang: 'en',
  packageName: 'pkg',
  webSite: 'https://example.com',
  description: '',
  tags: const [],
  api: 'v2',
  type: ExtensionType.bangumi,
);

class _Detial extends Detial {
  _Detial(this.linked, this.cast);
  final bool linked;
  final int cast;

  @override
  DetialState build(String detailUrl, {required ExtensionMeta meta}) =>
      DetialState(
        selectedGroup: ValueNotifier(0),
        status: DetialStatus.ready,
        detailInfo: proto.Detail()
          ..trackers.addAll([
            if (linked)
              proto.Tracker()
                ..provider = 'anilist'
                ..trackerId = '21'
                ..progress = 3
                ..totalProgress = 12
                ..score = 8,
          ]),
        tmdbDetail: cast == 0
            ? null
            : TMDBDetail(
                id: 1,
                mediaType: 'tv',
                title: 'Show',
                cover: '',
                genres: const [],
                languages: const [],
                images: const [],
                status: '',
                releaseDate: '',
                runtime: 0,
                originalTitle: '',
                casts: [
                  for (var i = 0; i < cast; i++)
                    TMDBCast(
                      name: ['Kana Hanazawa', 'Yuki Kaji'][i % 2],
                      character: 'A character with a rather long name $i',
                    ),
                ],
              ),
      );

  @override
  Future<void> fetchTMDBDetail(String title, String mediaType) async {}
}

class _Track extends AnilistTrackPage {
  @override
  AnilistTrackPageState build(int mediaId) => AnilistTrackPageState(
    isLoading: false,
    status: AnilistMediaListStatus.current,
    progress: 4,
    totalProgress: 12,
    score: 8.5,
  );
}

class _NoAccount extends AnilistAccount {
  @override
  Future<Never?> build() async => null;
}

class _App extends ApplicationController {
  _App(this.theme);
  final FThemeData theme;

  @override
  ApplicationState build() => ApplicationState(
    themeText: 'dark',
    baseColor: 'zinc',
    primaryColor: 'yellow',
    themeData: theme,
    themeMode: ThemeMode.dark,
    language: 'en',
  );
}

Future<void> _pump(
  WidgetTester tester, {
  bool linked = true,
  int cast = 24,
  double width = 407,
  double scale = 1,
}) async {
  tester.view
    ..physicalSize = Size(width, 700)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final theme = FThemeData(
    touch: true,
    colors: ThemeUtils.composeColors('zinc', 'yellow', false),
  );
  final pr = detialProvider(_url, meta: _meta);
  final container = ProviderContainer(
    overrides: [
      pr.overrideWith(() => _Detial(linked, cast)),
      anilistTrackPageProvider(21).overrideWith(_Track.new),
      anilistAccountProvider.overrideWith(_NoAccount.new),
      applicationControllerProvider.overrideWith(() => _App(theme)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: _page,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: FTheme(data: theme, child: child!),
          ),
          home: ColoredBox(
            color: theme.colors.background,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: DetailInfoCards(
                detail: Detail(title: 'Show', detailUrl: _url, package: 'pkg'),
                meta: _meta,
                detailUrl: _url,
                detailPr: pr,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  if (_shots == null) return;
  final page =
      _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await page.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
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

  final cards = find.byType(DetailInfoCard);

  testWidgets('the card names the service and how far', (tester) async {
    await _pump(tester);
    expect(find.text('AniList'), findsOneWidget);
    expect(find.text('Tracking · 3/12'), findsOneWidget);
    expect(find.text('24 members'), findsOneWidget);
    await _shot(tester, 'info-closed');
    await tester.tap(cards.first);
    await _settle(tester);
    // Open, it is AniList's own number.
    expect(find.text('Tracking · 4/12'), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
    await _shot(tester, 'info-linked');
    await tester.tap(find.text('8.5'));
    await _settle(tester);
    await _shot(tester, 'info-score');
  });

  testWidgets('not linked says so, and still names the service', (
    tester,
  ) async {
    await _pump(tester, linked: false, cast: 0);
    expect(find.text('AniList'), findsOneWidget);
    expect(find.text('Not tracking'), findsOneWidget);
    await tester.tap(cards.first);
    await _settle(tester);
    expect(find.text('Login'), findsOneWidget);
    await _shot(tester, 'info-unlinked');
  });

  testWidgets('cast: a few, then all', (tester) async {
    await _pump(tester);
    await tester.tap(cards.last);
    await _settle(tester);
    expect(find.textContaining('as A character'), findsNWidgets(5));
    await _shot(tester, 'info-cast');
  });

  testWidgets('a narrow phone with large text', (tester) async {
    await _pump(tester, width: 320, scale: 1.3);
    await tester.tap(cards.first);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await _shot(tester, 'info-narrow');
    await tester.tap(cards.last);
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });
}
