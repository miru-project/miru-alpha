import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';

/// (package, detail url) of every saved favorite. The page provider already
/// holds the backend's list and follows each change, so asking about a tile
/// is a set lookup, never a request.
final favoriteKeysProvider = Provider<Set<(String, String)>>(
  (ref) => {
    for (final f in ref.watch(favoritePageProvider.select((s) => s.favorites)))
      (f.package, f.url),
  },
);

/// Whether one title is saved; rebuilds only when its own answer changes.
bool watchIsFavorite(WidgetRef ref, String package, String url) => ref.watch(
  favoriteKeysProvider.select((keys) => keys.contains((package, url))),
);
