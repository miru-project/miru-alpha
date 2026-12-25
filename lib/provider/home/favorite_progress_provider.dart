import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';
import 'package:miru_alpha/utils/watch/history_session.dart';

/// How far into a favorite: [episode] = share of the latest episode (0..1),
/// [done] of [total] = finished episodes of the group being watched.
/// [total] 0: episode list not stored.
typedef FavoriteProgress = ({
  double episode,
  bool episodeDone,
  String? number,
  int done,
  int total,
});

/// History rows by series, newest first.
final historyBySeriesProvider = Provider<Map<HistorySeriesKey, List<History>>>((
  ref,
) {
  final rows = [...ref.watch(historyPageProvider.select((s) => s.history))]
    ..sort((a, b) => b.date.compareTo(a.date));
  final map = <HistorySeriesKey, List<History>>{};
  for (final row in rows) {
    (map[historySeriesKey(row)] ??= []).add(row);
  }
  return map;
});

/// Stored detail (local DB only). Keyed by the latest episode too: a newly
/// watched one re-reads the list, which may have grown.
final favoriteDetailProvider =
    FutureProvider.family<
      Detail?,
      ({String package, String detailUrl, String episodeUrl})
    >((ref, key) async {
      try {
        return await fetchDetailFromDb(key.package, key.detailUrl);
      } catch (error, stack) {
        logger.warning('No stored detail for ${key.detailUrl}', error, stack);
        return null;
      }
    });

/// Null when never opened.
final favoriteProgressProvider = Provider.family<FavoriteProgress?, Favorite>((
  ref,
  favorite,
) {
  final rows = ref.watch(
    historyBySeriesProvider.select(
      (m) => m[(package: favorite.package, detailUrl: favorite.url)],
    ),
  );
  if (rows == null) return null;
  final latest = rows.first;
  final detail = ref
      .watch(
        favoriteDetailProvider((
          package: favorite.package,
          detailUrl: favorite.url,
          episodeUrl: latest.url,
        )),
      )
      .value;
  final at = detail == null
      ? null
      : resolveHistoryEpisode(detail: detail, history: latest);
  // One group only: others are usually the same episodes from a mirror.
  final urls = at == null
      ? const <String>{}
      : {for (final e in detail!.episodes![at.groupIndex].urls) e.url};
  return (
    episode: historyProgress(latest),
    episodeDone: isHistoryFinished(latest),
    number: historyEpisodeNumber(latest),
    done: {
      for (final row in rows)
        if (urls.contains(row.url) && isHistoryFinished(row)) row.url,
    }.length,
    total: urls.length,
  );
});
