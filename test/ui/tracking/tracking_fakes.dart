import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Settings in memory; saves go to a closed port, never to an app running on
/// this machine.
void seedTracking({String tracker = 'counts'}) {
  MiruGrpcClient.testHost = '127.0.0.1';
  MiruGrpcClient.testPort = 1;
  MiruSettings.seedDefaultsForTest({SettingKey.trackingService: tracker});
}

/// The core, up at once or when [gate] says so.
class FakeConnection extends BackendConnection {
  FakeConnection([this.gate]);
  final Future<void>? gate;

  @override
  Future<void> build() async => await gate;
}

const mika = DomainTrackingAccount(id: 7, name: 'Mika');

/// A made-up service: the page must work with any [Tracker].
class FakeTracker extends Tracker {
  FakeTracker(
    this.id, {
    String? name,
    this.media = const [TrackingMedia.anime, TrackingMedia.manga],
    this.user,
    this.content = const {},
    this.editableLists = const {},
    this.canEdit = false,
    this.ready = true,
  }) : name = name ?? id;

  @override
  final String id;
  @override
  final String name;
  @override
  proto.TrackerProvider get provider => .TRACKER_PROVIDER_TMDB;
  @override
  final List<TrackingMedia> media;
  @override
  final Set<TrackingList> editableLists;
  @override
  final bool canEdit;
  @override
  bool ready;

  DomainTrackingAccount? user;

  /// Lists of the first kind; the others are empty.
  final TrackingLists content;
  bool offline = false;
  bool refuse = false;
  final calls = <String>[];

  @override
  Widget logo({required double size, required Color color}) =>
      Icon(Icons.circle, size: size, color: color);

  @override
  Future<Uri> loginPage() async => Uri.parse('https://$id.example/approve');

  @override
  Future<DomainTrackingAccount?> account(Ref ref) async {
    if (offline) throw StateError('offline');
    return user;
  }

  @override
  Future<void> logout(Ref ref) async => calls.add('logout');

  @override
  Future<TrackingLists> lists(
    Ref ref,
    DomainTrackingAccount account,
    TrackingMedia media,
  ) async => media == this.media.first ? content : const {};

  /// Where any title asked for stands.
  TitleLists standing = (lists: const {}, score: null);

  @override
  int get scoreStep => 5;

  @override
  Future<TitleLists> listsOf(
    DomainTrackingAccount account,
    TrackingMedia media,
    int mediaId,
  ) async {
    if (offline) throw StateError('offline');
    calls.add('standing ${media.name} $mediaId');
    return standing;
  }

  @override
  Uri webPage(DomainTrackingEntry entry) =>
      Uri.parse('https://$id.example/${entry.mediaId}');

  @override
  Future<void> setOnList(
    DomainTrackingAccount account,
    DomainTrackingEntry entry,
    TrackingList list, {
    required bool on,
  }) async {
    if (refuse) throw StateError('refused');
    calls.add('${list.name} ${entry.mediaId} $on ${entry.score}');
  }

  @override
  Future<bool> edit(BuildContext context, DomainTrackingEntry entry) async {
    calls.add('edit ${entry.mediaId}');
    return true;
  }
}

DomainTrackingEntry entry(
  int id,
  String title, {
  TrackingMedia media = TrackingMedia.anime,
  int? progress,
  int? total,
  double? score,
}) => DomainTrackingEntry(
  media: media,
  mediaId: id,
  title: title,
  progress: progress,
  total: total,
  score: score,
);

/// Counts episodes, edited in its own editor.
FakeTracker countingTracker({DomainTrackingAccount? user = mika}) =>
    FakeTracker(
      'counts',
      name: 'Counts',
      user: user,
      canEdit: true,
      content: {
        TrackingList.current: [entry(1, 'Frieren', progress: 5, total: 28)],
        TrackingList.planning: [entry(2, 'Mushishi', progress: 0)],
      },
    );

/// Watchlist and ratings, edited from the menu.
FakeTracker listingTracker({DomainTrackingAccount? user}) => FakeTracker(
  'lists',
  name: 'Lists',
  media: const [TrackingMedia.movie, TrackingMedia.tv],
  user: user,
  editableLists: const {
    TrackingList.watchlist,
    TrackingList.favorite,
    TrackingList.rated,
  },
  content: {
    TrackingList.watchlist: [
      entry(10, 'Dune', media: TrackingMedia.movie),
      entry(11, 'Alien', media: TrackingMedia.movie),
    ],
    TrackingList.rated: [
      entry(10, 'Dune', media: TrackingMedia.movie, score: 8.5),
    ],
  },
);
