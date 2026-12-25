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
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_info_card.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_info_cards.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_controls.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_score_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:miru_alpha/data/services/trackers/anilist_tracker.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';

import '../tracking/tracking_fakes.dart';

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

final _kept = <proto.Tracker>[];
final _dropped = <proto.TrackerProvider>[];

class _Detial extends Detial {
  _Detial(this.linked, this.cast, this.saved);
  final List<proto.Tracker> saved;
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
                ..provider = proto.TrackerProvider.TRACKER_PROVIDER_ANILIST
                ..trackerId = '21'
                ..progress = 3
                ..totalProgress = 12
                ..score = 8,
            ...saved,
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

  @override
  Future<void> keepTracker(proto.Tracker tracker) {
    _kept.add(tracker);
    return super.keepTracker(tracker);
  }

  @override
  Future<void> dropTracker(proto.TrackerProvider provider) {
    _dropped.add(provider);
    return super.dropTracker(provider);
  }
}

class _Track extends AnilistTrackPage {
  static int asked = 0;
  static bool offline = false;

  @override
  AnilistTrackPageState build(int mediaId) {
    Future.microtask(refresh);
    return AnilistTrackPageState();
  }

  @override
  Future<bool> refresh() async {
    asked++;
    if (offline) {
      state = state.copyWith(isLoading: false);
      return false;
    }
    state = AnilistTrackPageState(
      isLoading: false,
      fresh: true,
      media: AnilistMedia.fromJson({
        'id': 21,
        'status': 'RELEASING',
        'episodes': 12,
        'title': <String, dynamic>{},
        'coverImage': <String, dynamic>{},
      }),
      entry: AnilistEntry(status: 'CURRENT', progress: 4, score: 8.5),
      status: AnilistMediaListStatus.current,
      progress: 4,
      totalProgress: 12,
      score: 8.5,
    );
    return true;
  }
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
  Tracker? lists,
  List<Uri>? opened,
  List<proto.Tracker> saved = const [],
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
      pr.overrideWith(() => _Detial(linked, cast, saved)),
      anilistTrackPageProvider(21).overrideWith(_Track.new),
      anilistAccountProvider.overrideWith(_NoAccount.new),
      backendConnectionProvider.overrideWith(FakeConnection.new),
      trackersProvider.overrideWithValue([
        const AnilistTracker(),
        lists ?? listingTracker(),
      ]),
      trackingBrowserProvider.overrideWithValue((url) async {
        opened?.add(url);
        return true;
      }),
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
  setUp(() {
    MiruSettings.seedDefaultsForTest();
    _kept.clear();
    _dropped.clear();
    _Track.asked = 0;
    _Track.offline = false;
  });

  final cards = find.byType(DetailInfoCard);

  testWidgets('the card names the service and how far', (tester) async {
    await _pump(tester);
    expect(find.text('Tracking'), findsOneWidget);
    // Asked as the page shows, and saved with the title.
    expect(find.text('AniList · 4/12'), findsOneWidget);
    final kept = _kept.single;
    expect(
      (kept.trackerId, kept.status, kept.progress, kept.score),
      ('21', 'CURRENT', 4, 8.5),
    );
    expect(find.text('24 members'), findsOneWidget);
    await _shot(tester, 'info-closed');
    await tester.tap(cards.first);
    await _settle(tester);
    await tester.tap(cards.first);
    await _settle(tester);
    await tester.tap(cards.first);
    await _settle(tester);
    expect(_Track.asked, 1, reason: 'kept while the page is there');
    await tester.tap(find.text('Refresh'));
    await _settle(tester);
    expect(_Track.asked, 2);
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
    expect(find.text('AniList, Lists'), findsOneWidget);
    await tester.tap(cards.first);
    await _settle(tester);
    // one per service, each with its icon
    expect(find.text('Login'), findsNWidgets(2));
    expect(find.byIcon(FLucideIcons.logIn), findsNWidgets(2));
    final name = tester.getRect(find.text('AniList'));
    final state = tester.getRect(find.text('Not linked').first);
    expect(state.top - name.bottom, 0, reason: 'one block of text');
    await _shot(tester, 'info-unlinked');
  });

