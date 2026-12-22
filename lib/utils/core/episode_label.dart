/// Utilities for normalising extension episode titles for display.
library;

import 'package:miru_alpha/model/model.dart';

/// Strips a leading "Episode N - " / "Episode N: " / "Ep N: " /
/// "Chapter N - " / "Ch N: " prefix from [name] so a row that already shows
/// the chapter number doesn't repeat the word "Episode"/"Ep"/"Chapter"/"Ch"
/// and the number a second time.
String stripEpisodePrefix(String name) => name.replaceFirst(
  RegExp(r'^([Ee][Pp](?:isode)?|[Cc]h(?:apter)?)\s+\d+\s*[-–—:]\s*'),
  '',
);

/// True when what remains after [stripEpisodePrefix] is empty or a bare
/// backend number ("0", "12") — such names read as raw data keys next to
/// the row's ordinal and must render as a human "Chapter N" label instead.
bool isBareEpisodeName(String name) {
  final stripped = stripEpisodePrefix(name).trim();
  return stripped.isEmpty || int.tryParse(stripped) != null;
}

/// Last number in an episode name: "Vol.3 Chapter 12.5" is 12.5.
double? _episodeNumber(String name) {
  final all = RegExp(r'\d+(?:\.\d+)?').allMatches(name);
  return all.isEmpty ? null : double.tryParse(all.last[0]!);
}

/// Whether [urls] runs newest first, by the numbers in the names. A list
/// without usable numbers counts as oldest first.
bool isNewestFirst(List<ExtensionEpisode> urls) {
  var down = 0, up = 0;
  double? previous;
  for (final e in urls) {
    final n = _episodeNumber(e.name);
    if (n == null) continue;
    if (previous != null && n != previous) n < previous ? down++ : up++;
    previous = n;
  }
  return down > up;
}
