import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'favorite_selection_provider.g.dart';

/// Batch editing on the mobile Favorites page: the ticked titles, null while
/// not selecting. Shared, because the shell swaps its nav bar for the actions.
///
/// Ticks survive a filter change; titles that stop being favorites drop out.
@Riverpod(keepAlive: true)
class FavoriteSelection extends _$FavoriteSelection {
  @override
  Set<Favorite>? build() {
    ref.listen(favoritePageProvider.select((s) => s.favorites), (_, now) {
      final ticked = state;
      if (ticked == null) return;
      final left = ticked.intersection(now.toSet());
      if (left.length != ticked.length) state = left;
    });
    return null;
  }

  void start([Favorite? first]) => state = {?first};

  void stop() => state = null;

  void toggle(Favorite favorite) {
    final ticked = {...?state};
    if (!ticked.remove(favorite)) ticked.add(favorite);
    state = ticked;
  }

  /// Ticks every one of [shown], or unticks them when all are ticked. Titles
  /// hidden by a filter keep their tick.
  void toggleAll(List<Favorite> shown) {
    final ticked = {...?state};
    state = ticked.containsAll(shown)
        ? ticked.difference(shown.toSet())
        : ticked.union(shown.toSet());
  }
}
