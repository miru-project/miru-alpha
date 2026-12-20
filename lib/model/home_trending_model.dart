import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/model/home_banner_model.dart';

/// One trending poster, unified across the catalogue sources the home rail
/// can show (the same [HomeBannerSource] set the desktop banner offers).
class HomeTrendingItem {
  const HomeTrendingItem({
    required this.id,
    required this.title,
    required this.format,
    this.cover,
    this.score,
    this.externalUrl,
  });

  /// Source-scoped id (rail item key).
  final String id;
  final String title;

  /// Poster artwork.
  final String? cover;

  /// 0-10 rating.
  final double? score;

  /// Media kind: anime/manga for AniList, movie/show for TMDB.
  final HomeBannerFormat format;

  /// Catalogue page a poster tap opens.
  final String? externalUrl;

  factory HomeTrendingItem.fromAnilistMedia(AnilistMedia media) {
    final manga = (media.type ?? '').toUpperCase() == 'MANGA';
    return HomeTrendingItem(
      id: 'anilist:${media.id}',
      title: media.title.userPreferred ?? media.title.romaji ?? '',
      cover: media.coverImage.large,
      score: media.meanScore == null ? null : media.meanScore! / 10,
      format: manga ? HomeBannerFormat.manga : HomeBannerFormat.anime,
      externalUrl:
          'https://anilist.co/${manga ? 'manga' : 'anime'}/${media.id}',
    );
  }

  /// TMDB trending row (movie uses `title`, tv uses `name`).
  factory HomeTrendingItem.fromTmdbResult(
    Map<String, dynamic> result,
    String Function(String path) posterUrl,
  ) {
    final tv = result['media_type'] == 'tv';
    final poster = result['poster_path'] as String?;
    final score = (result['vote_average'] as num?)?.toDouble();
    return HomeTrendingItem(
      id: 'tmdb:${result['media_type']}:${result['id']}',
      title: (result['title'] ?? result['name'] ?? '') as String,
      cover: poster == null || poster.isEmpty ? null : posterUrl(poster),
      // TMDB reports 0 for unrated rows; no chip beats a "0.0" chip.
      score: score == null || score == 0 ? null : score,
      format: tv ? HomeBannerFormat.show : HomeBannerFormat.movie,
      externalUrl:
          'https://www.themoviedb.org/${tv ? 'tv' : 'movie'}/${result['id']}',
    );
  }
}
