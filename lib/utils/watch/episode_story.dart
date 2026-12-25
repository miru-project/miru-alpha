/// Where the user is in a list of episodes. Shared by the Play button, the
/// episode list and batch downloads, so they never disagree.
library;

import 'dart:math';

import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// Source indexes of [urls], first episode first, however the source lists
/// them.
List<int> storyOrder(List<ExtensionEpisode> urls) {
  final all = [for (var i = 0; i < urls.length; i++) i];
  return isNewestFirst(urls) ? all.reversed.toList() : all;
}

/// Source index to continue with: the episode opened last, or the next
/// unfinished one once that is done. The first when nothing was opened; null
/// without episodes.
int? resumeIndex(List<ExtensionEpisode> urls, List<History> history) {
  if (urls.isEmpty) return null;
  final story = storyOrder(urls);
  final rows = {for (final h in history) h.url: h};
  int? last;
  for (var at = 0; at < story.length; at++) {
    final row = rows[urls[story[at]].url];
    if (row == null) continue;
    // Marked together: the later episode counts.
    if (last == null || !row.date.isBefore(rows[urls[story[last]].url]!.date)) {
      last = at;
    }
  }
  if (last == null) return story.first;
  bool open(int at) {
    final row = rows[urls[story[at]].url];
    return row == null || !isHistoryFinished(row);
  }

  for (var at = last; at < story.length; at++) {
    if (open(at)) return story[at];
  }
  // Caught up; an earlier gap is still something to go on with.
  for (var at = 0; at < last; at++) {
    if (open(at)) return story[at];
  }
  return story[last];
}

final _ownNumber = RegExp(
  r'^\s*(?:(?:chapter|ch|episode|ep)\b\.?\s*|第\s*)(\d+(?:\.\d+)?)',
  caseSensitive: false,
);

/// "143" for "Chapter 143: Title"; else its place in the story, from 1.
String episodeNumber(String name, int storyIndex) =>
    _ownNumber.firstMatch(name)?[1]?.replaceFirst(RegExp(r'^0+(?=\d)'), '') ??
    '${storyIndex + 1}';

/// [episodeNumber] of the episode at source index [index] of [urls].
String episodeNumberAt(List<ExtensionEpisode> urls, int index) =>
    episodeNumber(urls[index].name, storyOrder(urls).indexOf(index));

/// "Episode 13 · Title" for the episode at source index [index] of [urls];
/// empty when there is none.
String episodeLineAt(List<ExtensionEpisode>? urls, int index) =>
    urls == null || index < 0 || index >= urls.length
    ? ''
    : episodeLine(urls[index].name, episodeNumberAt(urls, index));

/// Finished episodes among [urls].
int finishedCount(List<ExtensionEpisode> urls, List<History> history) {
  final done = {
    for (final h in history)
      if (isHistoryFinished(h)) h.url,
  };
  return {
    for (final e in urls)
      if (done.contains(e.url)) e.url,
  }.length;
}

/// The group the user was in last (season, sub / dub …); the first that has
/// episodes when none. Groups
/// can share episodes, so the one it was opened from wins.
int resumeGroup(List<ExtensionEpisodeGroup> groups, List<History> history) {
  final newest = [...history]..sort((a, b) => b.date.compareTo(a.date));
  for (final h in newest) {
    bool has(int g) => groups[g].urls.any((e) => e.url == h.url);
    final from = h.episodeGroupId;
    if (from >= 0 && from < groups.length && has(from)) return from;
    for (var g = 0; g < groups.length; g++) {
      if (has(g)) return g;
    }
  }
  return max(0, groups.indexWhere((g) => g.urls.isNotEmpty));
}
