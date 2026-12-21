import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Resume-aware play target shared by the mobile CTA and the desktop hero.
/// Group index: [detailPageProviderProvider] (episode list + CTA in sync).
/// Reads only — callers watch [watchDeps] in build to stay reactive.
class DetailResume {
  const DetailResume({
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  bool get isVideo => meta.type == ExtensionType.bangumi;

  /// Subscribes the calling build to history + active group changes.
  void watchDeps(WidgetRef ref) {
    ref.watch(detailPr.select((s) => s.historyList));
    ref.watch(detailPageProviderProvider.select((e) => e.epGroupIdx));
  }

  /// Active episode group index, clamped to the groups present.
  int groupIndex(WidgetRef ref) {
    final groups = detail.episodes ?? const <ExtensionEpisodeGroup>[];
    final idx = ref.read(
      detailPageProviderProvider.select((e) => e.epGroupIdx),
    );
    if (groups.isEmpty) return 0;
    return idx.clamp(0, groups.length - 1);
  }

  List<ExtensionEpisode> _items(WidgetRef ref) {
    final groups = detail.episodes;
    if (groups == null || groups.isEmpty) return const [];
    return groups[groupIndex(ref)].urls;
  }

  History? _history(WidgetRef ref, ExtensionEpisode e) => ref
      .read(detailPr.select((s) => s.historyList))
      .firstWhereOrNull((h) => h.url == e.url);

  /// The episode at [index] of the active group.
  ExtensionEpisode? episodeAt(WidgetRef ref, int index) {
    final items = _items(ref);
    if (index < 0 || index >= items.length) return null;
    return items[index];
  }

  /// First partially watched, then first unwatched, then first episode;
  /// null when nothing is playable.
  int? targetIndex(WidgetRef ref) {
    final items = _items(ref);
    if (items.isEmpty) return null;
    for (var i = 0; i < items.length; i++) {
      final h = _history(ref, items[i]);
      if (h != null &&
          h.totalProgress > 0 &&
          h.progress > 0 &&
          h.progress < h.totalProgress) {
        return i;
      }
    }
    for (var i = 0; i < items.length; i++) {
      if (_history(ref, items[i]) == null) return i;
    }
    return 0;
  }

  /// Minutes left in a partially watched video episode, else 0.
  int remainingMinutes(WidgetRef ref, int? target) {
    if (target == null || !isVideo) return 0;
    final item = episodeAt(ref, target);
    if (item == null) return 0;
    final h = _history(ref, item);
    if (h == null || h.totalProgress <= 0) return 0;
    final left = h.totalProgress - h.progress;
    if (left <= 0) return 0;
    return (left / 60).ceil();
  }

  /// Pages left in a manga / novel chapter, else 0.
  int remainingPages(WidgetRef ref, int? target) {
    if (target == null || isVideo) return 0;
    final item = episodeAt(ref, target);
    if (item == null) return 0;
    final h = ref
        .read(detailPr.select((s) => s.historyList))
        .firstWhereOrNull(
          (el) => el.url == item.url && el.package == meta.packageName,
        );
    if (h == null || h.totalProgress <= 0) return 0;
    final progress = h.progress.clamp(0, h.totalProgress);
    return h.totalProgress - progress;
  }

  /// Remaining badge text (minutes for video, pages otherwise) or null.
  String? remainingBadge(WidgetRef ref, int? target) {
    final minutes = remainingMinutes(ref, target);
    if (minutes > 0) {
      return 'media.remaining_time'.fill({'minutes': '$minutes'});
    }
    final pages = remainingPages(ref, target);
    if (pages > 0) return 'detail.remaining_pages'.fill({'pages': '$pages'});
    return null;
  }

  /// "Resume Ep. N" / "Play Ch. N" / "Play".
  String ctaLabel(WidgetRef ref, int? target) {
    if (target == null) return 'common.play'.i18n;
    final resuming = remainingBadge(ref, target) != null;
    final key = isVideo
        ? (resuming ? 'media.resume_episode' : 'media.play_episode')
        : (resuming ? 'detail.resume_chapter' : 'detail.play_chapter');
    return key.fill({'ep': '${target + 1}'});
  }

  /// Target episode's own name without its "Ep. N" prefix.
  String? targetName(WidgetRef ref, int? target) {
    if (target == null) return null;
    final name = stripEpisodePrefix(episodeAt(ref, target)?.name ?? '');
    return name.isEmpty ? null : name;
  }

  /// Pushes /watch for episode [index] of group [group].
  void open(
    BuildContext context,
    WidgetRef ref, {
    required int group,
    required int index,
  }) {
    final groups = detail.episodes;
    if (groups == null || group >= groups.length) return;
    final items = groups[group].urls;
    if (index < 0 || index >= items.length) return;
    final item = items[index];
    final savePath = ref
        .read(detailPr.select((v) => v.downloadList))
        .firstWhereOrNull(
          (e) => e.key == "${detail.title}-${groups[group].title}-${item.name}",
        )
        ?.savePath;
    context.push<WatchParams>(
      '/watch',
      extra: WatchParams(
        detailPr: detailPr,
        name: detail.title,
        savePath: savePath,
        detailImageUrl: detail.cover ?? '',
        selectedEpisodeIndex: index,
        selectedGroupIndex: group,
        epGroup: detail.episodes,
        detailUrl: detailUrl,
        url: item.url,
        meta: meta,
        type: meta.type,
      ),
    );
  }

  /// Plays the resume target of the active group.
  void playNext(BuildContext context, WidgetRef ref) {
    final target = targetIndex(ref);
    if (target == null) return;
    open(context, ref, group: groupIndex(ref), index: target);
  }
}
