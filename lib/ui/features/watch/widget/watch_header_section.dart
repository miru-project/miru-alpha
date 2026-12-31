import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_favorite_button.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The mock's streamlined header: show title + episode line,
/// bookmark/share quick actions, and the "Up Next" quick trigger that
/// replaces the old Prev/Next button pair — the full episode list sits one
/// glance below, so reciprocal nav became a single forward affordance.
class WatchHeaderSection extends ConsumerWidget {
  const WatchHeaderSection({
    super.key,
    required this.showTitle,
    required this.groupTitle,
    required this.episodeIndex,
    required this.episodeName,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.epProvider,
    this.statusMeta,
    this.upNext = true,
  });

  final String showTitle;
  final String groupTitle;
  final int episodeIndex;
  final String episodeName;
  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final EpisodeNotifierProvider epProvider;

  /// Overrides the default episode line — the loading and
  /// error shells replace it with their own status ("Now Loading · Ep 1",
  /// "Episode 1 · Stream unavailable"). `null` keeps the default line.
  final Widget? statusMeta;

  /// Off where [WatchUpNext] stands with the episodes instead.
  final bool upNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ep = ref.watch(epProvider);
    final group = ep.epGroup.elementAtOrNull(ep.selectedGroupIndex);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    showTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.typography.body.md.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // The loading / error shells override the meta line with
                  // their own status; the default reads "Episode 3 · Name".
                  statusMeta ??
                      Text(
                        [
                          // one group's name tells nothing
                          if (ep.epGroup.length > 1) groupTitle,
                          episodeLineAt(group?.urls, ep.selectedEpisodeIndex),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.typography.body.xs.copyWith(
                          color: context.theme.colors.mutedForeground,
                        ),
                      ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            WatchFavoriteButton(
              detail: detail,
              meta: meta,
              detailUrl: detailUrl,
            ),
            const SizedBox(width: 8),
            FButton.icon(
              onPress: () => SharePlus.instance.share(
                ShareParams(text: detailUrl, title: showTitle),
              ),
              child: const Icon(FLucideIcons.share),
            ),
          ],
        ),
        if (upNext) WatchUpNext(epProvider: epProvider),
      ],
    );
  }
}

/// The next episode, one tap away; nothing on the last one.
class WatchUpNext extends ConsumerWidget {
  const WatchUpNext({super.key, required this.epProvider});

  final EpisodeNotifierProvider epProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ep = ref.watch(epProvider);
    final urls = ep.epGroup.elementAtOrNull(ep.selectedGroupIndex)?.urls;
    final next = ep.selectedEpisodeIndex + 1;
    if (urls?.elementAtOrNull(next) == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: FTile(
        title: Text(
          episodeLineAt(urls, next),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('watch.up_next'.i18n),
        suffix: const Icon(FLucideIcons.skipForward),
        onPress: () => ref
            .read(epProvider.notifier)
            .selectEpisode(ep.selectedGroupIndex, next),
      ),
    );
  }
}
