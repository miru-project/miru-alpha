import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/anilist_model.dart';

/// What is saved with a detail about one tracking service: enough to show
/// where the title stands before the service answers.
extension SavedTrackers on Iterable<proto.Tracker> {
  proto.Tracker? of(proto.TrackerProvider provider) =>
      where((t) => t.provider == provider).firstOrNull;
}

proto.Tracker anilistRecord(AnilistMedia media, AnilistEntry entry) {
  final record = proto.Tracker()
    ..trackerId = '${media.id}'
    ..provider = .TRACKER_PROVIDER_ANILIST
    ..status = entry.status
    ..progress = entry.progress
    ..totalProgress = media.episodes ?? media.chapters ?? 0;
  if (entry.score > 0) record.score = entry.score;
  return record;
}

/// Of a service that keeps lists. Its ids repeat across kinds, so the kind
/// goes in front: "tv/1396".
proto.Tracker listsRecord(
  proto.TrackerProvider provider,
  DomainTrackingEntry entry,
  TitleLists standing,
) {
  final record = proto.Tracker()
    ..trackerId = '${entry.media.name}/${entry.mediaId}'
    ..provider = provider;
  for (final list in standing.lists) {
    // The score says it.
    if (list != TrackingList.rated) record.lists.add(list.name);
  }
  if (standing.score case final score?) record.score = score;
  return record;
}

/// The way back from [listsRecord]; null when it isn't one.
({TrackingMedia media, int id, TitleLists standing})? readListsRecord(
  proto.Tracker? record,
) {
  if (record == null) return null;
  final [kind, ...rest] = record.trackerId.split('/');
  final media = TrackingMedia.values.asNameMap()[kind];
  final id = int.tryParse(rest.firstOrNull ?? '');
  if (media == null || id == null) return null;
  final names = TrackingList.values.asNameMap();
  return (
    media: media,
    id: id,
    standing: (
      lists: {
        for (final list in record.lists) ?names[list],
        if (record.hasScore()) TrackingList.rated,
      },
      score: record.hasScore() ? record.score : null,
    ),
  );
}

/// The same but for the database id.
bool sameRecord(proto.Tracker? a, proto.Tracker b) {
  if (a == null) return false;
  proto.Tracker bare(proto.Tracker t) => t.deepCopy()
    ..clearId()
    ..clearStartDate()
    ..clearFinishDate();
  return bare(a) == bare(b);
}
