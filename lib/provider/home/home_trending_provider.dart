import 'package:miru_alpha/model/home_banner_model.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/home_trending_model.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:miru_alpha/utils/tracking/tmdb.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_trending_provider.g.dart';

/// Catalogue the home trending rail shows. In-memory like the banner's
/// selection; AniList is the default because it needs no credential.
@riverpod
class HomeTrendingSource extends _$HomeTrendingSource {
  @override
  HomeBannerSource build() => HomeBannerSource.anilist;

  void select(HomeBannerSource source) => state = source;
}

/// Trending catalogue for the home rail, from the selected
/// [HomeTrendingSource]: AniList's public trending list (anime and manga
/// mixed) or TMDB's weekly trending (movies and TV mixed).
///
/// keepAlive so revisiting the home tab never re-queries the API; the fetch
/// re-runs only when the source changes or through [refresh]. The fetch
/// rides the backend proxy, so it holds on the global connection gate until
/// the core is online.
@Riverpod(keepAlive: true)
class HomeTrending extends _$HomeTrending {
  static const _perPage = 14;

  @override
  Future<List<HomeTrendingItem>> build() async {
    await ref.watch(backendConnectionProvider.future);
    return _fetch(ref.watch(homeTrendingSourceProvider));
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(ref.read(homeTrendingSourceProvider)),
    );
  }

  /// The selected source's own ranking of one media [type]. The mixed list
  /// holds only a few manga, so filtering it is not enough.
  Future<List<HomeTrendingItem>> ofType(ExtensionType type) async =>
      switch (ref.read(homeTrendingSourceProvider)) {
        HomeBannerSource.anilist => [
          for (final media in await AniListProvider.trendingMediaPage(
            type: type == ExtensionType.manga
                ? AnilistType.manga
                : AnilistType.anime,
            perPage: _perPage,
          ))
            HomeTrendingItem.fromAnilistMedia(media),
        ],
        // movies and shows only
        HomeBannerSource.tmdb =>
          type == ExtensionType.manga ? const [] : await future,
      };

  Future<List<HomeTrendingItem>> _fetch(HomeBannerSource source) async =>
      switch (source) {
        HomeBannerSource.anilist => [
          for (final media in await AniListProvider.trendingMediaPage(
            perPage: _perPage,
          ))
            HomeTrendingItem.fromAnilistMedia(media),
        ],
        HomeBannerSource.tmdb => [
          for (final row in (await TMDBProvider.apiTrending()).take(_perPage))
            HomeTrendingItem.fromTmdbResult(row, TMDBProvider.getImageUrl),
        ],
      };
}

/// [HomeTrending] narrowed to one media type; kept, so switching back is
/// instant. Follows the source and refreshes with the mixed list.
final homeTypedTrendingProvider =
    FutureProvider.family<List<HomeTrendingItem>, ExtensionType>((
      ref,
      type,
    ) async {
      final mixed = await ref.watch(homeTrendingProvider.future);
      if (type == ExtensionType.all) return mixed;
      return ref.read(homeTrendingProvider.notifier).ofType(type);
    });
