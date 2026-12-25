/// Utilities for normalising extension episode titles for display.
library;

import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Strips a leading "Episode N - " / "Episode N: " / "Ep N: " /
/// "Chapter N - " / "Ch N: " prefix from [name] so a row that already shows
/// the chapter number doesn't repeat the word "Episode"/"Ep"/"Chapter"/"Ch"
/// and the number a second time.
String stripEpisodePrefix(String name) => name.replaceFirst(
  RegExp(r'^([Ee][Pp](?:isode)?|[Cc]h(?:apter)?)\s+\d+(?:\.\d+)?\s*[-–—:]\s*'),
  '',
);

/// True when what remains after [stripEpisodePrefix] is empty or a bare
/// backend number ("0", "12") — such names read as raw data keys next to
/// the row's ordinal and must render as a human "Chapter N" label instead.
bool isBareEpisodeName(String name) {
  final stripped = stripEpisodePrefix(name).trim();
  return stripped.isEmpty || int.tryParse(stripped) != null;
}

/// "Episode 2 · Mimi the Girl", the number said once whatever the source
/// calls the episode ("Ep 2: Mimi the Girl", "Episode 2", "2").
String episodeLine(String name, String number) {
  final label = 'media.episode_number'.i18n.fill({'n': number});
  final rest = stripEpisodePrefix(name).trim();
  final numberOnly = RegExp(
    r'^(ep(isode)?|ch(apter)?)\.?\s*\d+(\.\d+)?$',
    caseSensitive: false,
  ).hasMatch(rest);
  return isBareEpisodeName(name) || numberOnly || rest == label
      ? label
      : '$label · $rest';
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

/// Whether [name] opens with its own number ("Chapter 3", "Ep. 12"), which
/// makes an ordinal beside it say the same thing twice.
bool saysOwnNumber(String name) =>
    isBareEpisodeName(name) ||
    RegExp(
      r'^\s*(?:(?:chapter|ch|episode|ep|vol(?:ume)?)\b\.?\s*\d|第\s*\d)',
      caseSensitive: false,
    ).hasMatch(stripEpisodePrefix(name));
