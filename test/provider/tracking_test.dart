// Tracking: service shapes -> lists, optimistic edits, browser sign-in.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/data/services/trackers/anilist_tracker.dart';
import 'package:miru_alpha/data/services/trackers/tmdb_tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

import '../ui/tracking/tracking_fakes.dart';

ProviderContainer _container(
  List<FakeTracker> trackers, {
  List<Uri>? opened,
  bool browser = true,
  Future<void>? core,
}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      backendConnectionProvider.overrideWith(() => FakeConnection(core)),
      trackersProvider.overrideWithValue(trackers),
      trackingBrowserProvider.overrideWithValue((url) async {
        opened?.add(url);
        return browser;
      }),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

AnilistEntry _ani(int id, String title, String status, {double score = 0}) =>
    AnilistEntry(
      id: id,
      status: status,
      progress: 4,
      score: score,
      media: AnilistMedia(
        id: id,
        status: 'FINISHED',
        episodes: 12,
        title: AnilistTitle(userPreferred: title),
        coverImage: AnilistCoverImage(),
      ),
    );

/// Signed out until [user] is set, like the real one once the core has a token.
class _AniAccount extends AnilistAccount {
  static AnilistUser? user;

  @override
  Future<AnilistUser?> build() async => user;
}

void main() {
  setUp(seedTracking);

  test('ids are unique and stable: they are saved in settings', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(
      [for (final t in c.read(trackersProvider)) t.id],
      ['anilist', 'tmdb'],
    );
  });

  test('AniList: split lists merge by status, repeats count once', () {
    final lists = AnilistTracker.toLists([
      AnilistList(status: 'COMPLETED', entries: [_ani(1, 'A', 'COMPLETED')]),
      AnilistList(
        status: 'COMPLETED',
        entries: [
          _ani(1, 'A', 'COMPLETED'),
          _ani(2, 'B', 'COMPLETED', score: 8),
        ],
      ),
      AnilistList(status: 'CURRENT', entries: [_ani(3, 'C', 'CURRENT')]),
    ], TrackingMedia.anime);
    expect(lists[TrackingList.completed]!.map((e) => e.title), ['A', 'B']);
    expect(lists[TrackingList.completed]!.map((e) => e.score), [null, 8]);
    final c = lists[TrackingList.current]!.single;
    expect((c.progress, c.total), (4, 12));
    expect(
      '${const AnilistTracker().webPage(c)}',
      'https://anilist.co/anime/3',
    );
  });

  test('AniList: a sign-in reaches the account the other pages use', () async {
    _AniAccount.user = null;
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        backendConnectionProvider.overrideWith(FakeConnection.new),
        anilistAccountProvider.overrideWith(_AniAccount.new),
      ],
    );
    addTearDown(c.dispose);
    c.listen(anilistAccountProvider, (_, _) {});
    final account = trackerAccountProvider('anilist');
    c.listen(account, (_, _) {});
    expect(await c.read(account.future), isNull);
    _AniAccount.user = AnilistUser(
      name: 'Mika',
      id: 7,
      avatar: AnilistAvatar(),
      statistics: AnilistStatistics(
        anime: AnilistMediaStatistics(),
        manga: AnilistMediaStatistics(),
      ),
    );
    expect(await c.read(account.notifier).reload(), isTrue);
    expect(c.read(account).value?.name, 'Mika');
    expect(c.read(anilistAccountProvider).value?.name, 'Mika');
  });

  test('TMDB: every page is loaded, in order', () async {
    final items = await TmdbTracker.allPages(
      (page) async =>
          (items: [entry(page * 10, ''), entry(page * 10 + 1, '')], pages: 8),
    );
    final ids = [for (final e in items) e.mediaId];
    expect(ids, hasLength(16));
    expect(ids, [...ids]..sort());
  });

  test('TMDB: one title: its lists, and a rating that may be false', () {
    final none = TmdbTracker.toTitleLists({
      'watchlist': true,
      'favorite': false,
      'rated': false,
    });
    expect((none.lists.single, none.score), (TrackingList.watchlist, null));
    final rated = TmdbTracker.toTitleLists({
      'watchlist': false,
      'favorite': true,
      'rated': {'value': 8},
    });
    expect(rated.lists, {TrackingList.favorite, TrackingList.rated});
    expect(rated.score, 8.0);
  });

  test('browse: query counts every list, pick narrows sections', () {
    final r = browseTracking(
      {
        TrackingList.watchlist: [entry(1, 'Dune'), entry(2, 'Alien')],
        TrackingList.rated: [entry(1, 'Dune')],
        TrackingList.favorite: [],
      },
      list: TrackingList.rated,
      query: ' dUNE',
    );
    expect(r.counts, {TrackingList.watchlist: 1, TrackingList.rated: 1});
    expect(r.sections.keys, [TrackingList.rated]);
  });

  test('tracker is remembered, a removed one falls back; kind is kept', () {
    final a = countingTracker(), b = listingTracker();
    final c = _container([a, b]);
    c.listen(trackingBrowseProvider, (_, _) {});
    c.read(trackingBrowseProvider.notifier)
      ..setMedia(TrackingMedia.manga)
      ..toggleList(TrackingList.paused)
      ..setTracker(b);
    final f = c.read(trackingBrowseProvider);
    expect((f.media, f.list), (TrackingMedia.movie, null));
    expect(MiruSettings.getSetting<String>(SettingKey.trackingService), b.id);
    c.read(trackingBrowseProvider.notifier).setTracker(a);
    expect(c.read(trackingBrowseProvider).media, TrackingMedia.manga);

    seedTracking(tracker: 'gone');
    expect(_container([a, b]).read(trackingBrowseProvider).tracker, a);
  });

  test('edit: applied, and put back in place when refused', () async {
    final tracker = listingTracker(user: mika);
    final c = _container([tracker]);
    final library = trackerLibraryProvider(tracker.id, TrackingMedia.movie);
    c.listen(library, (_, _) {});
    final lists = await c.read(library.future);
    final second = lists[TrackingList.watchlist]![1];
    List<int> ids() => [
      for (final e in c.read(library).value![TrackingList.watchlist]!)
        e.mediaId,
    ];
    final notifier = c.read(library.notifier);

    tracker.refuse = true;
    final refused = notifier.setOnList(second, .watchlist, on: false);
    expect(ids(), [10]);
    expect(await refused, isFalse);
    expect(ids(), [10, 11]);

    tracker.refuse = false;
    expect(await notifier.setOnList(second, .watchlist, on: false), isTrue);
    expect(ids(), [10]);
    expect(tracker.calls.last, 'watchlist 11 false null');
  });

  test('asked at launch: waits for the core instead of failing', () async {
    final core = Completer<void>();
    final tracker = countingTracker()..offline = true;
    final c = _container([tracker], core: core.future);
    final account = trackerAccountProvider(tracker.id);
    c.listen(account, (_, _) {});
    await pumpEventQueue();
    expect(c.read(account).isLoading, isTrue);
    tracker.offline = false;
    core.complete();
    expect(await c.read(account.future), mika);
  });

  test('offline is an error, not signed out', () async {
    final c = _container([countingTracker()..offline = true]);
    final account = trackerAccountProvider('counts');
    c.listen(account, (_, _) {});
    await pumpEventQueue();
    expect(c.read(account).hasError, isTrue);
  });

  Future<void> polls(WidgetTester tester, int n) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(TrackingLogin.interval);
      await tester.pump();
    }
  }

  // Nothing listens to the account: the page may be left meanwhile.
  testWidgets('sign-in: waits through failures until the account is there', (
    tester,
  ) async {
    final tracker = listingTracker();
    final opened = <Uri>[];
    final c = _container([tracker], opened: opened);
    c.read(trackingLoginProvider.notifier).start(tracker);
    await tester.pump();
    expect(opened.single.host, 'lists.example');
    await polls(tester, 3);
    expect(c.read(trackingLoginProvider), tracker.id);
    tracker.offline = true;
    await polls(tester, 2);
    expect(c.read(trackingLoginProvider), tracker.id);
    tracker
      ..offline = false
      ..user = mika;
    await polls(tester, 1);
    expect(c.read(trackingLoginProvider), isNull);
  });

  testWidgets('sign-in: cancel stops asking; no browser gives up', (
    tester,
  ) async {
    final tracker = countingTracker();
    final c = _container([tracker]);
    final login = c.read(trackingLoginProvider.notifier)..start(tracker);
    await tester.pump();
    login.cancel();
    expect(c.read(trackingLoginProvider), isNull);

    final none = _container([tracker], browser: false);
    none.read(trackingLoginProvider.notifier).start(tracker);
    await tester.pump();
    expect(none.read(trackingLoginProvider), isNull);
  });
}
