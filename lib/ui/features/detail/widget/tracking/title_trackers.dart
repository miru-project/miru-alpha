import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/provider/tracking/title_tracking_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service.dart';
import 'package:miru_alpha/utils/tracking/tracker_record.dart';

/// The title at a service that keeps lists.
typedef ListedTitle = ({
  Tracker tracker,

  /// Null until it is looked up there.
  DomainTrackingEntry? entry,

  /// Where it stood last time; null = on no list.
  TitleLists? saved,
});

/// Where the title stands at each service. Asks those it is saved for as soon
/// as the page shows, the others once [opened]; keeps the answers while the
/// page is there, and saves them with the detail.
({TrackerService anilist, List<ListedTitle> listed}) useTitleTrackers(
  WidgetRef ref, {
  required DetialProvider detailPr,
  required ExtensionType type,
  required String title,
  required bool opened,
}) {
  final saved =
      ref.watch(detailPr.select((s) => s.detailInfo?.trackers)) ??
      const <proto.Tracker>[];
  final found = ref.watch(detailPr.select((s) => s.tmdbDetail));

  final record = saved.of(.TRACKER_PROVIDER_ANILIST);
  final mediaId = int.tryParse(record?.trackerId ?? '');
  if (mediaId != null) {
    final page = anilistTrackPageProvider(mediaId);
    ref.watch(page);
    ref.listen(page, (before, now) {
      final (media, entry) = (now.media, now.entry);
      if (!now.fresh || media == null || entry == null) return;
      if (identical(before?.entry, entry) && before!.fresh) return;
      ref.read(detailPr.notifier).keepTracker(anilistRecord(media, entry));
    });
  }
  // The player moved it on: the answer kept here is old.
  useEffect(() {
    if (mediaId == null) return null;
    final page = anilistTrackPageProvider(mediaId);
    final now = ref.read(page);
    if (now.fresh &&
        now.entry != null &&
        now.entry!.progress != record!.progress) {
      Future.microtask(ref.read(page.notifier).refresh);
    }
    return null;
  }, [record?.progress]);

  // Stays when the title leaves its last list, and with that the database.
  final known = useRef(<String, DomainTrackingEntry>{}).value;
  final listed = <ListedTitle>[];
  for (final tracker in trackersFor(ref.watch(trackersProvider), type)) {
    if (tracker.editableLists.isEmpty) continue;
    final last = readListsRecord(saved.of(tracker.provider));
    final before = known[tracker.id];
    final link = last != null
        ? (last.media, last.id)
        : before != null
        ? (before.media, before.mediaId)
        : null;
    final entry = _entry(link, found, before?.title ?? title);
    if (entry != null) known[tracker.id] = entry;
    listed.add((tracker: tracker, entry: entry, saved: last?.standing));
    if (entry == null || (last == null && !opened)) continue;
    final standing = titleTrackingProvider((
      trackerId: tracker.id,
      media: entry.media,
      mediaId: entry.mediaId,
    ));
    ref.watch(standing);
    ref.listen(standing, (_, now) {
      final value = now.value;
      // Null: signed out, which says nothing about the title.
      if (value == null || now.isLoading || now.hasError) return;
      final detail = ref.read(detailPr.notifier);
      value.lists.isEmpty && value.score == null
          ? detail.dropTracker(tracker.provider)
          : detail.keepTracker(listsRecord(tracker.provider, entry, value));
    });
  }
  return (anilist: anilistTrackerService(saved), listed: listed);
}

/// The link it has wins over what the search finds today.
DomainTrackingEntry? _entry(
  (TrackingMedia, int)? link,
  TMDBDetail? found,
  String title,
) {
  if (link == null && found == null) return null;
  final match = link == null || link.$2 == found?.id ? found : null;
  return DomainTrackingEntry(
    media: link?.$1 ?? (found!.mediaType == 'movie' ? .movie : .tv),
    mediaId: link?.$2 ?? found!.id,
    title: match?.title ?? title,
    cover: match?.cover,
  );
}
