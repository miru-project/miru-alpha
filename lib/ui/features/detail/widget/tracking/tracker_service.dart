import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;

/// A tracking service the detail page can show: linked when the backend
/// holds a tracker record for it, unlinked otherwise.
class TrackerService {
  const TrackerService({
    required this.provider,
    required this.label,
    this.trackerId,
    this.status,
    this.progress = 0,
    this.totalProgress = 0,
    this.score,
  });

  final String provider;
  final String label;
  final String? trackerId;
  final String? status;
  final int progress;
  final int totalProgress;
  final double? score;

  bool get isLinked => trackerId != null && trackerId!.isNotEmpty;
  bool get isAnilist => provider == 'anilist';
}

/// The services that know titles of [type].
List<Tracker> trackersFor(List<Tracker> all, ExtensionType type) {
  final kinds = type == ExtensionType.bangumi
      ? const {TrackingMedia.anime, TrackingMedia.movie, TrackingMedia.tv}
      : const {TrackingMedia.manga};
  return [
    for (final t in all)
      if (t.media.any(kinds.contains)) t,
  ];
}

/// The service the panel renders: the backend's AniList tracker record, or
/// the unlinked AniList fallback when it holds none (so the panel can offer
/// a link).
TrackerService anilistTrackerService(List<proto.Tracker> trackers) {
  for (final tracker in trackers) {
    if (tracker.provider != .TRACKER_PROVIDER_ANILIST) continue;
    return TrackerService(
      provider: 'anilist',
      label: 'AniList',
      trackerId: tracker.trackerId,
      status: tracker.status,
      progress: tracker.progress,
      totalProgress: tracker.hasTotalProgress() ? tracker.totalProgress : 0,
      score: tracker.hasScore() ? tracker.score : null,
    );
  }
  return const TrackerService(provider: 'anilist', label: 'AniList');
}