  testWidgets('a service with lists: names the match, one tap per list', (
    tester,
  ) async {
    final opened = <Uri>[];
    final lists = listingTracker(user: mika)
      ..standing = (lists: {TrackingList.watchlist}, score: null);
    await _pump(tester, lists: lists, opened: opened);
    expect(lists.calls, isEmpty, reason: 'asks once opened');
    await tester.tap(cards.first);
    await _settle(tester);
    expect(lists.calls, ['standing tv 1']);
    expect(find.text('Show'), findsOneWidget);
    bool lit(String label) => tester
        .widget<TrackerStatusPill>(
          find.widgetWithText(TrackerStatusPill, label),
        )
        .selected;
    expect((lit('Watchlist'), lit('Favorites')), (true, false));
    expect(find.text('AniList, Lists'), findsOneWidget);
    await _shot(tester, 'info-lists');

    await tester.tap(find.text('Favorites'));
    await _settle(tester);
    expect(lists.calls.last, 'favorite 1 true null');
    expect(lit('Favorites'), isTrue);
    await tester.tap(find.text('Watchlist'));
    await _settle(tester);
    expect(lists.calls.last, 'watchlist 1 false null');
    expect(lit('Watchlist'), isFalse);

    // Refused: taken back.
    lists.refuse = true;
    await tester.tap(find.text('Watchlist'));
    await _settle(tester);
    expect(lit('Watchlist'), isFalse);
    lists.refuse = false;

    await tester.tap(find.text('Rate'));
    await _settle(tester);
    await tester.drag(
      find.bySubtype<FPickerWheel>().last,
      const Offset(0, -44),
    );
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);
    expect(lists.calls.last, 'rated 1 true 0.5');
    expect(find.text('0.5'), findsOneWidget);

    await tester.tap(find.byIcon(FLucideIcons.externalLink).last);
    await _settle(tester);
    expect('${opened.single}', 'https://lists.example/1');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('AniList out of reach: the saved state stays', (tester) async {
    _Track.offline = true;
    await _pump(tester);
    expect(find.text('AniList · 3/12'), findsOneWidget);
    expect(_kept, isEmpty);
    await tester.tap(cards.first);
    await _settle(tester);
    await tester.tap(find.widgetWithText(TrackerStatusPill, 'Completed'));
    await _settle(tester);
    expect(_kept, isEmpty, reason: 'nothing blank is sent');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('a service with lists is saved with the title', (tester) async {
    const kind = proto.TrackerProvider.TRACKER_PROVIDER_TMDB;
    final lists = listingTracker(user: mika)
      ..standing = (
        lists: {TrackingList.favorite, TrackingList.rated},
        score: 7.5,
      );
    // Another title than the search finds: the saved link counts.
    await _pump(
      tester,
      linked: false,
      lists: lists,
      saved: [
        proto.Tracker()
          ..provider = kind
          ..trackerId = 'movie/9'
          ..lists.add('watchlist'),
      ],
    );
    expect(find.text('Lists'), findsOneWidget);
    expect(lists.calls, ['standing movie 9'], reason: 'asked while closed');
    final kept = _kept.single;
    expect((kept.trackerId, kept.score), ('movie/9', 7.5));
    expect(kept.lists, ['favorite']);

    await tester.tap(cards.first);
    await _settle(tester);
    await tester.tap(find.text('Favorites'));
    await _settle(tester);
    expect(_dropped, isEmpty, reason: 'still rated');
    await tester.tap(find.text('7.5'));
    await _settle(tester);
    await tester.drag(
      find.bySubtype<FPickerWheel>().first,
      const Offset(0, 44.0 * 9),
    );
    await _settle(tester);
    await tester.drag(
      find.bySubtype<FPickerWheel>().last,
      const Offset(0, 44.0 * 9),
    );
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);
    expect(_dropped, [kind]);
    // On no list any more, and still the same title.
    await tester.tap(find.text('Watchlist'));
    await _settle(tester);
    expect(lists.calls.last, 'watchlist 9 true null');
    expect(_kept.last.trackerId, 'movie/9');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('score wheel: up to 10, where the decimals end', (tester) async {
    double? picked;
    Future<void> open(double initial, {int step = 1}) async {
      await _pump(tester);
      final context = tester.element(cards.first);
      picked = null;
      showTrackerScoreSheet(
        context,
        initial: initial,
        step: step,
      ).then((v) => picked = v);
      await _settle(tester);
    }

    Future<void> turn(Finder wheel, int rows) async {
      await tester.drag(wheel, Offset(0, -44.0 * rows));
      await _settle(tester);
      await _settle(tester);
    }

    Future<double?> save() async {
      await tester.tap(find.text('Save'));
      await _settle(tester);
      return picked;
    }

    final whole = find.bySubtype<FPickerWheel>().first;
    final part = find.bySubtype<FPickerWheel>().last;
    await open(8.5);
    expect(await save(), 8.5);
    await open(9.9);
    await _shot(tester, 'score-99');
    await turn(whole, 1);
    await _shot(tester, 'score-10');
    await turn(part, 3);
    expect(await save(), 10);
    // Back down, the decimals are there again.
    await open(10);
    await turn(whole, -1);
    await turn(part, 4);
    expect(await save(), 9.4);
    // Half points only.
    await open(7, step: 5);
    await turn(part, 4);
    expect(await save(), 7.5);
    // A tap turns to that row.
    await open(8.5);
    await tester.tapAt(tester.getCenter(whole) + const Offset(0, 44));
    await _settle(tester);
    expect(await save(), 9.5);
    // Saved while still turning: what is under the bar.
    await open(3);
    await tester.drag(whole, const Offset(0, -88));
    await tester.pump();
    expect(await save(), 5);
  });

  testWidgets('a service with lists: no key', (tester) async {
    await _pump(tester, lists: listingTracker()..ready = false);
    await tester.tap(cards.first);
    await _settle(tester);
    expect(find.text('Add key'), findsOneWidget);
  });

  testWidgets('a service with lists: no such title', (tester) async {
    await _pump(tester, lists: listingTracker(user: mika), cast: 0);
    await tester.tap(cards.first);
    await _settle(tester);
    expect(find.text('No match found'), findsOneWidget);
    expect(find.byType(FCircularProgress), findsNothing);
  });

  testWidgets('cast: a few, then all', (tester) async {
    await _pump(tester);
    await tester.tap(cards.last);
    await _settle(tester);
    expect(find.textContaining('as A character'), findsNWidgets(5));
    await _shot(tester, 'info-cast');
  });

  testWidgets('a narrow phone with large text', (tester) async {
    await _pump(
      tester,
      width: 320,
      scale: 1.3,
      lists: listingTracker(user: mika),
    );
    await tester.tap(cards.first);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await _shot(tester, 'info-narrow');
    await tester.tap(cards.last);
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });
}
