import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/widget/app_svgs.dart';
import 'package:miru_alpha/ui/features/detail/widget/anilist_tracking_dialog.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';

/// Account and lists come from the providers Home, Favorites and the detail
/// page share.
class AnilistTracker extends Tracker {
  const AnilistTracker();

  static const trackerId = 'anilist';

  @override
  String get id => trackerId;

  @override
  String get name => 'AniList';

  @override
  proto.TrackerProvider get provider => .TRACKER_PROVIDER_ANILIST;

  @override
  Widget logo({required double size, required Color color}) =>
      anilistLogo(size: size, color: color);

  @override
  List<TrackingMedia> get media => const [.anime, .manga];

  @override
  Future<Uri> loginPage() async => Uri.parse(AniListProvider.loginUrl);

  @override
  Future<DomainTrackingAccount?> account(Ref ref) async {
    final user = await ref.watch(anilistAccountProvider.future);
    return user == null
        ? null
        : DomainTrackingAccount(
            id: user.id,
            name: user.name,
            avatar: user.avatar.large ?? user.avatar.medium,
          );
  }

  @override
  void forgetAccount(Ref ref) => ref.invalidate(anilistAccountProvider);

  @override
  Future<void> logout(Ref ref) =>
      ref.read(anilistAccountProvider.notifier).logout();

  @override
  Future<TrackingLists> lists(
    Ref ref,
    DomainTrackingAccount account,
    TrackingMedia media,
  ) async => toLists(
    await ref.watch(anilistCollectionProvider(_type(media)).future),
    media,
  );

  @override
  void forgetLists(Ref ref, TrackingMedia media) =>
      ref.invalidate(anilistCollectionProvider(_type(media)));

  @override
  Uri webPage(DomainTrackingEntry entry) =>
      Uri.parse('https://anilist.co/${entry.media.name}/${entry.mediaId}');

  @override
  bool get canEdit => true;

  @override
  Future<bool> edit(BuildContext context, DomainTrackingEntry entry) async {
    final param = AnilistProgressParam.entry(entry.mediaId);
    final changed = DeviceUtil.isMobileLayout(context)
        ? await context.push<bool>('/anilistProgress', extra: param)
        : await showMiruDialog<bool>(
            context: context,
            builder: (_, style, animation) => AnilistTrackingDialog(
              param: param,
              style: style,
              animation: animation,
            ),
          );
    return changed ?? false;
  }

  static AnilistType _type(TrackingMedia media) =>
      media == TrackingMedia.manga ? AnilistType.manga : AnilistType.anime;

  @visibleForTesting
  static TrackingLists toLists(List<AnilistList> lists, TrackingMedia media) {
    final result = <TrackingList, List<DomainTrackingEntry>>{};
    final seen = <int>{};
    for (final entry in lists.expand((l) => l.entries)) {
      final m = entry.media;
      if (m == null || !seen.add(m.id)) continue;
      // "Completed" may arrive split by format, all with one status.
      final list = switch (AniListProvider.stringToMediaListStatus(
        entry.status,
      )) {
        AnilistMediaListStatus.current => TrackingList.current,
        AnilistMediaListStatus.repeating => TrackingList.repeating,
        AnilistMediaListStatus.planning => TrackingList.planning,
        AnilistMediaListStatus.paused => TrackingList.paused,
        AnilistMediaListStatus.completed => TrackingList.completed,
        AnilistMediaListStatus.dropped => TrackingList.dropped,
      };
      (result[list] ??= []).add(
        DomainTrackingEntry(
          media: media,
          mediaId: m.id,
          title: m.title.userPreferred ?? '',
          otherTitles: [?m.title.english, ?m.title.romaji, ?m.title.native],
          cover: m.coverImage.large ?? m.coverImage.medium,
          progress: entry.progress,
          total: media == TrackingMedia.anime ? m.episodes : m.chapters,
          score: entry.score > 0 ? entry.score : null,
        ),
      );
    }
    return result;
  }
}
