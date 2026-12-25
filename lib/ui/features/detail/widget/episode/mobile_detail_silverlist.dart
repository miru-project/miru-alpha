import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_group_sheet.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_resume.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter_bar.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_list.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_sheet.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_list_empty.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_rail.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/flat_episode_row.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// The episodes, in story order. Built as they scroll in, every row as tall,
/// so a list of a thousand opens at once and can be jumped through.
class MobileDetailSilverlist extends HookConsumerWidget {
  const MobileDetailSilverlist({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    this.horizontalInset = kPageGutter,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  /// The page column's side inset, so the list shares the hero's edges.
  final double horizontalInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = detail.episodes ?? const <ExtensionEpisodeGroup>[];
    final int group = ref
        .watch(
          detailPageProviderProvider((
            package: meta.packageName,
            detailUrl: detailUrl,
          )).select((e) => e.epGroupIdx),
        )
        // A refresh can bring fewer groups than were there.
        .clamp(0, math.max<int>(0, groups.length - 1));
    final List<ExtensionEpisode> urls =
        groups.elementAtOrNull(group)?.urls ?? const [];
    final history = ref.watch(detailPr.select((s) => s.historyList));
    final rows = {for (final h in history) h.url: h};
    final story = useMemoized(() => storyOrder(urls), [urls]);
    final started = urls.any((e) => rows.containsKey(e.url));
    final current = started ? story.indexOf(resumeIndex(urls, history)!) : null;

    final reversed = useState(
      MiruSettings.getSetting<bool>(SettingKey.detailNewestFirst) ?? false,
    );
    EpisodeFilter home() => EpisodeFilter.ranges(urls.length) == 0
        ? EpisodeFilter.none
        // A long list opens on the stretch the user is in.
        : EpisodeFilter.range((current ?? 0) ~/ EpisodeFilter.size);
    final chosen = useState<EpisodeFilter?>(null);
    final filter = chosen.value ?? home();
    final headingKey = useMemoized(GlobalKey.new);

    final episodes = EpisodeBatchList(
      detail: detail,
      meta: meta,
      detailUrl: detailUrl,
    );
    final rail = SliverToBoxAdapter(
      child: Padding(
        key: headingKey,
        padding: EdgeInsets.symmetric(horizontal: horizontalInset),
        child: EpisodeRail(
          groups: groups,
          selectedGroup: group,
          onGroups: () async {
            context.theme.hapticFeedback.selectionClick();
            final shared = ref.read(
              detailPageProviderProvider((
                package: meta.packageName,
                detailUrl: detailUrl,
              )).notifier,
            );
            final picked = await showEpisodeGroupSheet(
              context,
              groups: groups,
              selected: group,
              history: history,
              video: episodes.isVideo,
            );
            if (picked == null || picked == group) return;
            // Another list: its own range, not this one's filter.
            chosen.value = null;
            shared.setEpGroup(picked);
          },
          count: urls.length,
          video: episodes.isVideo,
          reversed: reversed.value,
          onReverse: () {
            context.theme.hapticFeedback.selectionClick();
            reversed.value = !reversed.value;
            MiruSettings.setSettingSync(
              SettingKey.detailNewestFirst,
              '${reversed.value}',
            );
          },
        ),
      ),
    );

    if (urls.isEmpty) {
      final empty = SliverToBoxAdapter(
        child: EpisodeListEmpty(meta: meta, detailUrl: detailUrl),
      );
      // Another group may have what this one lacks.
      return groups.length > 1
          ? SliverMainAxisGroup(slivers: [rail, empty])
          : empty;
    }

    final saved = filter.kind == EpisodeKind.downloaded
        ? {
            for (final r
                in ref.watch(detailDownloadsProvider(episodes.ref)).value ??
                    const [])
              r.key as String,
          }
        : const <String>{};
    // Places in the story, first to last.
    List<int> places(EpisodeFilter filter) => [
      for (var at = 0; at < story.length; at++)
        if (switch (filter) {
          EpisodeFilter(kind: EpisodeKind.unseen) =>
            switch (rows[urls[story[at]].url]) {
              final h? => !isHistoryFinished(h),
              null => true,
            },
          EpisodeFilter(kind: EpisodeKind.downloaded) => saved.contains(
            episodes.target(group, story[at]).key,
          ),
          EpisodeFilter(:final range?) => at ~/ EpisodeFilter.size == range,
          _ => true,
        })
          at,
    ];
    List<int> shownFor(EpisodeFilter filter) =>
        reversed.value ? places(filter).reversed.toList() : places(filter);
    final shown = shownFor(filter);
    final ordinals = !urls.every((e) => saysOwnNumber(e.name));
    final extent = FlatEpisodeRow.extentOf(context);

    final barred = EpisodeFilterBar.worthIt(urls.length);

    /// Scrolls the list to its [row], under the pinned bar.
    void scrollTo(int row, {bool animate = true, bool onlyUp = false}) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final heading = headingKey.currentContext;
        final box = heading?.findRenderObject();
        if (heading == null || box is! RenderBox) return;
        final position = Scrollable.of(heading).position;
        final top = RenderAbstractViewport.of(box)
            .getOffsetToReveal(box, 0)
            .offset;
        final to = (top + box.size.height + row * extent).clamp(
          0.0,
          position.maxScrollExtent,
        );
        if (onlyUp && position.pixels <= to) return;
        !animate || MediaQuery.disableAnimationsOf(context)
            ? position.jumpTo(to)
            : position.animateTo(
                to,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
              );
      });
    }

    void show(EpisodeFilter? next) {
      context.theme.hapticFeedback.selectionClick();
      chosen.value = next;
    }

    return SliverMainAxisGroup(
      slivers: [
        rail,
        if (barred)
          SliverPersistentHeader(
            pinned: true,
            delegate: EpisodeFilterBarDelegate(
              (pinned) => EpisodeFilterBar(
                count: urls.length,
                video: episodes.isVideo,
                filter: filter,
                onFilter: (f) {
                  show(f);
                  // A new selection starts at its first row.
                  scrollTo(0, animate: false, onlyUp: true);
                },
                current: current == null
                    ? null
                    : episodeNumber(urls[story[current]].name, current),
                onCurrent: () {
                  final at = home();
                  show(at);
                  // One row above it, so it reads as the middle of a list.
                  scrollTo(math.max(0, shownFor(at).indexOf(current ?? 0) - 1));
                },
                onPlay: () => DetailResume(
                  detail: detail,
                  meta: meta,
                  detailUrl: detailUrl,
                  detailPr: detailPr,
                ).playNext(context, ref),
                pinned: pinned,
                inset: horizontalInset,
              ),
            ),
          ),
        if (shown.isEmpty)
          SliverToBoxAdapter(child: EpisodeFilterEmpty(kind: filter.kind)),
        SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalInset - kFlatRowInset,
          ),
          sliver: SliverFixedExtentList.builder(
            itemExtent: extent,
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final at = shown[i];
              final item = urls[story[at]];
              final key = episodes.target(group, story[at]).key;
              return FlatEpisodeRow(
                key: ValueKey(item.url),
                last: i == shown.length - 1,
                child: MobileDetailTile(
                  item: item,
                  idx: story[at],
                  position: at + 1,
                  selectedGpIndex: group,
                  detail: detail,
                  meta: meta,
                  detailUrl: detailUrl,
                  detailPr: detailPr,
                  history: rows[item.url],
                  flat: true,
                  current: at == current,
                  ordinal: ordinals,
                  onSelect: () => showEpisodeBatchSheet(
                    context,
                    episodes: episodes,
                    detailPr: detailPr,
                    group: group,
                    ticked: key,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
