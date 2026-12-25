import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_cover.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_image_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/hero/detail_play_cta.dart';
import 'package:miru_alpha/ui/features/detail/widget/hero/mobile_selection.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/favorite_title.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/detail_my_tags.dart';

/// Poster box (2:3), shared with the loading skeleton.
const kMobileCoverSize = Size(112, 168);

/// Cover beside title, source, how far the user is, and their tags; then
/// Play.
class MobileDetailHero extends ConsumerWidget {
  const MobileDetailHero({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    this.playbackEnabled = true,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  /// False while the detail fetch is in a failed state: the CTA renders
  /// disabled (forui's greyed press=null treatment) instead of inviting a
  /// play the page cannot back yet.
  final bool playbackEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = detail.episodes ?? const <ExtensionEpisodeGroup>[];
    // Of the group on screen: sub and dub are not twice as much to watch.
    final int at = ref
        .watch(
          detailPageProviderProvider((
            package: meta.packageName,
            detailUrl: detailUrl,
          )).select((s) => s.epGroupIdx),
        )
        .clamp(0, math.max<int>(0, groups.length - 1));
    final List<ExtensionEpisode> urls =
        groups.elementAtOrNull(at)?.urls ?? const [];
    final done = finishedCount(
      urls,
      ref.watch(detailPr.select((s) => s.historyList)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Cover(detail: detail),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Selectable with the mobile toolbar (Copy / Share /
                  // Select All …) on every host — see [MobileSelection].
                  MobileSelection(
                    shareTitle: detail.title,
                    child: Text(
                      detail.title,
                      style: context.theme.typography.body.lg.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 20,
                        height: 1.25,
                        letterSpacing: -0.2,
                      ),
                      // No leading above: the capitals meet the edge.
                      textHeightBehavior: const TextHeightBehavior(
                        applyHeightToFirstAscent: false,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DetailSourceIcon(meta: meta),
                      Text(
                        meta.name,
                        style: metaStyle(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (done > 0) ...[
                        metaDot(context),
                        Text(
                          (meta.type == ExtensionType.bangumi
                                  ? 'detail.watched_of'
                                  : 'detail.read_of')
                              .fill({'n': '$done', 'total': '${urls.length}'}),
                          style: metaStyle(context),
                        ),
                      ],
                    ],
                  ),
                  DetailMyTags(
                    title: FavoriteTitle(
                      detail: detail,
                      meta: meta,
                      detailUrl: detailUrl,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DetailPlayCta(
          detail: detail,
          meta: meta,
          detailUrl: detailUrl,
          detailPr: detailPr,
          enabled: playbackEnabled,
        ),
        if (!playbackEnabled) ...[
          const SizedBox(height: 8),
          Text(
            'detail.playback_offline'.i18n,
            textAlign: TextAlign.center,
            style: context.theme.typography.body.xs.copyWith(
              color: context.theme.colors.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}

/// The poster; tap opens the zoomable viewer.
class _Cover extends StatelessWidget {
  const _Cover({required this.detail});

  final Detail detail;

  @override
  Widget build(BuildContext context) => DetailCover(
    url: detail.cover ?? '',
    width: kMobileCoverSize.width,
    height: kMobileCoverSize.height,
    wrap: (cover) =>
        DetailImageView(detail: detail, coverUrl: detail.cover!, child: cover),
  );
}

/// Muted metadata style shared by every segment of the hero's dot-row.
/// `body.sm` — the row now owns a full line under the poster, so it reads
/// as content rather than caption text.
TextStyle metaStyle(BuildContext context) => context.theme.typography.body.sm
    .copyWith(color: context.theme.colors.mutedForeground);

/// Dot separator of the hero's metadata row — fixed width so ellipsised
/// segments never eat it.
Widget metaDot(BuildContext context) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 3),
  child: Text('•', style: metaStyle(context)),
);
