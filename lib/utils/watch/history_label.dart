import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Watched share of the row's episode, 0..1.
double historyProgress(History h) =>
    h.totalProgress > 0 ? (h.progress / h.totalProgress).clamp(0.0, 1.0) : 0.0;

/// Same threshold as the detail page's "watched".
bool isHistoryFinished(History h) => historyProgress(h) >= 0.95;

/// Source's episode name; a bare number reads "Ep 12".
String historyEpisodeName(History h) {
  final name = h.episodeTitle.trim();
  final bare = RegExp(r'^\d+(\.\d+)?$').hasMatch(name);
  if (name.isNotEmpty && !bare) return name;
  final n = {'n': bare ? name : '${h.episodeId + 1}'};
  return switch (h.extensionType) {
    ExtensionType.bangumi => 'home.episode_chip'.fill(n),
    ExtensionType.manga => 'home.chapter_chip'.fill(n),
    _ => 'home.volume_chip'.fill(n),
  };
}

final _episodeNumberForms = [
  // "12", "12.5"
  RegExp(r'^(\d+(?:\.\d+)?)$'),
  // "S01E18"
  RegExp(r'\bS\d+\s?E(\d+)', caseSensitive: false),
  // "Chapter 289", "Vol.1 Ch.2", "Ep 1: …", "#4", "第01集"
  RegExp(
    r'(?:\b(?:chapter|chap|ch|episode|ep)\b[.\s]*|\b(?:ch|ep)|#|第\s*)(\d+(?:\.\d+)?)',
    caseSensitive: false,
  ),
  // Novels: "Volume 2"
  RegExp(r'\bvol(?:ume)?[.\s]*(\d+(?:\.\d+)?)', caseSensitive: false),
  // Fansub: "[Group] Title - 07 [1080p]"
  RegExp(r'\s-\s(\d{1,4}(?:\.\d)?)(?:v\d)?(?=\s|$|\[|\()'),
  // Fansub: "[Group] Title [07][1080p]"
  RegExp(r'\[(\d{2})(?:v\d)?\]'),
];

/// The number alone ("289"), for places too small for the name. Null when the
/// source's name carries none: never guessed from the row's index.
String? historyEpisodeNumber(History h) {
  final name = h.episodeTitle.trim();
  for (final form in _episodeNumberForms) {
    final match = form.firstMatch(name)?[1];
    if (match != null) return match.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  }
  return null;
}

/// "12m left" / "40% read" / "Finished".
String? historyProgressLabel(History h) => switch (h) {
  _ when isHistoryFinished(h) => 'home.finished'.i18n,
  _ when h.totalProgress <= 0 => null,
  _ when h.extensionType == ExtensionType.bangumi => 'home.time_left'.fill({
    'n': '${((h.totalProgress - h.progress) / 60).ceil()}',
  }),
  _ => 'home.percent_read'.fill({
    'percent': '${(historyProgress(h) * 100).round()}%',
  }),
};
