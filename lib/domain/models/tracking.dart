import 'package:freezed_annotation/freezed_annotation.dart';

part 'tracking.freezed.dart';

/// Kinds of title a tracker may keep. Shared by all of them.
enum TrackingMedia { anime, manga, movie, tv }

/// Lists a tracker may sort titles into, in display order. Shared: a tracker
/// uses the ones it has. A title can be on several.
enum TrackingList {
  current,
  repeating,
  planning,
  paused,
  completed,
  dropped,
  watchlist,
  favorite,
  rated,
}

@freezed
abstract class DomainTrackingAccount with _$DomainTrackingAccount {
  const factory DomainTrackingAccount({
    required int id,
    required String name,
    String? avatar,

    /// What its requests must carry, for trackers the core doesn't sign.
    String? session,
  }) = _DomainTrackingAccount;
}

/// One title on one of the user's lists.
@freezed
abstract class DomainTrackingEntry with _$DomainTrackingEntry {
  const factory DomainTrackingEntry({
    required TrackingMedia media,
    required int mediaId,
    required String title,

    /// Its names in other languages, for search.
    @Default([]) List<String> otherTitles,
    String? cover,

    /// Episodes / chapters done; null = the tracker doesn't count.
    int? progress,

    /// Null while the series runs.
    int? total,

    /// The user's own; null = not scored.
    double? score,
  }) = _DomainTrackingEntry;
}

/// Where one title stands: the lists it is on, and the user's score.
typedef TitleLists = ({Set<TrackingList> lists, double? score});

typedef TrackingLists = Map<TrackingList, List<DomainTrackingEntry>>;
