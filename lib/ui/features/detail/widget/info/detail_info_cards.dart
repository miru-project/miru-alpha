import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/cast/cast_panel.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_info_card.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_panel.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service_row.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

enum _Panel { tracking, cast }

/// Tracking and Cast side by side; either opens in place, one at a time.
class DetailInfoCards extends HookConsumerWidget {
  const DetailInfoCards({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = useState<_Panel?>(null);
    final service = anilistTrackerService(
      ref.watch(detailPr.select((s) => s.detailInfo?.trackers)) ??
          const <proto.Tracker>[],
    );
    final cast = ref.watch(
      detailPr.select((s) => s.tmdbDetail?.casts.length ?? 0),
    );
    void toggle(_Panel panel) =>
        open.value = open.value == panel ? null : panel;

    final cards = [
      DetailInfoCard(
        mark: const AnilistMark(),
        // By name: "Tracking" alone does not say where.
        label: service.label,
        state: service.isLinked
            ? _progress(ref, service, open: open.value == _Panel.tracking)
            : 'tracking.off'.i18n,
        open: open.value == _Panel.tracking,
        onPress: () => toggle(_Panel.tracking),
      ),
      // TMDB knows films and series; by title it finds the wrong work
      // for a manga or a novel.
      if (meta.type == ExtensionType.bangumi)
        DetailInfoCard(
          mark: Icon(
            FLucideIcons.users,
            size: 18,
            color: context.theme.colors.mutedForeground,
          ),
          label: 'media.cast'.i18n,
          state: cast > 0
              ? 'media.cast_members'.fill({'count': '$cast'})
              : 'media.cast_hint'.i18n,
          open: open.value == _Panel.cast,
          onPress: () => toggle(_Panel.cast),
        ),
    ];
    // Two halves of a small phone cannot hold large text.
    final stacked =
        MediaQuery.widthOf(context) <
        MediaQuery.textScalerOf(context).scale(340);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stacked)
          Column(spacing: 8, children: cards)
        else
          Row(
            spacing: 8,
            children: [for (final card in cards) Expanded(child: card)],
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: switch (open.value) {
            null => const SizedBox(width: double.infinity),
            final panel => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: panel == _Panel.tracking
                  ? TrackerPanel(
                      detail: detail,
                      meta: meta,
                      detailUrl: detailUrl,
                      detailPr: detailPr,
                      service: service,
                    )
                  : CastPanel(detailPr: detailPr, mediaTitle: detail.title),
            ),
          },
        ),
      ],
    );
  }

  /// Open, the same live number the panel shows; closed, the saved one,
  /// without asking AniList.
  String _progress(
    WidgetRef ref,
    TrackerService service, {
    required bool open,
  }) {
    final id = open ? int.tryParse(service.trackerId ?? '') : null;
    final live = id == null ? null : ref.watch(anilistTrackPageProvider(id));
    final loaded = live?.isLoading == false ? live : null;
    final n = loaded?.progress ?? service.progress;
    final total = loaded?.totalProgress ?? service.totalProgress;
    return [
      'tracking.name'.i18n,
      if (total > 0) '$n/$total' else if (n > 0) '$n',
    ].join(' · ');
  }
}
