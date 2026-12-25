import 'package:flutter/foundation.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_actions.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// A detail's episodes as a batch download sees them: by task key, in story
/// order. Shared by the desktop dialog and the mobile page.
@immutable
class EpisodeBatchList {
  const EpisodeBatchList({
    required this.detail,
    required this.meta,
    required this.detailUrl,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;

  DetailRef get ref => (package: meta.packageName, detailUrl: detailUrl);

  List<ExtensionEpisodeGroup> get groups => detail.episodes ?? const [];

  EpisodeDownloadTarget target(int group, int index) => EpisodeDownloadTarget(
    meta: meta,
    detailTitle: detail.title,
    groupTitle: groups[group].title,
    detailUrl: detailUrl,
    episode: groups[group].urls[index],
  );

  List<EpisodeDownloadTarget> targets(int group) => [
    if (group < groups.length)
      for (var i = 0; i < groups[group].urls.length; i++) target(group, i),
  ];

  /// First episode first, however the source lists them.
  List<EpisodeDownloadTarget> story(int group) => [
    if (group < groups.length)
      for (final i in storyOrder(groups[group].urls)) target(group, i),
  ];

  /// What to queue for the ticked [keys]. One task per key: same-named
  /// episodes share it.
  List<DownloadTarget> downloads(Set<String> keys) => {
    for (var g = 0; g < groups.length; g++)
      for (final t in story(g))
        if (keys.contains(t.key)) t.key: t.download,
  }.values.toList();

  /// Keys of [group] a batch can still take, in story order.
  List<String> open(int group, EpisodeKeys busy) => {
    for (final t in story(group))
      if (!busy.contains(t.key)) t.key,
  }.toList();

  bool get isVideo => meta.type == ExtensionType.bangumi;

  int clampGroup(int group) =>
      groups.isEmpty ? 0 : group.clamp(0, groups.length - 1);

  /// As the chapter list names it.
  String rowName(int group, EpisodeDownloadTarget target) => episodeRowName(
    target.episode.name,
    story(group).indexWhere((t) => t.key == target.key) + 1,
    video: isVideo,
  );

  /// Where the user is, in story order.
  int startIndex(int group, List<History> history) {
    if (group >= groups.length) return 0;
    final urls = groups[group].urls;
    final at = resumeIndex(urls, history);
    return at == null ? 0 : storyOrder(urls).indexOf(at);
  }

  /// The usual amounts, smallest first; one that says the same as another is
  /// left out.
  List<EpisodeBatchChoice> choices(
    int group,
    EpisodeKeys busy,
    List<History> history,
  ) {
    final finished = {
      for (final h in history)
        if (isHistoryFinished(h)) h.url,
    };
    final inOrder = story(group);
    List<EpisodeDownloadTarget> free(Iterable<EpisodeDownloadTarget> from) => {
      for (final t in from)
        if (!busy.contains(t.key)) t.key: t,
    }.values.toList();
    final all = free(inOrder);
    bool unseen(EpisodeDownloadTarget t) => !finished.contains(t.episode.url);
    final next = free(inOrder.skip(startIndex(group, history)).where(unseen));
    final left = free(inOrder.where(unseen));
    EpisodeBatchChoice choice(String label, List<EpisodeDownloadTarget> of) {
      final span = '${rowName(group, of.first)} – ${rowName(group, of.last)}';
      // "4 – 9" for five of them reads as six: say what is left out.
      final gaps =
          inOrder.indexOf(of.last) - inOrder.indexOf(of.first) + 1 - of.length;
      return (
        label: label,
        range: of.length == 1
            ? rowName(group, of.first)
            : gaps == 0
            ? span
            : 'detail.batch_skips'.fill({'range': span, 'n': '$gaps'}),
        keys: [for (final t in of) t.key],
      );
    }

    return [
      for (final n in const [5, 10, 25])
        if (next.length > n)
          choice('detail.batch_next'.fill({'n': '$n'}), next.sublist(0, n)),
      if (left.isNotEmpty && left.length < all.length)
        choice(
          isVideo ? 'detail.batch_unwatched'.i18n : 'detail.batch_unread'.i18n,
          left,
        ),
      if (all.isNotEmpty) choice('common.all'.i18n, all),
    ];
  }
}

/// An amount to download: what it is called, first and last, and which.
typedef EpisodeBatchChoice = ({String label, String range, List<String> keys});
