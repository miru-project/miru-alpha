import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/title_tracking_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_controls.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_mark.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_row_parts.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_score_sheet.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// A service that keeps lists and ratings, not episodes. Names the title it
/// found there: the match goes by name and can be another work.
class TrackerListsRow extends HookConsumerWidget {
  const TrackerListsRow({
    super.key,
    required this.tracker,
    required this.entry,
    required this.saved,
    required this.find,
  });

  final Tracker tracker;

  /// The title there; null until [find] brings one.
  final DomainTrackingEntry? entry;

  /// Shown until the service answers.
  final TitleLists? saved;

  /// Looks the title up; null when that is done.
  final Future<void> Function()? find;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A key added in Settings unlocks the sign-in.
    useListenable(MiruSettings.revision);
    final account = ref.watch(trackerAccountProvider(tracker.id));
    final user = account.value;
    final entry = this.entry;
    final searched = useState(false);
    useEffect(() {
      final find = this.find;
      if (user == null || find == null || searched.value) return null;
      Future.microtask(() async {
        try {
          await find();
        } catch (_) {
          // Ends as "no match".
        }
        if (context.mounted) searched.value = true;
      });
      return null;
    }, [user == null, find == null]);

    final title = entry == null || user == null
        ? null
        : titleTrackingProvider((
            trackerId: tracker.id,
            media: entry.media,
            mediaId: entry.mediaId,
          ));
    final tracked = title == null ? null : ref.watch(title);
    // Signed out, an old copy would look like it still counts.
    final lists =
        tracked?.value ?? (user != null || account.isLoading ? saved : null);
    final waiting = ref.watch(trackingLoginProvider) == tracker.id;
    final failed =
        !waiting &&
        ((user == null && account.hasError && !account.isLoading) ||
            (lists == null &&
                (tracked?.hasError ?? false) &&
                !tracked!.isLoading));
    final busy =
        !failed &&
        !waiting &&
        lists == null &&
        (user == null
            ? account.isLoading
            : entry == null
            ? !searched.value
            : true);

    return MiruTile(
      leading: TrackerMark(tracker),
      gap: 10,
      subtitleGap: 0,
      belowGap: 2,
      padding: EdgeInsets.fromLTRB(12, 8, lists == null ? 12 : 0, 8),
      title: Text(
        tracker.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.theme.typography.body.sm.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        waiting
            ? 'tracking.waiting'.fill({'provider': tracker.name})
            : failed
            ? 'tracking.load_failed'.i18n
            : user == null
            ? (busy ? 'detail.loading' : 'tracking.not_linked').i18n
            : entry?.title ??
                  (busy ? 'detail.loading' : 'tracking.no_match').i18n,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.theme.typography.body.xs.copyWith(
          color: context.theme.colors.mutedForeground,
        ),
      ),
      trailing: busy
          ? const FCircularProgress()
          : failed
          ? TrackerRowButton(
              icon: FLucideIcons.refreshCw,
              label: 'common.retry'.i18n,
              onPress: () => ref.invalidate(
                user == null ? trackerAccountProvider(tracker.id) : title!,
              ),
            )
          : user == null
          ? TrackerLoginButton(tracker)
          : entry == null
          ? null
          : TrackerSiteButton(site: tracker.name, page: tracker.webPage(entry)),
      below: lists == null || entry == null
          ? null
          : Wrap(
              spacing: 6,
              children: [
                for (final list in tracker.editableLists)
                  if (list == TrackingList.rated)
                    TrackerScoreButton(
                      score: lists.score ?? 0,
                      onPress: () => _rate(context, ref, entry, lists.score),
                    )
                  else
                    TrackerStatusPill(
                      label: trackingListLabel(list, entry.media),
                      selected: lists.lists.contains(list),
                      onPress: () => _set(
                        ref,
                        entry,
                        list,
                        on: !lists.lists.contains(list),
                      ),
                    ),
              ],
            ),
    );
  }

  Future<void> _set(
    WidgetRef ref,
    DomainTrackingEntry entry,
    TrackingList list, {
    required bool on,
  }) async {
    final ok = await ref
        .read(
          titleTrackingProvider((
            trackerId: tracker.id,
            media: entry.media,
            mediaId: entry.mediaId,
          )).notifier,
        )
        .setOnList(entry, list, on: on);
    if (!ok) showSimpleToast('tracking.change_failed'.i18n, 3);
  }

  Future<void> _rate(
    BuildContext context,
    WidgetRef ref,
    DomainTrackingEntry entry,
    double? now,
  ) async {
    final score = await showTrackerScoreSheet(
      context,
      initial: now ?? 0,
      step: tracker.scoreStep,
    );
    if (score == null || score == (now ?? 0) || !context.mounted) return;
    // 0 takes the rating back.
    await _set(
      ref,
      entry.copyWith(score: score > 0 ? score : null),
      TrackingList.rated,
      on: score > 0,
    );
  }
}
