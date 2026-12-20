import 'package:miru_alpha/model/home_banner_model.dart';
import 'package:miru_alpha/model/home_trending_model.dart';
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
