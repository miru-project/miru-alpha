// AniList data arriving must not empty the favorites: home lost its tags and
// feed for a moment on every start.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';

final _answer = Completer<List<AnilistList>>();

class _Collection extends AnilistCollectionNotifier {
  @override
  Future<List<AnilistList>> build(AnilistType type) => _answer.future;
}

class _Favorites extends FavoritePageNotifier {
  int reads = 0;

  @override
  Future<void> init() async {
    // a second DB read never answers here: whatever it hides stays hidden
    if (reads++ > 0) return;
    state = state.copyWith(
      loading: false,
      favorites: [
        Favorite(
          package: 'p',
          url: 'u',
          type: 'manga',
          title: 't',
          date: DateTime(2026),
        ),
      ],
    );
  }
}

void main() {
  setUp(MiruSettings.seedDefaultsForTest);

  test('AniList data leaves the favorites in place', () async {
    final c = ProviderContainer(
      overrides: [
        favoritePageProvider.overrideWith(_Favorites.new),
        anilistCollectionProvider.overrideWith2((_) => _Collection()),
      ],
    );
    addTearDown(c.dispose);
    c.listen(favoritePageProvider, (_, _) {});
    await pumpEventQueue();
    expect(c.read(favoritePageProvider).favorites, hasLength(1));

    _answer.complete([AnilistList(status: 'CURRENT', entries: const [])]);
    await pumpEventQueue();
    final state = c.read(favoritePageProvider);
    expect(state.favorites, hasLength(1));
    expect(state.loading, isFalse);
  });
}
