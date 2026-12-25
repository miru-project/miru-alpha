import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';

/// The user's own hold on one title: its favorite row and the tags on it.
typedef DetailFavorite = ({Favorite? favorite, List<FavoriteGroup> tags});

/// Read live from the favorites store, so the heart and tags follow every
/// surface that edits them.
final detailFavoriteProvider = Provider.autoDispose
    .family<DetailFavorite, DetailRef>((ref, title) {
      bool isTitle(Favorite f) =>
          f.package == title.package && f.url == title.detailUrl;
      final favorite = ref
          .watch(favoritePageProvider.select((s) => s.favorites))
          .where(isTitle)
          .firstOrNull;
      final groups = ref.watch(
        favoritePageProvider.select((s) => s.favoriteGroups),
      );
      return (
        favorite: favorite,
        // Groups still list a title inside its undo window.
        tags: [
          if (favorite != null)
            for (final g in groups)
              if (g.favorites.any(isTitle)) g,
        ],
      );
    });
