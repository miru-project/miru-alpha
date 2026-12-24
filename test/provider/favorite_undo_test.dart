// Swipe removal of a favorite: hidden now, DB delete after the undo window.
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class _Fake extends FavoritePageNotifier {
  final deleted = <String>[];

  @override
  FavoritePageState build() {
    final rows = [_fav('a'), _fav('b'), _fav('c')];
    return FavoritePageState(
      favorites: rows,
      favoriteGroups: const [],
      filteredFavorites: rows,
      selectedFavoriteGroups: const [],
    );
  }

  @override
  Future<bool> deleteFavorite(Favorite favorite) async {
    deleted.add(favorite.url);
    return true;
  }
}

Favorite _fav(String url) => Favorite(
  package: 'p',
  url: url,
  type: 'manga',
  title: url,
  date: DateTime(2026),
);

void main() {
  setUp(MiruSettings.seedDefaultsForTest);

  (ProviderContainer, _Fake) setup() {
    final fake = _Fake();
    final c = ProviderContainer(
      overrides: [favoritePageProvider.overrideWith(() => fake)],
    );
    addTearDown(c.dispose);
    c.read(favoritePageProvider);
    return (c, fake);
  }

  List<String> shown(ProviderContainer c) => [
    for (final f in c.read(favoritePageProvider).filteredFavorites) f.url,
  ];

  testWidgets('deleted once the window has passed', (tester) async {
    final (c, fake) = setup();
    fake.deleteFavoriteDeferred(_fav('b'));
    expect(shown(c), ['a', 'c']);
    expect(fake.deleted, isEmpty);
    await tester.pump(kFavoriteUndoWindow);
    expect(fake.deleted, ['b']);
  });

  testWidgets('undo puts it back in place, nothing is deleted', (tester) async {
    final (c, fake) = setup();
    fake
      ..deleteFavoriteDeferred(_fav('b'))
      ..undoFavoriteDelete(_fav('b'));
    expect(shown(c), ['a', 'b', 'c']);
    await tester.pump(kFavoriteUndoWindow * 2);
    expect(fake.deleted, isEmpty);
  });

  testWidgets('favorited again inside the window: kept', (tester) async {
    final (_, fake) = setup();
    fake
      ..deleteFavoriteDeferred(_fav('b'))
      ..addFavorite(_fav('b'));
    await tester.pump(kFavoriteUndoWindow * 2);
    expect(fake.deleted, isEmpty);
  });
}
