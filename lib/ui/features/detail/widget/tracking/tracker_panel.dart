import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile_group.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_panel_header.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service_row.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_auto_sync_footer.dart';

/// Expanded tracker panel: the AniList service with its live state, the
/// quick status pills, the score control, and the auto-sync footer.
class TrackerPanel extends HookConsumerWidget {
  const TrackerPanel({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    required this.service,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;
  final TrackerService service;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackId = int.tryParse(service.trackerId ?? '');
    final st = trackId != null
        ? ref.watch(anilistTrackPageProvider(trackId))
        : null;
    final isAnime = meta.type == ExtensionType.bangumi;
    final syncing = useState(false);

    Future<void> sync() async {
      if (syncing.value) return;
      syncing.value = true;
      try {
        if (trackId != null) {
          await ref.read(anilistTrackPageProvider(trackId).notifier).refresh();
        }
        await ref
            .read(detailPr.notifier)
            .fetchDetailInfo(meta.packageName, detailUrl);
      } catch (e) {
        logger.warning('Tracker sync failed: $e');
        showSimpleToast('tracking.sync_failed'.i18n, 3);
      } finally {
        syncing.value = false;
      }
    }

    return MiruCard(
      child: MiruTileGroup(
        divider: MiruTileDivider.full,
        children: [
          DetailPanelHeader(
            title: 'tracking.services'.i18n,
            trailing: service.isLinked
                ? FButton(
                    variant: .ghost,
                    mainAxisSize: .min,
                    onPress: syncing.value ? null : sync,
                    prefix: syncing.value
                        ? const FCircularProgress()
                        : const Icon(FLucideIcons.refreshCw, size: 16),
                    child: Text('tracking.sync'.i18n),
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
          TrackerAutoSyncFooter(video: isAnime),
        ],
      ),
    );
  }
}
