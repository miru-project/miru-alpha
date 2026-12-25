import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/title_tracking_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_lists_row.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile_group.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_panel_header.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/title_trackers.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service_row.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_auto_sync_footer.dart';

/// The open tracking card: a row per service that knows this kind of title,
/// then the auto-sync switch.
class TrackerPanel extends HookConsumerWidget {
  const TrackerPanel({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    required this.service,
    required this.listed,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;
  final TrackerService service;
  final List<ListedTitle> listed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackId = int.tryParse(service.trackerId ?? '');
    final st = trackId != null
        ? ref.watch(anilistTrackPageProvider(trackId))
        : null;
    final isAnime = meta.type == ExtensionType.bangumi;
    final refreshing = useState(false);
    // The title there comes with the cast.
    final named = ref.watch(detailPr.select((s) => s.tmdbDetail != null));
    final signedIn = listed.any(
      (t) => ref.watch(trackerAccountProvider(t.tracker.id)).value != null,
    );

    Future<void> refresh() async {
      if (refreshing.value) return;
      refreshing.value = true;
      final answers = await Future.wait([
        if (trackId != null)
          ref.read(anilistTrackPageProvider(trackId).notifier).refresh(),
        for (final (:tracker, :entry, saved: _) in listed)
          if (entry != null)
            _askAgain(
              ref,
              titleTrackingProvider((
                trackerId: tracker.id,
                media: entry.media,
                mediaId: entry.mediaId,
              )),
            ),
      ]);
      if (answers.contains(false)) {
        showSimpleToast('tracking.refresh_failed'.i18n, 3);
      }
      if (context.mounted) refreshing.value = false;
    }

    return MiruCard(
      child: MiruTileGroup(
        divider: MiruTileDivider.full,
        children: [
          DetailPanelHeader(
            title: 'tracking.services'.i18n,
            trailing: service.isLinked || signedIn
                ? FButton(
                    variant: .ghost,
                    mainAxisSize: .min,
                    onPress: refreshing.value ? null : refresh,
                    prefix: refreshing.value
                        ? const FCircularProgress()
                        : const Icon(FLucideIcons.refreshCw, size: 16),
                    child: Text('tracking.refresh'.i18n),
                  )
                : null,
          ),
          TrackerServiceRow(
            service: service,
            st: st,
            isAnime: isAnime,
            detail: detail,
            meta: meta,
            detailUrl: detailUrl,
            detailPr: detailPr,
          ),
          for (final (:tracker, :entry, :saved) in listed)
            TrackerListsRow(
              key: ValueKey(tracker.id),
              tracker: tracker,
              entry: entry,
              saved: saved,
              find: named
                  ? null
                  : () => ref
                        .read(detailPr.notifier)
                        .fetchTMDBDetail(
                          detail.title,
                          entry?.media.name ?? 'tv',
                        ),
            ),
          TrackerAutoSyncFooter(video: isAnime),
        ],
      ),
    );
  }

  Future<bool> _askAgain(
    WidgetRef ref,
    AsyncNotifierProvider<TitleTracking, TitleLists?> title,
  ) async {
    try {
      ref.invalidate(title);
      await ref.read(title.future);
      return true;
    } catch (_) {
      return false;
    }
  }
}
