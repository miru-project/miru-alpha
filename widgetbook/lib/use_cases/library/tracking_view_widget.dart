/// The tracking page on made-up trackers; the tabs switch live.
library;

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/views/tracking_view.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

WidgetbookComponent buildTrackingViewComponent() => WidgetbookComponent(
  name: 'TrackingView',
  useCases: [
    WidgetbookUseCase(
      name: 'Two trackers',
      builder: (_) => _page(const [_Series(), _Films()]),
    ),
    WidgetbookUseCase(
      name: 'Signed out',
      builder: (_) => _page(const [_Series(signedIn: false), _Films()]),
    ),
    WidgetbookUseCase(
      name: 'Many trackers',
      builder: (_) => _page([
        const _Series(),
        const _Films(),
        for (var i = 3; i <= 9; i++) _Series(id: 't$i', name: 'Tracker $i'),
      ]),
    ),
  ],
);

Widget _page(List<Tracker> trackers) {
  MiruSettings.seedDefaults();
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      backendConnectionProvider.overrideWith(_Up.new),
      trackersProvider.overrideWithValue(trackers),
      trackingBrowseProvider.overrideWith(_Browse.new),
      trackingBrowserProvider.overrideWithValue((_) async => true),
    ],
    child: PhoneFrame(
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const TrackingView()),
            GoRoute(path: '/search/input', builder: (_, _) => const Scaffold()),
          ],
        ),
      ),
    ),
  );
}

class _Up extends BackendConnection {
  @override
  Future<void> build() async {}
}

/// Keeps the picked tracker here: saving it would reach a running app.
class _Browse extends TrackingBrowse {
  @override
  TrackingFilter build() =>
      TrackingFilter(tracker: ref.watch(trackersProvider).first);

  @override
  void setTracker(Tracker tracker) =>
      state = state.copyWith(tracker: tracker, list: null, query: '');
}

abstract class _Fake extends Tracker {
  const _Fake({required this.id, required this.name, this.signedIn = true});

  @override
  final String id;
  @override
  final String name;
  final bool signedIn;

  @override
  Widget logo({required double size, required Color color}) =>
      Icon(FLucideIcons.clapperboard, size: size, color: color);

  @override
  Future<Uri> loginPage() async => Uri.parse('https://example.com');

  @override
  Future<DomainTrackingAccount?> account(Ref ref) async =>
      signedIn ? const DomainTrackingAccount(id: 1, name: 'Mika') : null;

  @override
  Future<void> logout(Ref ref) async {}

  @override
  Uri webPage(DomainTrackingEntry entry) => Uri.parse('https://example.com');
}

DomainTrackingEntry _entry(
  TrackingMedia media,
  int id,
  String title, {
  int? progress,
  int? total,
  double? score,
}) => DomainTrackingEntry(
  media: media,
  mediaId: id,
  title: title,
  cover: 'https://picsum.photos/200/300?random=$id',
  progress: progress,
  total: total,
  score: score,
);

class _Series extends _Fake {
  const _Series({super.id = 'series', super.name = 'Series', super.signedIn});

  @override
  proto.TrackerProvider get provider => .TRACKER_PROVIDER_ANILIST;

  @override
  List<TrackingMedia> get media => const [.anime, .manga];

  @override
  bool get canEdit => true;

  @override
  Future<TrackingLists> lists(
    Ref ref,
    DomainTrackingAccount account,
    TrackingMedia media,
  ) async => {
    TrackingList.current: [
      _entry(media, 1, 'Frieren: Beyond Journey’s End', progress: 5, total: 28),
      _entry(media, 2, 'One Piece', progress: 1088, score: 9),
      _entry(media, 3, 'Dandadan', progress: 11, total: 12, score: 8.5),
    ],
    TrackingList.completed: [
      _entry(media, 4, 'Mushishi', progress: 26, total: 26, score: 10),
    ],
  };
}

class _Films extends _Fake {
  const _Films() : super(id: 'films', name: 'Films');

  @override
  proto.TrackerProvider get provider => .TRACKER_PROVIDER_TMDB;

  @override
  List<TrackingMedia> get media => const [.movie, .tv];

  @override
  Set<TrackingList> get editableLists => const {.watchlist, .favorite, .rated};

  @override
  Future<void> setOnList(
    DomainTrackingAccount account,
    DomainTrackingEntry entry,
    TrackingList list, {
    required bool on,
  }) async {}

  @override
  Future<TrackingLists> lists(
    Ref ref,
    DomainTrackingAccount account,
    TrackingMedia media,
  ) async => {
    TrackingList.watchlist: [
      _entry(media, 11, 'Dune: Part Two'),
      _entry(media, 12, 'Everything Everywhere All at Once'),
    ],
    TrackingList.rated: [_entry(media, 13, 'Past Lives', score: 8.5)],
  };
}
